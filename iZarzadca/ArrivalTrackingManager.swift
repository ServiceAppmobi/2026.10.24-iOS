//
//  ArrivalTrackingManager.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 Geofence, Arrival Tracking, Partner Proximity & Demand Consent)
//
//  Implements ALL Android 1.4.50 + ServiceApp-Fixed-Build Geofence Rules:
//   1. ArrivalConsentViewController (1:1 ArrivalConsentActivity: full disclosure, readiness check without GPS,
//      consent bound to session SHA-256 fingerprint, stop tracking).
//   2. ArrivalTrackingService rules:
//      - Reconciles GET /api/Provider/Arrival/Orders every 60s when active
//      - Validates coordinates (abs(lat)<=90, abs(lng)<=180, non-zero) & ISO-8601 appointment/day windows
//      - Registers dual-ring CoreLocation CLCircularRegions (2000m approaching + 200m arrival)
//      - Rejects stale fixes (>45s) & imprecise fixes (>100m)
//      - Uploads fixes every 15-30s to POST /api/Provider/Arrival/{id}/Location
//      - Automatically stops when server returns stop == true or status == arrived/completed/canceled
//      - Schedules day-of-visit wakeup reminder notification (ArrivalAlarmReceiver parity)
//   3. Partner Proximity Geofencing (GeofenceManager / GeofenceReceiver / GeofenceWorkers parity):
//      - City radius 100m (2km search if >=5 partners) / Sparse radius 500m (20km search)
//      - Refreshes when user moves >500m
//      - 60s DWELL timer on entry, speed suppression (>15 km/h), opening hours check (openFrom..openTo),
//        capping (6h per partner cooldown, max 3 pushes/day)
//      - Anonymous 110m grid heatmap rounding
//   4. DemandConsentDialogViewController (1:1 DemandConsentDialog before submitting a service request).
//

import UIKit
import CoreLocation
import CommonCrypto
import UserNotifications
import Alamofire
import SwiftyJSON
import KeychainSwift

struct ArrivalTrackedOrder {
    let id: String
    let latitude: Double
    let longitude: Double
    let dayStartUtc: Date
    let dayEndUtc: Date
    let appointmentUtc: Date?
    let active: Bool
}

struct NearbyPartnerGeofence: Codable {
    let id: String
    let name: String
    let lat: Double
    let lng: Double
    let openFrom: Int
    let openTo: Int
}

final class ArrivalTrackingManager: NSObject, CLLocationManagerDelegate {

    static let shared = ArrivalTrackingManager()

    // MARK: - Persistence Keys (matching ArrivalSession + GeofenceReceiver)
    private static let consentSessionKey = "ServiceApp.ArrivalConsentSession.v2"
    private static let consentDeclinedKey = "ServiceApp.ArrivalConsentDeclined.v2"
    private static let consentAskedKey = "ServiceApp.ArrivalConsentAsked.v2"
    private static let partnerCacheKey = "ServiceApp.GeofencePartnersCache.v1"
    private static let lastRefreshLatKey = "ServiceApp.GeofenceLastLat.v1"
    private static let lastRefreshLngKey = "ServiceApp.GeofenceLastLng.v1"
    private static let cappingPrefix = "ServiceApp.GeofenceCap."

    // MARK: - Exact Android 1.4.50 Constants
    private static let reconcileIntervalSec: TimeInterval = 60.0       // ArrivalHooks$1 = 60,000ms
    private static let uploadMinIntervalSec: TimeInterval = 15.0       // ArrivalTrackingService = 10-30s
    private static let maxFixAgeSec: TimeInterval = 45.0               // ArrivalTrackingService = 45,000ms
    private static let maxAccuracyMeters: CLLocationAccuracy = 100.0
    private static let arrivalOuterRadius: CLLocationDistance = 2000.0 // 2 km approaching alert
    private static let arrivalInnerRadius: CLLocationDistance = 200.0  // 200 m arrival alert

    // Exact ServiceApp-Fixed-Build Partner Geofence Constants
    private static let partnerSearchCityMeters = 2000
    private static let partnerSearchSparseMeters = 20000
    private static let partnerRadiusCity: CLLocationDistance = 100.0
    private static let partnerRadiusSparse: CLLocationDistance = 500.0
    private static let minPartnersForCity = 5
    private static let refreshDisplacementMeters: CLLocationDistance = 500.0
    private static let dwellDelaySec: TimeInterval = 60.0
    private static let maxSpeedKmh: Double = 15.0
    private static let partnerCooldownSec: TimeInterval = 6 * 60 * 60  // 6 hours
    private static let maxPartnerPushesPerDay = 3
    private static let maxIOSRegions = 20

    private let locationManager = CLLocationManager()
    private var trackedOrders: [ArrivalTrackedOrder] = []
    private var lastUploadDates: [String: Date] = [:]
    private var reconcileTimer: Timer?
    private var dwellTimers: [String: Timer] = [:]
    private var latestLocation: CLLocation?

    private let isoFractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
    private let isoBasic = ISO8601DateFormatter()

    private override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.distanceFilter = 25
        locationManager.pausesLocationUpdatesAutomatically = false
    }

    // MARK: - Session Binding (1:1 ArrivalSession.fingerprint)

    var isProviderAccount: Bool {
        AccountType(rawValue: Helper.accountTypeId) == .ServiceProvider
    }

    func currentSessionFingerprint() -> String? {
        guard let token = Helper.getToken(), !token.isEmpty else { return nil }
        return sha256Hex(token)
    }

    var isConsentGranted: Bool {
        guard let fp = currentSessionFingerprint() else { return false }
        let saved = UserDefaults.standard.string(forKey: Self.consentSessionKey)
        let declined = UserDefaults.standard.bool(forKey: Self.consentDeclinedKey)
        return !declined && saved == fp
    }

    func grantConsentForCurrentSession() {
        guard let fp = currentSessionFingerprint() else { return }
        UserDefaults.standard.set(fp, forKey: Self.consentSessionKey)
        UserDefaults.standard.set(false, forKey: Self.consentDeclinedKey)
        UserDefaults.standard.set(true, forKey: Self.consentAskedKey)
        ServiceAppNewRelicLogger.logGeofenceEvent("UserConsent", attributes: [
            "consentType": "arrival_location",
            "granted": true
        ])
    }

    func revokeConsentAndStop() {
        UserDefaults.standard.removeObject(forKey: Self.consentSessionKey)
        UserDefaults.standard.set(true, forKey: Self.consentDeclinedKey)
        UserDefaults.standard.set(true, forKey: Self.consentAskedKey)
        ServiceAppNewRelicLogger.logGeofenceEvent("UserConsent", attributes: [
            "consentType": "arrival_location",
            "granted": false
        ])
        stopTracking(clearRegions: true)
    }

    /// Called on logout (1:1 ArrivalHooks.logout + DemandNotifications.logout)
    func handleLogout() {
        UserDefaults.standard.removeObject(forKey: Self.consentSessionKey)
        UserDefaults.standard.removeObject(forKey: Self.consentDeclinedKey)
        trackedOrders.removeAll()
        lastUploadDates.removeAll()
        stopTracking(clearRegions: true)
        ServiceAppNotificationManager.shared.clearDeliveredSessionNotifications()
    }

    // MARK: - Consent UI Entry Points

    func presentConsentScreen(from viewController: UIViewController) {
        let vc = ArrivalConsentViewController()
        vc.modalPresentationStyle = .overFullScreen
        vc.modalTransitionStyle = .crossDissolve
        viewController.present(vc, animated: true)
    }

    func presentConsentIfNeeded(from viewController: UIViewController, force: Bool = false) {
        guard isProviderAccount else { return }
        if !force {
            if isConsentGranted {
                startPeriodicReconciliation()
                syncAndStartIfNeeded()
                return
            }
            if UserDefaults.standard.bool(forKey: Self.consentAskedKey) {
                return
            }
        }
        UserDefaults.standard.set(true, forKey: Self.consentAskedKey)
        presentConsentScreen(from: viewController)
    }

    func requestLocationPermissionAndSync() {
        grantConsentForCurrentSession()
        let status = locationManager.authorizationStatus
        switch status {
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse:
            locationManager.requestAlwaysAuthorization()
            startPeriodicReconciliation()
            syncAndStartIfNeeded()
        case .authorizedAlways:
            startPeriodicReconciliation()
            syncAndStartIfNeeded()
        default:
            break
        }
    }

    // MARK: - Readiness Check WITHOUT starting GPS (1:1 ArrivalConsentActivity.checkServer)

    func checkServerReadiness(completion: @escaping (String) -> Void) {
        guard let token = Helper.getToken(), let url = IZURL.arrivalOrdersEndpoint else {
            completion(NSLocalizedString("Brak aktywnej sesji. Zaloguj się ponownie.", comment: ""))
            return
        }
        AlamofireSessionManager.sharedInstance
            .request(url, method: .get, headers: ["Authorization": token])
            .responseJSON { [weak self] response in
                guard let self = self else { return }
                guard response.result.isSuccess else {
                    completion(NSLocalizedString("Nie można potwierdzić gotowości geofence. Sprawdź połączenie internetowe i konfigurację serwera.", comment: ""))
                    return
                }
                let code = response.response?.statusCode ?? 0
                if code == 404 {
                    completion(NSLocalizedString("Geofence nie jest jeszcze dostępny na serwerze.", comment: ""))
                    return
                }
                if code >= 400 {
                    completion(String(format: NSLocalizedString("Serwer odmówił sprawdzenia geofence (HTTP %d). Sprawdź sesję i konfigurację usługi.", comment: ""), code))
                    return
                }
                let raw = response.result.value.map { JSON($0) }
                let items = raw?.array ?? raw?["orders"].array ?? []
                var validCount = 0
                var invalidCount = 0
                for item in items {
                    if self.parseArrivalOrder(item) != nil {
                        validCount += 1
                    } else {
                        invalidCount += 1
                    }
                }
                let msg = "Serwer geofence jest dostępny. Zlecenia: \(validCount). Zlecenia z brakującymi danymi: \(invalidCount). Do śledzenia wymagana jest zgoda i uprawnienia."
                completion(msg)
            }
    }

    // MARK: - Periodic Reconciliation (1:1 ArrivalHooks 60s loop + ArrivalTrackingService)

    func startPeriodicReconciliation() {
        reconcileTimer?.invalidate()
        reconcileTimer = Timer.scheduledTimer(withTimeInterval: Self.reconcileIntervalSec, repeats: true) { [weak self] _ in
            self?.syncAndStartIfNeeded()
        }
    }

    func syncAndStartIfNeeded() {
        guard isProviderAccount,
              isConsentGranted,
              let token = Helper.getToken(),
              let url = IZURL.arrivalOrdersEndpoint else { return }

        let sessionSnapshot = currentSessionFingerprint()
        AlamofireSessionManager.sharedInstance
            .request(url, method: .get, encoding: URLEncoding.default, headers: ["Authorization": token])
            .responseJSON { [weak self] response in
                guard let self = self else { return }
                guard sessionSnapshot == self.currentSessionFingerprint() else { return }
                guard response.result.isSuccess, let raw = response.result.value else { return }

                let json = JSON(raw)
                let array = json.array ?? json["orders"].array ?? []
                let now = Date()
                var activeNow: [ArrivalTrackedOrder] = []
                var futureTodayOrLater: [ArrivalTrackedOrder] = []

                for item in array {
                    guard let order = self.parseArrivalOrder(item) else { continue }
                    if now >= order.dayStartUtc && now <= order.dayEndUtc {
                        activeNow.append(order)
                    } else if order.dayStartUtc > now {
                        futureTodayOrLater.append(order)
                    }
                }

                self.trackedOrders = activeNow
                self.scheduleFutureArrivalAlarms(for: futureTodayOrLater)
                self.registerArrivalGeofenceRegions(for: activeNow)

                if activeNow.isEmpty {
                    self.stopLocationStreamOnly()
                } else {
                    self.startTracking()
                }
            }
    }

    private func parseArrivalOrder(_ item: JSON) -> ArrivalTrackedOrder? {
        let id = item["id"].string ?? item["Id"].string ?? item["orderId"].string ?? ""
        let lat = AndroidMapHelper.parseCoordinate(item, keys: ["latitude", "Latitude", "lat", "Lat"])
        let lng = AndroidMapHelper.parseCoordinate(item, keys: ["longitude", "Longitude", "lng", "Lng"])
        let active = item["active"].bool ?? item["Active"].bool ?? true
        let dayStart = parseIso(item["dayStartUtc"].string ?? item["DayStartUtc"].string)
        let dayEnd = parseIso(item["dayEndUtc"].string ?? item["DayEndUtc"].string)
        let appt = parseIso(item["appointmentUtc"].string ?? item["AppointmentUtc"].string ?? item["startDateTime"].string)

        guard !id.isEmpty, active,
              abs(lat) <= 90, abs(lng) <= 180,
              (abs(lat) > 0.0001 || abs(lng) > 0.0001) else {
            return nil
        }
        let now = Date()
        return ArrivalTrackedOrder(
            id: id,
            latitude: lat,
            longitude: lng,
            dayStartUtc: dayStart ?? now,
            dayEndUtc: dayEnd ?? now.addingTimeInterval(86400),
            appointmentUtc: appt,
            active: active
        )
    }

    /// 1:1 ArrivalAlarmReceiver / ArrivalNotifications.resume — wakes provider on visit day
    private func scheduleFutureArrivalAlarms(for futureOrders: [ArrivalTrackedOrder]) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["serviceapp.arrival.wakeup"])
        guard let next = futureOrders.min(by: { $0.dayStartUtc < $1.dayStartUtc }) else { return }
        let interval = max(60, next.dayStartUtc.timeIntervalSinceNow)
        let content = UNMutableNotificationContent()
        content.title = NSLocalizedString("ServiceApp — wznów powiadomienia o przyjeździe", comment: "")
        content.body = NSLocalizedString("Otwórz aplikację, aby sprawdzić zlecenia i uruchomić lokalizację.", comment: "")
        content.sound = .default
        content.userInfo = ["type": "arrival_resume", "orderId": next.id]

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        let req = UNNotificationRequest(identifier: "serviceapp.arrival.wakeup", content: content, trigger: trigger)
        center.add(req, withCompletionHandler: nil)
    }

    /// Registers dual-ring CoreLocation geofences (2000m + 200m) for each active order
    private func registerArrivalGeofenceRegions(for orders: [ArrivalTrackedOrder]) {
        guard CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self) else { return }
        for region in locationManager.monitoredRegions where region.identifier.hasPrefix("arrival:") {
            locationManager.stopMonitoring(for: region)
        }
        // Up to 5 concurrent orders x 2 rings = 10 slots (leaving room for partner proximity geofences)
        for order in orders.prefix(5) {
            let center = CLLocationCoordinate2D(latitude: order.latitude, longitude: order.longitude)
            let outer = CLCircularRegion(center: center, radius: Self.arrivalOuterRadius, identifier: "arrival:2000:\(order.id)")
            outer.notifyOnEntry = true
            outer.notifyOnExit = false
            let inner = CLCircularRegion(center: center, radius: Self.arrivalInnerRadius, identifier: "arrival:200:\(order.id)")
            inner.notifyOnEntry = true
            inner.notifyOnExit = false
            locationManager.startMonitoring(for: outer)
            locationManager.startMonitoring(for: inner)
        }
    }

    func startTracking() {
        let status = locationManager.authorizationStatus
        guard status == .authorizedAlways || status == .authorizedWhenInUse else { return }
        if status == .authorizedAlways {
            locationManager.allowsBackgroundLocationUpdates = true
            locationManager.showsBackgroundLocationIndicator = true
        }
        locationManager.startUpdatingLocation()
        locationManager.startMonitoringSignificantLocationChanges()
    }

    private func stopLocationStreamOnly() {
        locationManager.stopUpdatingLocation()
        locationManager.allowsBackgroundLocationUpdates = false
    }

    func stopTracking(clearRegions: Bool = false) {
        reconcileTimer?.invalidate()
        reconcileTimer = nil
        dwellTimers.values.forEach { $0.invalidate() }
        dwellTimers.removeAll()
        locationManager.stopUpdatingLocation()
        locationManager.stopMonitoringSignificantLocationChanges()
        locationManager.allowsBackgroundLocationUpdates = false
        if clearRegions {
            for region in locationManager.monitoredRegions {
                locationManager.stopMonitoring(for: region)
            }
        }
    }

    // MARK: - Partner Proximity Geofencing (1:1 ServiceApp-Fixed-Build GeofenceManager + GeofenceReceiver)

    func refreshNearbyPartnerGeofencesIfNeeded(location: CLLocation) {
        guard isConsentGranted else { return }
        let lastLat = UserDefaults.standard.double(forKey: Self.lastRefreshLatKey)
        let lastLng = UserDefaults.standard.double(forKey: Self.lastRefreshLngKey)
        if lastLat != 0 || lastLng != 0 {
            let prev = CLLocation(latitude: lastLat, longitude: lastLng)
            if location.distance(from: prev) < Self.refreshDisplacementMeters {
                return
            }
        }

        // Anonymous 110m grid heatmap rounding (round(v * 1000) / 1000)
        let gridLat = (location.coordinate.latitude * 1000.0).rounded() / 1000.0
        let gridLng = (location.coordinate.longitude * 1000.0).rounded() / 1000.0
        UserDefaults.standard.set(gridLat, forKey: "ServiceApp.LastHeatmapGridLat")
        UserDefaults.standard.set(gridLng, forKey: "ServiceApp.LastHeatmapGridLng")

        fetchActivePartners(lat: location.coordinate.latitude, lng: location.coordinate.longitude, radiusMeters: Self.partnerSearchCityMeters) { [weak self] cityPartners in
            guard let self = self else { return }
            if cityPartners.count >= Self.minPartnersForCity {
                self.registerPartnerRegions(location: location, partners: cityPartners, radius: Self.partnerRadiusCity)
            } else {
                self.fetchActivePartners(lat: location.coordinate.latitude, lng: location.coordinate.longitude, radiusMeters: Self.partnerSearchSparseMeters) { sparsePartners in
                    self.registerPartnerRegions(location: location, partners: sparsePartners, radius: Self.partnerRadiusSparse)
                }
            }
        }
    }

    private func fetchActivePartners(lat: Double, lng: Double, radiusMeters: Int, completion: @escaping ([NearbyPartnerGeofence]) -> Void) {
        guard let url = IZURL.openRequestsMapEndpoint, let token = Helper.getToken() else {
            completion([])
            return
        }
        AlamofireSessionManager.sharedInstance
            .request(url, method: .get, parameters: ["latitude": lat, "longitude": lng, "radius": radiusMeters], headers: ["Authorization": token])
            .responseJSON { response in
                guard response.result.isSuccess, let raw = response.result.value else {
                    completion([])
                    return
                }
                let json = JSON(raw)
                let arr = json.array ?? json["items"].array ?? json["requests"].array ?? []
                let partners: [NearbyPartnerGeofence] = arr.compactMap { item in
                    let id = item["id"].stringValue
                    let name = item["serviceName"].string ?? item["name"].string ?? "ServiceApp"
                    let pLat = AndroidMapHelper.parseCoordinate(item, keys: ["lat", "latitude", "Lat", "Latitude"])
                    let pLng = AndroidMapHelper.parseCoordinate(item, keys: ["lng", "longitude", "Lng", "Longitude"])
                    guard !id.isEmpty, (abs(pLat) > 0.0001 || abs(pLng) > 0.0001) else { return nil }
                    return NearbyPartnerGeofence(
                        id: id,
                        name: name,
                        lat: pLat,
                        lng: pLng,
                        openFrom: item["openFrom"].int ?? 0,
                        openTo: item["openTo"].int ?? 24
                    )
                }
                completion(partners)
            }
    }

    private func registerPartnerRegions(location: CLLocation, partners: [NearbyPartnerGeofence], radius: CLLocationDistance) {
        guard CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self) else { return }
        for region in locationManager.monitoredRegions where region.identifier.hasPrefix("partner:") {
            locationManager.stopMonitoring(for: region)
        }
        let usedSlots = locationManager.monitoredRegions.count
        let availableSlots = max(0, Self.maxIOSRegions - usedSlots)
        let nearest = partners
            .sorted {
                location.distance(from: CLLocation(latitude: $0.lat, longitude: $0.lng))
                    < location.distance(from: CLLocation(latitude: $1.lat, longitude: $1.lng))
            }
            .prefix(availableSlots)

        var cache: [String: NearbyPartnerGeofence] = [:]
        for p in nearest {
            cache[p.id] = p
            let region = CLCircularRegion(center: CLLocationCoordinate2D(latitude: p.lat, longitude: p.lng), radius: radius, identifier: "partner:\(p.id)")
            region.notifyOnEntry = true
            region.notifyOnExit = true
            locationManager.startMonitoring(for: region)
        }

        if let data = try? JSONEncoder().encode(cache) {
            UserDefaults.standard.set(data, forKey: Self.partnerCacheKey)
        }
        UserDefaults.standard.set(location.coordinate.latitude, forKey: Self.lastRefreshLatKey)
        UserDefaults.standard.set(location.coordinate.longitude, forKey: Self.lastRefreshLngKey)
    }

    private func handlePartnerDwellFired(partnerId: String) {
        guard isConsentGranted else { return }
        guard let data = UserDefaults.standard.data(forKey: Self.partnerCacheKey),
              let cache = try? JSONDecoder().decode([String: NearbyPartnerGeofence].self, from: data),
              let partner = cache[partnerId] else { return }

        // 1. Speed suppression (> 15 km/h)
        if let loc = latestLocation, loc.speed >= 0 {
            let speedKmh = loc.speed * 3.6
            if speedKmh > Self.maxSpeedKmh {
                ServiceAppNewRelicLogger.logGeofenceEvent("PushSuppressed", attributes: [
                    "partnerId": partnerId,
                    "reason": "speed"
                ])
                return
            }
        }

        // 2. Opening hours check
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < partner.openFrom || hour >= partner.openTo {
            ServiceAppNewRelicLogger.logGeofenceEvent("PushSuppressed", attributes: [
                "partnerId": partnerId,
                "reason": "outside_hours"
            ])
            return
        }

        // 3. Capping: 6h per partner cooldown + max 3 per day
        guard passesPartnerCapping(partnerId: partnerId) else {
            ServiceAppNewRelicLogger.logGeofenceEvent("PushSuppressed", attributes: [
                "partnerId": partnerId,
                "reason": "capping"
            ])
            return
        }

        // 4. Fire local notification + Android-styled in-app notification banner
        ServiceAppNewRelicLogger.logGeofenceEvent("PushSent", attributes: [
            "partnerId": partnerId,
            "partnerName": partner.name
        ])
        ServiceAppNotificationManager.shared.deliverLocalAndInAppNotification(
            identifier: "partner.nearby.\(partnerId)",
            title: partner.name,
            body: ServiceAppI18n.tr("notif_promo_nearby_title"),
            type: "service_promotion",
            category: .promotions,
            userInfo: ["type": "partner_nearby", "partnerId": partnerId]
        )
    }

    private func passesPartnerCapping(partnerId: String) -> Bool {
        let now = Date().timeIntervalSince1970
        let partnerKey = Self.cappingPrefix + "p_\(partnerId)"
        let lastTime = UserDefaults.standard.double(forKey: partnerKey)
        if now - lastTime < Self.partnerCooldownSec { return false }

        let dayIndex = Int(now / 86400.0)
        let dayKey = Self.cappingPrefix + "day_\(dayIndex)"
        let count = UserDefaults.standard.integer(forKey: dayKey)
        if count >= Self.maxPartnerPushesPerDay { return false }

        UserDefaults.standard.set(now, forKey: partnerKey)
        UserDefaults.standard.set(count + 1, forKey: dayKey)
        return true
    }

    // MARK: - CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        if status == .authorizedWhenInUse || status == .authorizedAlways {
            if isConsentGranted {
                startPeriodicReconciliation()
                syncAndStartIfNeeded()
            }
        } else if status == .denied || status == .restricted {
            stopTracking(clearRegions: true)
        }
    }

    func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        if region.identifier.hasPrefix("arrival:") {
            ServiceAppNewRelicLogger.logGeofenceEvent("GeofenceEntered", attributes: [
                "regionId": region.identifier,
                "kind": "arrival"
            ])
            // Wakeup from 2km or 200m geofence ring -> force immediate location fix & server check
            if let loc = locationManager.location {
                processLocationFix(loc, forceImmediate: true)
            } else {
                locationManager.requestLocation()
            }
        } else if region.identifier.hasPrefix("partner:") {
            ServiceAppNewRelicLogger.logGeofenceEvent("GeofenceEntered", attributes: [
                "regionId": region.identifier,
                "kind": "partner"
            ])
            // Exact 60s DWELL rule from GeofenceManager (DWELL_MS = 60_000)
            let partnerId = String(region.identifier.dropFirst("partner:".count))
            dwellTimers[partnerId]?.invalidate()
            dwellTimers[partnerId] = Timer.scheduledTimer(withTimeInterval: Self.dwellDelaySec, repeats: false) { [weak self] _ in
                self?.dwellTimers.removeValue(forKey: partnerId)
                self?.handlePartnerDwellFired(partnerId: partnerId)
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
        if region.identifier.hasPrefix("partner:") {
            let partnerId = String(region.identifier.dropFirst("partner:".count))
            dwellTimers[partnerId]?.invalidate()
            dwellTimers.removeValue(forKey: partnerId)
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latest = locations.last else { return }
        latestLocation = latest
        refreshNearbyPartnerGeofencesIfNeeded(location: latest)
        processLocationFix(latest, forceImmediate: false)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}

    private func processLocationFix(_ location: CLLocation, forceImmediate: Bool) {
        guard isConsentGranted, !trackedOrders.isEmpty else {
            stopLocationStreamOnly()
            return
        }

        // Exact ArrivalTrackingService location quality validation:
        // Reject stale (>45s) or imprecise (>100m or negative accuracy) or invalid coordinates
        let age = abs(location.timestamp.timeIntervalSinceNow)
        guard age <= Self.maxFixAgeSec,
              location.horizontalAccuracy >= 0,
              location.horizontalAccuracy <= Self.maxAccuracyMeters,
              abs(location.coordinate.latitude) <= 90,
              abs(location.coordinate.longitude) <= 180 else {
            return
        }

        let now = Date()
        let activeOrders = trackedOrders.filter { now <= $0.dayEndUtc }
        if activeOrders.isEmpty {
            trackedOrders.removeAll()
            stopLocationStreamOnly()
            return
        }

        for order in activeOrders {
            if !forceImmediate,
               let lastSent = lastUploadDates[order.id],
               now.timeIntervalSince(lastSent) < Self.uploadMinIntervalSec {
                continue
            }
            lastUploadDates[order.id] = now
            uploadLocation(location, for: order.id)
        }
    }

    private func uploadLocation(_ location: CLLocation, for orderId: String) {
        guard let token = Helper.getToken(),
              let url = IZURL.arrivalLocationEndpoint(orderId: orderId) else { return }

        var isMock = false
        if #available(iOS 15.0, *), let sourceInfo = location.sourceInformation {
            isMock = sourceInfo.isSimulatedBySoftware
        }

        let params: [String: Any] = [
            "latitude": location.coordinate.latitude,
            "longitude": location.coordinate.longitude,
            "accuracy": location.horizontalAccuracy,
            "capturedUtc": isoFractional.string(from: location.timestamp),
            "mock": isMock
        ]
        let headers: HTTPHeaders = ["Authorization": token, "Content-Type": ContentType.json]

        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: params, encoding: JSONEncoding.default, headers: headers)
            .responseJSON { [weak self] response in
                guard let self = self,
                      response.result.isSuccess,
                      let raw = response.result.value else { return }
                let json = JSON(raw)
                let shouldStop = json["stop"].bool ?? json["Stop"].bool ?? false
                let status = (json["status"].string ?? json["Status"].string ?? "").lowercased()
                if shouldStop || status == "arrived" || status == "completed" || status == "canceled" {
                    self.trackedOrders.removeAll { $0.id == orderId }
                    for r in self.locationManager.monitoredRegions where r.identifier.hasSuffix(":\(orderId)") {
                        self.locationManager.stopMonitoring(for: r)
                    }
                    if self.trackedOrders.isEmpty {
                        self.stopLocationStreamOnly()
                    }
                }
            }
    }

    // MARK: - Utilities

    private func parseIso(_ raw: String?) -> Date? {
        guard let raw = raw, !raw.isEmpty else { return nil }
        if let d = isoFractional.date(from: raw) { return d }
        if let d = isoBasic.date(from: raw) { return d }
        // Handle .NET 7-digit fractional seconds (exact ArrivalTime regex parity)
        let trimmed = raw.replacingOccurrences(of: #"(\.\d{3})\d+"#, with: "$1", options: .regularExpression)
        return isoFractional.date(from: trimmed) ?? isoBasic.date(from: trimmed)
    }

    private func sha256Hex(_ input: String) -> String {
        let data = Data(input.utf8)
        var hash = [UInt8](repeating: 0, count: Int(CC_SHA256_DIGEST_LENGTH))
        data.withUnsafeBytes { _ = CC_SHA256($0.baseAddress, CC_LONG(data.count), &hash) }
        return hash.map { String(format: "%02x", $0) }.joined()
    }
}

// MARK: - 1:1 Android 1.4.50 ArrivalConsentActivity (UiEnhancer.compactArrivalConsentCard — Centered Dark-Blue 70% Modal Card)

final class ArrivalConsentViewController: UIViewController {

    private let statusLabel = UILabel()
    private let readinessLabel = UILabel()
    private let cardView = UIView()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.black.withAlphaComponent(0.55)
        buildAndroidCompactConsentCard()
        refreshStatus()
    }

    private func buildAndroidCompactConsentCard() {
        let m = ResponsiveMetrics.forView(view)

        // Exact UiEnhancer.compactArrivalConsentCard: dark-blue translucent card with glowing blue border
        // Header pinned at top, scrollable disclosure text in middle, ALL action buttons pinned at bottom
        // so "Zamknij" / Close is 100% visible immediately on every iPhone screen without scrolling!
        cardView.backgroundColor = UIColor(red: 11/255.0, green: 26/255.0, blue: 58/255.0, alpha: 0.96)
        cardView.layer.cornerRadius = m.wizardCardCornerRadius
        cardView.layer.borderWidth = 1.2
        cardView.layer.borderColor = UIColor(red: 47/255.0, green: 123/255.0, blue: 255/255.0, alpha: 0.72).cgColor
        cardView.layer.shadowColor = UIColor(red: 47/255.0, green: 123/255.0, blue: 255/255.0, alpha: 1.0).cgColor
        cardView.layer.shadowOpacity = 0.45
        cardView.layer.shadowRadius = 22
        cardView.layer.shadowOffset = .zero
        cardView.clipsToBounds = false
        cardView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(cardView)

        // 1. Pinned Header Row: ServiceApp logo + title + X dismiss button
        let headerRow = UIStackView()
        headerRow.axis = .horizontal
        headerRow.alignment = .center
        headerRow.spacing = 10
        headerRow.translatesAutoresizingMaskIntoConstraints = false

        let pinIcon = ServiceAppLogoBadgeView()
        pinIcon.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            pinIcon.widthAnchor.constraint(equalToConstant: 32),
            pinIcon.heightAnchor.constraint(equalToConstant: 32)
        ])

        let headerTitle = UILabel()
        headerTitle.text = ServiceAppI18n.tr("arrival_screen_title")
        headerTitle.font = ServiceTheme.boldFont(m.fontSize(15))
        headerTitle.textColor = .white
        headerTitle.numberOfLines = 2
        headerTitle.adjustsFontSizeToFitWidth = true
        headerTitle.minimumScaleFactor = 0.85

        let dismissBtn = UIButton(type: .system)
        dismissBtn.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
        dismissBtn.tintColor = UIColor.white.withAlphaComponent(0.80)
        dismissBtn.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        dismissBtn.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            dismissBtn.widthAnchor.constraint(equalToConstant: 30),
            dismissBtn.heightAnchor.constraint(equalToConstant: 30)
        ])

        headerRow.addArrangedSubview(pinIcon)
        headerRow.addArrangedSubview(headerTitle)
        headerRow.addArrangedSubview(dismissBtn)
        cardView.addSubview(headerRow)

        // 2. Scrollable Middle Area (disclosure text + live status + readiness output)
        let scroll = UIScrollView()
        scroll.showsVerticalScrollIndicator = true
        scroll.indicatorStyle = .white
        scroll.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(scroll)

        let bodyStack = UIStackView()
        bodyStack.axis = .vertical
        bodyStack.spacing = 8
        bodyStack.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(bodyStack)

        let bodyLbl = UILabel()
        bodyLbl.text = ServiceAppI18n.tr("arrival_full_disclosure")
        bodyLbl.font = ServiceTheme.regularFont(m.fontSize(12.5))
        bodyLbl.textColor = UIColor(red: 214/255.0, green: 226/255.0, blue: 245/255.0, alpha: 1.0)
        bodyLbl.numberOfLines = 0
        bodyStack.addArrangedSubview(bodyLbl)

        statusLabel.font = ServiceTheme.semiBoldFont(m.fontSize(12.5))
        statusLabel.numberOfLines = 0
        statusLabel.textAlignment = .center
        bodyStack.addArrangedSubview(statusLabel)

        readinessLabel.font = ServiceTheme.regularFont(m.fontSize(12))
        readinessLabel.textColor = ServiceTheme.androidSky
        readinessLabel.numberOfLines = 0
        readinessLabel.textAlignment = .center
        readinessLabel.isHidden = true
        bodyStack.addArrangedSubview(readinessLabel)

        // 3. Pinned Bottom Action Footer — ALL 4 actions always visible immediately!
        let divider = UIView()
        divider.backgroundColor = UIColor.white.withAlphaComponent(0.14)
        divider.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(divider)

        let footerStack = UIStackView()
        footerStack.axis = .vertical
        footerStack.spacing = 8
        footerStack.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(footerStack)

        let agreeBtn = makeConsentButton(title: ServiceAppI18n.tr("arrival_agree_btn"), isPrimary: true)
        agreeBtn.addTarget(self, action: #selector(agreeTapped), for: .touchUpInside)
        footerStack.addArrangedSubview(agreeBtn)

        let readinessBtn = makeConsentButton(title: ServiceAppI18n.tr("arrival_check_readiness"), isPrimary: false)
        readinessBtn.addTarget(self, action: #selector(checkReadinessTapped), for: .touchUpInside)
        footerStack.addArrangedSubview(readinessBtn)

        // Bottom row side-by-side: Stop tracking | Zamknij (Close) — ALWAYS 100% visible!
        let stopBtn = makeConsentButton(title: ServiceAppI18n.tr("arrival_stop_btn"), isPrimary: false)
        stopBtn.addTarget(self, action: #selector(stopTapped), for: .touchUpInside)

        let closeBtn = makeConsentButton(title: ServiceAppI18n.tr("close"), isPrimary: false, isDismiss: true)
        closeBtn.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)

        let bottomRow = UIStackView(arrangedSubviews: [stopBtn, closeBtn])
        bottomRow.axis = .horizontal
        bottomRow.distribution = .fillEqually
        bottomRow.spacing = 8
        footerStack.addArrangedSubview(bottomRow)

        let scrollHeightMatch = scroll.heightAnchor.constraint(equalTo: bodyStack.heightAnchor)
        scrollHeightMatch.priority = .defaultLow

        NSLayoutConstraint.activate([
            cardView.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor),
            cardView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: m.horizontalMargin),
            cardView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -m.horizontalMargin),
            cardView.heightAnchor.constraint(lessThanOrEqualTo: view.safeAreaLayoutGuide.heightAnchor, multiplier: 0.86),

            headerRow.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 16),
            headerRow.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 16),
            headerRow.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -14),

            scroll.topAnchor.constraint(equalTo: headerRow.bottomAnchor, constant: 10),
            scroll.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 16),
            scroll.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -16),
            scroll.heightAnchor.constraint(greaterThanOrEqualToConstant: 80),
            scrollHeightMatch,

            bodyStack.topAnchor.constraint(equalTo: scroll.topAnchor),
            bodyStack.bottomAnchor.constraint(equalTo: scroll.bottomAnchor),
            bodyStack.leadingAnchor.constraint(equalTo: scroll.leadingAnchor),
            bodyStack.trailingAnchor.constraint(equalTo: scroll.trailingAnchor),
            bodyStack.widthAnchor.constraint(equalTo: scroll.widthAnchor),

            divider.topAnchor.constraint(equalTo: scroll.bottomAnchor, constant: 10),
            divider.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 16),
            divider.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -16),
            divider.heightAnchor.constraint(equalToConstant: 1),

            footerStack.topAnchor.constraint(equalTo: divider.bottomAnchor, constant: 10),
            footerStack.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 16),
            footerStack.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -16),
            footerStack.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -16)
        ])
    }

    private func makeConsentButton(title: String, isPrimary: Bool, isDismiss: Bool = false) -> UIButton {
        let m = ResponsiveMetrics.forView(view)
        let btn = UIButton(type: .system)
        btn.setTitle(title, for: .normal)
        btn.setTitleColor(.white, for: .normal)
        btn.titleLabel?.font = (isPrimary || isDismiss) ? ServiceTheme.boldFont(m.fontSize(13.5)) : ServiceTheme.mediumFont(m.fontSize(13))
        btn.titleLabel?.numberOfLines = 2
        btn.titleLabel?.textAlignment = .center
        btn.titleLabel?.adjustsFontSizeToFitWidth = true
        btn.titleLabel?.minimumScaleFactor = 0.80
        if isPrimary {
            btn.backgroundColor = UIColor(red: 10/255.0, green: 99/255.0, blue: 245/255.0, alpha: 1.0)
            btn.layer.borderWidth = 0
        } else if isDismiss {
            btn.backgroundColor = UIColor.white.withAlphaComponent(0.18)
            btn.layer.borderWidth = 1
            btn.layer.borderColor = UIColor(red: 89/255.0, green: 201/255.0, blue: 247/255.0, alpha: 0.55).cgColor
        } else {
            btn.backgroundColor = UIColor.white.withAlphaComponent(0.10)
            btn.layer.borderWidth = 1
            btn.layer.borderColor = UIColor.white.withAlphaComponent(0.22).cgColor
        }
        btn.layer.cornerRadius = 10
        btn.contentEdgeInsets = UIEdgeInsets(top: 8, left: 10, bottom: 8, right: 10)
        btn.translatesAutoresizingMaskIntoConstraints = false
        btn.heightAnchor.constraint(equalToConstant: m.compactButtonHeight).isActive = true
        return btn
    }

    private func refreshStatus() {
        let active = ArrivalTrackingManager.shared.isConsentGranted
        statusLabel.text = active ? ServiceAppI18n.tr("arrival_status_active") : ServiceAppI18n.tr("arrival_status_inactive")
        statusLabel.textColor = active
            ? UIColor(red: 74/255.0, green: 222/255.0, blue: 128/255.0, alpha: 1.0)
            : UIColor(red: 251/255.0, green: 191/255.0, blue: 36/255.0, alpha: 1.0)
    }

    @objc private func agreeTapped() {
        AppDelegate.getAppDelegate().registerForRemoteNotification()
        ArrivalTrackingManager.shared.requestLocationPermissionAndSync()
        refreshStatus()
        present(Helper.standardAlert(ServiceAppI18n.tr("arrival_status_active")), animated: true)
    }

    @objc private func checkReadinessTapped() {
        readinessLabel.isHidden = false
        readinessLabel.text = NSLocalizedString("Sprawdzanie połączenia z geofence — bez pobierania lokalizacji GPS…", comment: "")
        ArrivalTrackingManager.shared.checkServerReadiness { [weak self] message in
            DispatchQueue.main.async {
                self?.readinessLabel.text = message
            }
        }
    }

    @objc private func stopTapped() {
        ArrivalTrackingManager.shared.revokeConsentAndStop()
        refreshStatus()
        present(Helper.standardAlert(ServiceAppI18n.tr("arrival_status_inactive")), animated: true)
    }

    @objc private func closeTapped() {
        dismiss(animated: true)
    }
}

private extension NSLayoutConstraint {
    func withPriority(_ priority: UILayoutPriority) -> NSLayoutConstraint {
        self.priority = priority
        return self
    }
}

// MARK: - 1:1 Android 1.4.50 DemandConsentDialog (Shown before submitting service request)

final class DemandConsentDialogViewController: UIViewController {

    private let onConfirm: (Bool) -> Void
    private var isShareChecked = true
    private let checkButton = UIButton(type: .system)

    init(onConfirm: @escaping (Bool) -> Void) {
        self.onConfirm = onConfirm
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.black.withAlphaComponent(0.55)

        let card = UIView()
        card.backgroundColor = UIColor(red: 12/255.0, green: 38/255.0, blue: 72/255.0, alpha: 0.97)
        card.layer.cornerRadius = 18
        card.layer.borderWidth = 1.2
        card.layer.borderColor = UIColor(red: 35/255.0, green: 80/255.0, blue: 139/255.0, alpha: 1.0).cgColor
        card.layer.shadowColor = UIColor(red: 47/255.0, green: 123/255.0, blue: 255/255.0, alpha: 1.0).cgColor
        card.layer.shadowOpacity = 0.45
        card.layer.shadowRadius = 22
        card.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(card)

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)

        let brandRowWrap = UIView()
        let brandRow = UIStackView()
        brandRow.axis = .horizontal
        brandRow.alignment = .center
        brandRow.spacing = 8
        brandRow.translatesAutoresizingMaskIntoConstraints = false
        let logoBadge = ServiceAppLogoBadgeView()
        logoBadge.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            logoBadge.widthAnchor.constraint(equalToConstant: 28),
            logoBadge.heightAnchor.constraint(equalToConstant: 28)
        ])
        let brandLbl = UILabel()
        brandLbl.text = "ServiceApp"
        brandLbl.font = ServiceTheme.boldFont(16)
        brandLbl.textColor = .white
        brandRow.addArrangedSubview(logoBadge)
        brandRow.addArrangedSubview(brandLbl)
        brandRowWrap.addSubview(brandRow)
        NSLayoutConstraint.activate([
            brandRow.topAnchor.constraint(equalTo: brandRowWrap.topAnchor),
            brandRow.bottomAnchor.constraint(equalTo: brandRowWrap.bottomAnchor),
            brandRow.centerXAnchor.constraint(equalTo: brandRowWrap.centerXAnchor)
        ])
        stack.addArrangedSubview(brandRowWrap)

        let titleLbl = UILabel()
        titleLbl.text = ServiceAppI18n.tr("demand_consent_title")
        titleLbl.font = ServiceTheme.boldFont(20)
        titleLbl.textColor = .white
        titleLbl.textAlignment = .center
        stack.addArrangedSubview(titleLbl)

        updateCheckStyle()
        checkButton.addTarget(self, action: #selector(toggleCheck), for: .touchUpInside)
        stack.addArrangedSubview(checkButton)

        let bodyLbl = UILabel()
        bodyLbl.text = ServiceAppI18n.tr("demand_consent_body")
        bodyLbl.font = ServiceTheme.regularFont(13)
        bodyLbl.textColor = UIColor(red: 192/255.0, green: 204/255.0, blue: 224/255.0, alpha: 1.0)
        bodyLbl.numberOfLines = 0
        stack.addArrangedSubview(bodyLbl)

        let backBtn = UIButton(type: .system)
        backBtn.setTitle(ServiceAppI18n.tr("demand_consent_back"), for: .normal)
        backBtn.setTitleColor(.white, for: .normal)
        backBtn.titleLabel?.font = ServiceTheme.mediumFont(15)
        backBtn.backgroundColor = UIColor.white.withAlphaComponent(0.12)
        backBtn.layer.cornerRadius = 10
        backBtn.heightAnchor.constraint(equalToConstant: 48).isActive = true
        backBtn.addTarget(self, action: #selector(backTapped), for: .touchUpInside)

        let sendBtn = UIButton(type: .system)
        sendBtn.setTitle(ServiceAppI18n.tr("demand_consent_send"), for: .normal)
        sendBtn.setTitleColor(.white, for: .normal)
        sendBtn.titleLabel?.font = ServiceTheme.boldFont(15)
        sendBtn.backgroundColor = UIColor(red: 10/255.0, green: 99/255.0, blue: 245/255.0, alpha: 1.0)
        sendBtn.layer.cornerRadius = 10
        sendBtn.heightAnchor.constraint(equalToConstant: 48).isActive = true
        sendBtn.addTarget(self, action: #selector(sendTapped), for: .touchUpInside)

        let btnRow = UIStackView(arrangedSubviews: [backBtn, sendBtn])
        btnRow.axis = .horizontal
        btnRow.distribution = .fillEqually
        btnRow.spacing = 10
        stack.addArrangedSubview(btnRow)

        NSLayoutConstraint.activate([
            card.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            card.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 22),
            card.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -22),

            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 22),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -22),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -20)
        ])
    }

    private func updateCheckStyle() {
        let icon = isShareChecked ? "checkmark.square.fill" : "square"
        let cfg = UIImage.SymbolConfiguration(pointSize: 20, weight: .semibold)
        checkButton.setImage(UIImage(systemName: icon, withConfiguration: cfg), for: .normal)
        checkButton.setTitle("  \(ServiceAppI18n.tr("demand_consent_checkbox"))", for: .normal)
        checkButton.tintColor = isShareChecked ? UIColor(red: 17/255.0, green: 112/255.0, blue: 255/255.0, alpha: 1.0) : .white
        checkButton.setTitleColor(.white, for: .normal)
        checkButton.titleLabel?.font = ServiceTheme.mediumFont(14)
        checkButton.titleLabel?.numberOfLines = 0
        checkButton.contentHorizontalAlignment = .left
    }

    @objc private func toggleCheck() {
        isShareChecked.toggle()
        updateCheckStyle()
    }

    @objc private func backTapped() {
        dismiss(animated: true)
    }

    @objc private func sendTapped() {
        let share = isShareChecked
        dismiss(animated: true) {
            self.onConfirm(share)
        }
    }
}
