//
//  AppDelegate.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 Notifications, Geofence & Processes)
//
//  Implements ALL Android 1.4.50 notification types, channels/categories, deduplication,
//  private-session binding, pre-permission prompt, calendar reminders, and deep-link routing:
//   1. geofence_arrival (200m / 2000m, inner-200m suppresses outer-2000m, order+stage dedup)
//   2. geofence_demand (provider-only, opens AndroidServiceAreaDialog)
//   3. ServicePromotion (nearby promoted provider / partner geofence)
//   4. PromotionReminder (opens PromoteCoordinator flow)
//   5. SavedSearchAvailable (shows match dialog + routes to Request tab)
//   6. NewEnquiry (routes to Enquiry / Pending Service Requests tab)
//   7. OrderAccepted (routes to My Orders / Accepted tab)
//   8. OrderCompleted (routes to My Orders / Finished tab)
//   9. OrderExpired (routes to My Orders / Pending tab)
//  10. ServiceCalendarReminder (local 1h before + at visit start, 1:1 ServiceCalendarAlarmReceiver)
//  11. WhatsAppInvite (opens WhatsApp share intent)
//

import UIKit
import DropDown
import Contacts
import CoreData
import Alamofire
import SwiftyJSON
import UserNotifications
import KeychainSwift
#if canImport(GoogleMaps)
import GoogleMaps
#endif
#if canImport(GooglePlaces)
import GooglePlaces
#endif
#if canImport(FirebaseCore)
import FirebaseCore
#endif
#if canImport(StripePaymentSheet)
import StripePaymentSheet
#endif
#if canImport(StripeCore)
import StripeCore
#elseif canImport(Stripe)
import Stripe
#endif
#if canImport(NewRelic)
import NewRelic
#endif

// MARK: - New Relic Telemetry Logger (1:1 Android NewRelicLogger Parity)

enum ServiceAppNewRelicLogger {
    private(set) static var isStarted = false

    static func startIfConfigured() {
        guard !isStarted else { return }
        let token = Constants.newRelicApplicationToken
        guard !token.isEmpty else { return }
        #if canImport(NewRelic)
        NewRelic.enableFeatures([
            .NRFeatureFlag_InteractionTracing,
            .NRFeatureFlag_CrashReporting,
            .NRFeatureFlag_NSURLSessionInstrumentation,
            .NRFeatureFlag_NetworkRequestEvents,
            .NRFeatureFlag_RequestErrorEvents,
            .NRFeatureFlag_DistributedTracing,
            .NRFeatureFlag_OfflineStorage
        ])
        NewRelic.start(withApplicationToken: token)
        isStarted = true
        #endif
    }

    static func setUserId(_ userId: String?) {
        guard isStarted else { return }
        #if canImport(NewRelic)
        let trimmed = userId?.trimmingCharacters(in: .whitespacesAndNewlines)
        _ = NewRelic.setUserId((trimmed?.isEmpty == false) ? trimmed : nil)
        #endif
    }

    static func logEvent(_ eventType: String, attributes: [String: Any] = [:]) {
        guard isStarted else { return }
        #if canImport(NewRelic)
        var merged = attributes
        merged["platform"] = "iOS"
        _ = NewRelic.recordCustomEvent(eventType, attributes: merged)
        #endif
    }

    static func logNotificationEvent(type: String, userId: String) {
        logEvent("NotificationEvent", attributes: [
            "notificationType": type,
            "userId": userId
        ])
    }

    static func logGeofenceEvent(_ eventType: String, attributes: [String: Any] = [:]) {
        logEvent(eventType, attributes: attributes)
    }
}

// MARK: - 1:1 Android 1.4.50 Notification Manager

final class ServiceAppNotificationManager {

    static let shared = ServiceAppNotificationManager()

    private let defaults = UserDefaults.standard
    private let promptShownKey = "sa_notif_preprompt_shown_v1"
    private let deviceIdKey = "sa_stable_device_uuid_v1"
    private let seenNotifIdsKey = "sa_seen_notif_keys_v1"
    private let arrival200ShownKey = "sa_arrival_200_orders_v1"

    /// Category IDs mirroring Android 1.4.50 notification channels
    enum Category: String, CaseIterable {
        case arrival = "serviceapp_arrival"
        case demand = "serviceapp_demand"
        case orders = "serviceapp_orders"
        case promotions = "serviceapp_promotions"
        case savedSearch = "serviceapp_saved_search"
        case calendar = "serviceapp_calendar"
        case social = "serviceapp_social"
    }

    /// Pending deep-link payload captured before main UI becomes visible
    private var pendingTapPayload: [AnyHashable: Any]?

    private init() {}

    // MARK: - Categories Setup

    func registerNotificationCategories() {
        let openAction = UNNotificationAction(
            identifier: "OPEN_ACTION",
            title: NSLocalizedString("Otwórz", comment: ""),
            options: [.foreground]
        )
        let categories = Category.allCases.map {
            UNNotificationCategory(identifier: $0.rawValue, actions: [openAction], intentIdentifiers: [], options: [.customDismissAction])
        }
        UNUserNotificationCenter.current().setNotificationCategories(Set(categories))
    }

    // MARK: - Stable Device UUID & Backend Push Token Registration

    var stableDeviceId: String {
        if let existing = defaults.string(forKey: deviceIdKey), !existing.isEmpty {
            return existing
        }
        let generated = UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
        defaults.set(generated, forKey: deviceIdKey)
        return generated
    }

    func syncPushTokenWithBackendIfLoggedIn() {
        guard let token = Helper.getToken(), !token.isEmpty,
              let deviceURL = IZURL.registerOrUpdateDeviceEndPoint else { return }

        let pushHandle = KeychainSwift().get(Keychain.deviceToken.rawValue)
            ?? AppDelegate.getAppDelegate().strDeviceToken
        guard !pushHandle.isEmpty else { return }

        let deviceId = stableDeviceId
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                guard Helper.getToken() == token else { return }
                let active = settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
                let headers: HTTPHeaders = ["Authorization": token, "Content-Type": ContentType.json]
                let langCode = String((Locale.preferredLanguages.first ?? "pl").prefix(2)).lowercased()
                let params: Parameters = [
                    "handle": pushHandle,
                    "deviceId": deviceId,
                    "platform": "iOS",
                    "isActive": active,
                    "operatingSystemVersion": UIDevice.current.systemVersion,
                    "serviceAppVersion": Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "",
                    "language": langCode
                ]
                AlamofireSessionManager.sharedInstance
                    .request(deviceURL, method: .post, parameters: params, encoding: JSONEncoding.default, headers: headers)
                    .responseJSON { _ in }
            }
        }
    }

    // MARK: - 1:1 Android 1.4.50 Pre-Permission Prompt (Glowing Dark Blue Modal)

    func presentPrePermissionPromptIfNeeded(from presenter: UIViewController) {
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            guard let self = self else { return }
            DispatchQueue.main.async {
                if settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional {
                    self.defaults.set(true, forKey: self.promptShownKey)
                    UIApplication.shared.registerForRemoteNotifications()
                    return
                }
                guard settings.authorizationStatus == .notDetermined else { return }
                guard !self.defaults.bool(forKey: self.promptShownKey) else { return }
                guard presenter.presentedViewController == nil else { return }
                let promptVC = NotificationPrePromptViewController { accepted in
                    self.defaults.set(true, forKey: self.promptShownKey)
                    if accepted {
                        AppDelegate.getAppDelegate().registerForRemoteNotification()
                    }
                }
                presenter.present(promptVC, animated: true)
            }
        }
    }

    // MARK: - Android 1.4.50 Premium Blue In-App Notification Banner + Local Notification Delivery

    /// Removes the product name from notification text supplied by either the app or the push backend.
    private func notificationTextWithoutBrand(_ value: String) -> String {
        let withoutBrand = value.replacingOccurrences(
            of: #"(?i)\bServiceApp\b"#,
            with: "",
            options: .regularExpression
        )
        return withoutBrand
            .replacingOccurrences(of: #"^[\s•·—–:|\-]+|[\s•·—–:|\-]+$"#, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private weak var activeBannerView: UIView?
    private var bannerDismissWorkItem: DispatchWorkItem?

    /// Delivers both a local system UNNotification AND the Android 1.4.50 Premium Blue in-app notification card
    /// when the app is active in the foreground so notifications are always visible and match Android graphics.
    func deliverLocalAndInAppNotification(
        identifier: String = "sa_local_\(UUID().uuidString.prefix(8))",
        title: String,
        body: String,
        type: String,
        category: Category = .orders,
        userInfo: [AnyHashable: Any] = [:]
    ) {
        var payload = userInfo
        if payload["type"] == nil { payload["type"] = type }

        let content = UNMutableNotificationContent()
        content.title = notificationTextWithoutBrand(title)
        content.body = notificationTextWithoutBrand(body)
        content.sound = .default
        content.categoryIdentifier = category.rawValue
        content.userInfo = payload

        let req = UNNotificationRequest(identifier: identifier, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(req, withCompletionHandler: nil)

        let uid: String = {
            if let data = Helper.getUserData(),
               let u = try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(data) as? User {
                return u.userId
            }
            return ""
        }()
        ServiceAppNewRelicLogger.logNotificationEvent(type: type, userId: uid)

        DispatchQueue.main.async {
            if UIApplication.shared.applicationState == .active {
                self.presentInAppBanner(title: content.title, body: content.body, type: type, userInfo: payload)
            }
        }
    }

    /// Presents an Android 1.4.50 Premium Blue notification banner at the top of the key window
    /// (dark-navy glass gradient, cyan glowing border, original ServiceApp Hexagon Logo, tap-to-open, swipe-to-dismiss).
    func presentInAppBanner(
        title: String,
        body: String,
        type: String = "general",
        userInfo: [AnyHashable: Any] = [:]
    ) {
        DispatchQueue.main.async {
            guard let window = ServiceTheme.keyWindow else { return }
            self.bannerDismissWorkItem?.cancel()
            self.activeBannerView?.removeFromSuperview()

            let banner = ServiceAppPremiumBlueBannerView(
                title: self.notificationTextWithoutBrand(title),
                body: self.notificationTextWithoutBrand(body),
                type: type,
                onTap: { [weak self] in
                    self?.dismissActiveBanner()
                    if !userInfo.isEmpty {
                        self?.handleNotificationTap(userInfo: userInfo)
                    }
                },
                onDismiss: { [weak self] in
                    self?.dismissActiveBanner()
                }
            )
            banner.translatesAutoresizingMaskIntoConstraints = false
            window.addSubview(banner)
            self.activeBannerView = banner

            let m = ResponsiveMetrics.forView(window)
            let topOffset = window.safeAreaInsets.top + 8
            let topConstraint = banner.topAnchor.constraint(equalTo: window.topAnchor, constant: -140)
            NSLayoutConstraint.activate([
                topConstraint,
                banner.leadingAnchor.constraint(equalTo: window.leadingAnchor, constant: m.horizontalMargin),
                banner.trailingAnchor.constraint(equalTo: window.trailingAnchor, constant: -m.horizontalMargin)
            ])
            window.layoutIfNeeded()

            let haptic = UINotificationFeedbackGenerator()
            haptic.notificationOccurred(.success)

            topConstraint.constant = topOffset
            UIView.animate(
                withDuration: 0.36,
                delay: 0,
                usingSpringWithDamping: 0.82,
                initialSpringVelocity: 0.6,
                options: [.allowUserInteraction]
            ) {
                window.layoutIfNeeded()
            }

            let work = DispatchWorkItem { [weak self] in
                self?.dismissActiveBanner()
            }
            self.bannerDismissWorkItem = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 5.0, execute: work)
        }
    }

    private func dismissActiveBanner() {
        bannerDismissWorkItem?.cancel()
        bannerDismissWorkItem = nil
        guard let banner = activeBannerView else { return }
        activeBannerView = nil
        UIView.animate(withDuration: 0.24, animations: {
            banner.alpha = 0
            banner.transform = CGAffineTransform(translationX: 0, y: -60)
        }, completion: { _ in
            banner.removeFromSuperview()
        })
    }

    // MARK: - Session-Bound Cleanup (1:1 Private Notifications & Logout Hygiene)

    func clearDeliveredSessionNotifications() {
        let center = UNUserNotificationCenter.current()
        center.removeAllDeliveredNotifications()
        // Cancel session-bound pending arrival/calendar alerts
        center.getPendingNotificationRequests { requests in
            let ids = requests.map { $0.identifier }.filter {
                $0.hasPrefix("arrival_") || $0.hasPrefix("demand_") || $0.hasPrefix("calendar_") || $0.hasPrefix("partner_promo_")
            }
            if !ids.isEmpty {
                center.removePendingNotificationRequests(withIdentifiers: ids)
            }
        }
        defaults.removeObject(forKey: seenNotifIdsKey)
        defaults.removeObject(forKey: arrival200ShownKey)
        DispatchQueue.main.async {
            UIApplication.shared.applicationIconBadgeNumber = 0
        }
    }

    // MARK: - Deduplication & Rules Engine (1:1 ArrivalNotifications + PushMessagingService)

    private func normalizedType(from userInfo: [AnyHashable: Any]) -> String {
        let candidates = ["type", "Type", "notificationType", "NotificationType", "eventType", "action"]
        for key in candidates {
            if let v = userInfo[key] as? String, !v.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return v.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        return ""
    }

    private func stringValue(_ userInfo: [AnyHashable: Any], keys: [String]) -> String {
        for key in keys {
            if let s = userInfo[key] as? String, !s.isEmpty { return s }
            if let n = userInfo[key] as? NSNumber { return n.stringValue }
        }
        return ""
    }

    /// Evaluates whether an incoming push should be displayed under Android 1.4.50 rules:
    /// - Private session check: drop private notifications when logged out.
    /// - Provider-only check: drop `geofence_demand` & `NewEnquiry` for Customer accounts.
    /// - Arrival 200m suppresses 2000m for the same orderId; each `(orderId, stage)` fires at most once.
    func shouldPresentIncomingNotification(userInfo: [AnyHashable: Any]) -> Bool {
        let rawType = normalizedType(from: userInfo)
        let lowerType = rawType.lowercased()

        // 1. Private-session guard (1:1 Android private session binding)
        let isLoggedIn = (Helper.getToken()?.isEmpty == false)
        if !isLoggedIn && !lowerType.isEmpty && lowerType != "whatsappinvite" {
            return false
        }

        // 2. Role guard (Provider-only notifications)
        let isProvider = (AccountType(rawValue: Helper.accountTypeId) == .ServiceProvider)
        if (lowerType == "geofence_demand" || lowerType == "newenquiry" || lowerType == "new_enquiry" || lowerType == "promotionreminder") && !isProvider {
            return false
        }

        // 3. Arrival 200m / 2000m deduplication & suppression rule
        if lowerType == "geofence_arrival" || lowerType == "arrival" {
            let orderId = stringValue(userInfo, keys: ["orderId", "serviceRequestId", "id", "OrderId"])
            let stage = stringValue(userInfo, keys: ["stage", "radiusMeters", "distanceMeters", "Stage"])
            if !orderId.isEmpty {
                var shown200 = Set(defaults.stringArray(forKey: arrival200ShownKey) ?? [])
                let is200 = (stage == "200" || stage.lowercased().contains("200m") || stage.lowercased() == "arrived")
                let is2000 = (stage == "2000" || stage.lowercased().contains("2000") || stage.lowercased().contains("approaching"))

                // Inner 200m suppresses any subsequent/late 2000m for same order
                if is2000 && shown200.contains(orderId) {
                    return false
                }
                let dedupKey = "arrival_\(orderId)_\(is200 ? "200" : (is2000 ? "2000" : stage))"
                var seen = Set(defaults.stringArray(forKey: seenNotifIdsKey) ?? [])
                if seen.contains(dedupKey) {
                    return false
                }
                seen.insert(dedupKey)
                defaults.set(Array(seen.suffix(120)), forKey: seenNotifIdsKey)

                if is200 {
                    shown200.insert(orderId)
                    defaults.set(Array(shown200.suffix(80)), forKey: arrival200ShownKey)
                    // Remove any still-visible 2000m notification for this order
                    UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: ["arrival_\(orderId)_2000"])
                }
            }
        }

        // 4. General messageId deduplication
        let messageId = stringValue(userInfo, keys: ["messageId", "notificationId", "gcm.message_id"])
        if !messageId.isEmpty {
            var seen = Set(defaults.stringArray(forKey: seenNotifIdsKey) ?? [])
            if seen.contains("msg_\(messageId)") { return false }
            seen.insert("msg_\(messageId)")
            defaults.set(Array(seen.suffix(120)), forKey: seenNotifIdsKey)
        }

        return true
    }

    /// Synthesizes a localized local notification for silent / data-only remote payloads
    /// matching Android 1.4.50 `FirebaseMessagingService.onMessageReceived`
    func handleDataOnlyRemotePayload(_ userInfo: [AnyHashable: Any]) {
        // If APNs already carries an alert banner, iOS presents it natively
        if let aps = userInfo["aps"] as? [AnyHashable: Any], aps["alert"] != nil {
            return
        }
        guard shouldPresentIncomingNotification(userInfo: userInfo) else { return }

        let rawType = normalizedType(from: userInfo)
        let lower = rawType.lowercased()
        let content = UNMutableNotificationContent()
        content.sound = .default
        content.userInfo = userInfo

        let explicitTitle = stringValue(userInfo, keys: ["title", "Title"])
        let explicitBody = stringValue(userInfo, keys: ["body", "message", "Body", "Message"])

        var identifier = "sa_push_\(Int(Date().timeIntervalSince1970))_\(UUID().uuidString.prefix(6))"

        switch lower {
        case "crm_campaign", "serviceapp_notification", "notification":
            // Data-only pushes must become a local notification; open the inbox
            // only when the user taps it (handled by handleNotificationTap).
            content.title = explicitTitle.isEmpty ? "ServiceApp" : explicitTitle
            content.body = explicitBody
            content.categoryIdentifier = Category.orders.rawValue
            identifier = "crm_notification_\(stringValue(userInfo, keys: ["notificationId", "id"]).isEmpty ? UUID().uuidString : stringValue(userInfo, keys: ["notificationId", "id"]))"

        case "geofence_arrival", "arrival":
            let orderId = stringValue(userInfo, keys: ["orderId", "serviceRequestId", "id"])
            let stage = stringValue(userInfo, keys: ["stage", "radiusMeters", "distanceMeters"])
            let is200 = (stage == "200" || stage.lowercased().contains("200m") || stage.lowercased() == "arrived")
            content.title = explicitTitle.isEmpty ? ServiceAppI18n.tr(is200 ? "notif_arrival_200_title" : "notif_arrival_2000_title") : explicitTitle
            content.body = explicitBody.isEmpty ? ServiceAppI18n.tr(is200 ? "notif_arrival_200_body" : "notif_arrival_2000_body") : explicitBody
            content.categoryIdentifier = Category.arrival.rawValue
            if !orderId.isEmpty {
                identifier = "arrival_\(orderId)_\(is200 ? "200" : "2000")"
            }

        case "geofence_demand", "demand":
            let countStr = stringValue(userInfo, keys: ["openRequestsCount", "count", "requestsCount"])
            let count = countStr.isEmpty ? "1+" : countStr
            content.title = explicitTitle.isEmpty ? ServiceAppI18n.tr("notif_demand_title") : explicitTitle
            content.body = explicitBody.isEmpty ? String(format: ServiceAppI18n.tr("notif_demand_body"), count) : explicitBody
            content.categoryIdentifier = Category.demand.rawValue
            identifier = "demand_\(Int(Date().timeIntervalSince1970 / 300))"

        case "servicepromotion", "service_promotion":
            content.title = explicitTitle.isEmpty ? ServiceAppI18n.tr("notif_promo_nearby_title") : explicitTitle
            content.body = explicitBody
            content.categoryIdentifier = Category.promotions.rawValue

        case "promotionreminder", "promotion_reminder":
            content.title = explicitTitle.isEmpty ? ServiceAppI18n.tr("notif_promo_reminder_title") : explicitTitle
            content.body = explicitBody.isEmpty ? ServiceAppI18n.tr("notif_promo_reminder_body") : explicitBody
            content.categoryIdentifier = Category.promotions.rawValue

        case "savedsearchavailable", "saved_search_available":
            let serviceName = stringValue(userInfo, keys: ["serviceName", "service", "ServiceName"])
            content.title = explicitTitle.isEmpty ? ServiceAppI18n.tr("notif_saved_search_title") : explicitTitle
            content.body = explicitBody.isEmpty
                ? String(format: ServiceAppI18n.tr("notif_saved_search_body"), serviceName.isEmpty ? "service" : serviceName)
                : explicitBody
            content.categoryIdentifier = Category.savedSearch.rawValue

        case "newenquiry", "new_enquiry":
            content.title = explicitTitle.isEmpty ? ServiceAppI18n.tr("notif_new_enquiry_title") : explicitTitle
            content.body = explicitBody
            content.categoryIdentifier = Category.orders.rawValue

        case "orderaccepted", "order_accepted":
            content.title = explicitTitle.isEmpty ? ServiceAppI18n.tr("notif_order_accepted_title") : explicitTitle
            content.body = explicitBody
            content.categoryIdentifier = Category.orders.rawValue

        case "ordercompleted", "order_completed":
            content.title = explicitTitle.isEmpty ? ServiceAppI18n.tr("notif_order_completed_title") : explicitTitle
            content.body = explicitBody
            content.categoryIdentifier = Category.orders.rawValue

        case "orderexpired", "order_expired":
            content.title = explicitTitle.isEmpty ? ServiceAppI18n.tr("notif_order_expired_title") : explicitTitle
            content.body = explicitBody
            content.categoryIdentifier = Category.orders.rawValue

        case "servicecalendarreminder", "calendar_reminder":
            content.title = explicitTitle.isEmpty ? ServiceAppI18n.tr("notif_calendar_reminder_title") : explicitTitle
            content.body = explicitBody
            content.categoryIdentifier = Category.calendar.rawValue

        case "whatsappinvite", "whatsapp_invite":
            content.title = explicitTitle.isEmpty ? ServiceAppI18n.tr("notif_whatsapp_invite_title") : explicitTitle
            content.body = explicitBody
            content.categoryIdentifier = Category.social.rawValue

        default:
            guard !explicitTitle.isEmpty || !explicitBody.isEmpty else { return }
            content.title = explicitTitle
            content.body = explicitBody
            content.categoryIdentifier = Category.orders.rawValue
        }

        content.title = notificationTextWithoutBrand(content.title)
        content.body = notificationTextWithoutBrand(content.body)
        let req = UNNotificationRequest(identifier: identifier, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(req, withCompletionHandler: nil)
        if UIApplication.shared.applicationState == .active {
            presentInAppBanner(title: content.title, body: content.body, type: lower, userInfo: userInfo)
        }
    }

    // MARK: - 1:1 Android 1.4.50 ServiceCalendarAlarmReceiver (Local Visit Reminders)

    func scheduleCalendarReminder(title: String, notes: String, startDate: Date, orderId: String? = nil) {
        let baseId = orderId ?? String(Int(startDate.timeIntervalSince1970))
        let now = Date()

        // 1. Reminder 1 hour before visit
        let oneHourBefore = startDate.addingTimeInterval(-3600)
        if oneHourBefore > now {
            let content = UNMutableNotificationContent()
            content.title = ServiceAppI18n.tr("notif_calendar_reminder_title")
            content.body = notificationTextWithoutBrand("\(title) — \(notes.isEmpty ? NSLocalizedString("Wizyta za 1 godzinę", comment: "") : notes)")
            content.sound = .default
            content.categoryIdentifier = Category.calendar.rawValue
            content.userInfo = ["type": "ServiceCalendarReminder", "orderId": baseId]
            let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: oneHourBefore)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let req = UNNotificationRequest(identifier: "calendar_\(baseId)_1h", content: content, trigger: trigger)
            UNUserNotificationCenter.current().add(req, withCompletionHandler: nil)
        }

        // 2. Reminder at visit start time
        if startDate > now {
            let content = UNMutableNotificationContent()
            content.title = ServiceAppI18n.tr("notif_calendar_reminder_title")
            content.body = notificationTextWithoutBrand(title)
            content.sound = .default
            content.categoryIdentifier = Category.calendar.rawValue
            content.userInfo = ["type": "ServiceCalendarReminder", "orderId": baseId]
            let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: startDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let req = UNNotificationRequest(identifier: "calendar_\(baseId)_start", content: content, trigger: trigger)
            UNUserNotificationCenter.current().add(req, withCompletionHandler: nil)
        }
    }

    // MARK: - Deep-Link Tap Routing (1:1 Android MainActivity Intent Handling)

    func handleNotificationTap(userInfo: [AnyHashable: Any]) {
        DispatchQueue.main.async {
            guard let tabs = ViewControllerTabs.activeTabBar else {
                self.pendingTapPayload = userInfo
                return
            }
            self.route(userInfo: userInfo, tabs: tabs)
        }
    }

    func flushPendingTapIfNeeded(tabs: ViewControllerTabs) {
        guard let payload = pendingTapPayload else { return }
        pendingTapPayload = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            self.route(userInfo: payload, tabs: tabs)
        }
    }

    private func route(userInfo: [AnyHashable: Any], tabs: ViewControllerTabs) {
        let lower = normalizedType(from: userInfo).lowercased()
        let topPresenter = topMostViewController(from: tabs)

        switch lower {
        case "geofence_arrival", "arrival", "orderaccepted", "order_accepted", "servicecalendarreminder", "calendar_reminder":
            tabs.selectTab(.myOrders)

        case "ordercompleted", "order_completed", "orderexpired", "order_expired":
            tabs.selectTab(.myOrders)

        case "newenquiry", "new_enquiry":
            // Enquiry exists only for providers; if absent, stay put
            // instead of landing on Receptionist by index.
            tabs.selectTab(.enquiry)

        case "receptionist", "receptionist_call", "receptionistcall", "ai_receptionist", "new_call", "missed_call":
            tabs.selectTab(.receptionist)

        case "geofence_demand", "demand":
            // 1:1 Android DemandNotifications: open Service Area picker so provider can expand range
            if AccountType(rawValue: Helper.accountTypeId) == .ServiceProvider {
                AndroidServiceAreaDialog.present(from: topPresenter) {
                    ArrivalTrackingManager.shared.syncAndStartIfNeeded()
                }
            }

        case "promotionreminder", "promotion_reminder":
            if AccountType(rawValue: Helper.accountTypeId) == .ServiceProvider {
                PromoteCoordinator.launchPromoteFlow(from: topPresenter)
            }

        case "servicepromotion", "service_promotion", "partner_proximity":
            let promotionId = stringValue(userInfo, keys: ["notificationId", "id"])
            if !promotionId.isEmpty && stringValue(userInfo, keys: ["deepLink"]).hasPrefix("serviceapp://promotion/") {
                ServiceAppNotificationInboxService.shared.presentPromotion(notificationId: promotionId, from: topPresenter)
                return
            }
            tabs.selectTab(.request)
            let title = stringValue(userInfo, keys: ["title", "partnerName"])
            let body = stringValue(userInfo, keys: ["body", "message"])
            if !body.isEmpty {
                let alert = UIAlertController(
                    title: title.isEmpty ? ServiceAppI18n.tr("notif_promo_nearby_title") : title,
                    message: body,
                    preferredStyle: .alert
                )
                alert.addAction(UIAlertAction(title: "OK", style: .default))
                topPresenter.present(alert, animated: true)
            }

        case "savedsearchavailable", "saved_search_available":
            tabs.selectTab(.request)
            let serviceName = stringValue(userInfo, keys: ["serviceName", "service"])
            let msg = String(format: ServiceAppI18n.tr("notif_saved_search_body"), serviceName.isEmpty ? "service" : serviceName)
            let alert = UIAlertController(title: ServiceAppI18n.tr("notif_saved_search_title"), message: msg, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: NSLocalizedString("Zamów usługę", comment: ""), style: .default))
            alert.addAction(UIAlertAction(title: NSLocalizedString("Później", comment: ""), style: .cancel))
            topPresenter.present(alert, animated: true)

        case "whatsappinvite", "whatsapp_invite":
            // 1:1 Android InvitePromptActivity + WhatsAppInviteCard
            let prompt = WhatsAppInvitePromptViewController()
            prompt.modalPresentationStyle = .overFullScreen
            prompt.modalTransitionStyle = .crossDissolve
            topPresenter.present(prompt, animated: true)

        case "arrival_wakeup":
            ArrivalTrackingManager.shared.syncAndStartIfNeeded()
            tabs.selectTab(.myOrders)

        default:
            break
        }
    }

    private func topMostViewController(from root: UIViewController) -> UIViewController {
        var current = root
        while let presented = current.presentedViewController {
            current = presented
        }
        return current
    }
}

// MARK: - Glowing Dark-Blue Notification Pre-Permission Prompt (1:1 Android 1.4.50)

final class NotificationPrePromptViewController: UIViewController {

    private let onDecision: (Bool) -> Void

    init(onDecision: @escaping (Bool) -> Void) {
        self.onDecision = onDecision
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.black.withAlphaComponent(0.60)

        let card = UIView()
        card.translatesAutoresizingMaskIntoConstraints = false
        card.backgroundColor = UIColor(red: 0x0B / 255.0, green: 0x16 / 255.0, blue: 0x30 / 255.0, alpha: 1.0)
        card.layer.cornerRadius = 18
        card.layer.borderWidth = 1.5
        card.layer.borderColor = ServiceTheme.androidMain.withAlphaComponent(0.75).cgColor
        card.layer.shadowColor = ServiceTheme.androidMain.cgColor
        card.layer.shadowOpacity = 0.45
        card.layer.shadowRadius = 20
        card.layer.shadowOffset = .zero
        view.addSubview(card)

        let logoWrap = UIView()
        let icon = ServiceAppLogoBadgeView()
        icon.translatesAutoresizingMaskIntoConstraints = false
        logoWrap.addSubview(icon)
        NSLayoutConstraint.activate([
            icon.topAnchor.constraint(equalTo: logoWrap.topAnchor),
            icon.bottomAnchor.constraint(equalTo: logoWrap.bottomAnchor),
            icon.centerXAnchor.constraint(equalTo: logoWrap.centerXAnchor),
            icon.widthAnchor.constraint(equalToConstant: 48),
            icon.heightAnchor.constraint(equalToConstant: 48)
        ])

        let titleLabel = UILabel()
        titleLabel.text = ""
        titleLabel.font = ServiceTheme.boldFont(20)
        titleLabel.textColor = .white
        titleLabel.textAlignment = .center

        let bodyLabel = UILabel()
        bodyLabel.text = ServiceAppI18n.tr("notif_prompt_body")
        bodyLabel.font = ServiceTheme.regularFont(14)
        bodyLabel.textColor = UIColor(white: 0.90, alpha: 1.0)
        bodyLabel.textAlignment = .center
        bodyLabel.numberOfLines = 0

        let allowBtn = UIButton(type: .system)
        allowBtn.setTitle(NSLocalizedString("Włącz powiadomienia", comment: ""), for: .normal)
        allowBtn.setTitleColor(.white, for: .normal)
        allowBtn.titleLabel?.font = ServiceTheme.semiBoldFont(15)
        allowBtn.backgroundColor = ServiceTheme.androidMain
        allowBtn.layer.cornerRadius = 10
        allowBtn.heightAnchor.constraint(equalToConstant: 48).isActive = true
        allowBtn.addTarget(self, action: #selector(allowTapped), for: .touchUpInside)

        let laterBtn = UIButton(type: .system)
        laterBtn.setTitle(ServiceAppI18n.tr("arrival_not_now"), for: .normal)
        laterBtn.setTitleColor(UIColor(white: 0.80, alpha: 1.0), for: .normal)
        laterBtn.titleLabel?.font = ServiceTheme.mediumFont(14)
        laterBtn.heightAnchor.constraint(equalToConstant: 40).isActive = true
        laterBtn.addTarget(self, action: #selector(laterTapped), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [logoWrap, titleLabel, bodyLabel, allowBtn, laterBtn])
        stack.axis = .vertical
        stack.spacing = 12
        stack.setCustomSpacing(18, after: bodyLabel)
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)

        NSLayoutConstraint.activate([
            card.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            card.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            card.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -18)
        ])
    }

    @objc private func allowTapped() {
        dismiss(animated: true) { self.onDecision(true) }
    }

    @objc private func laterTapped() {
        dismiss(animated: true) { self.onDecision(false) }
    }
}

// MARK: - Android 1.4.50 Premium Blue In-App Notification Banner (Matches ServiceApp Premium Blue Notifications)

final class ServiceAppPremiumBlueBannerView: UIView {

    private let gradientLayer = CAGradientLayer()
    private let accentBar = UIView()
    private let onTap: () -> Void
    private let onDismiss: () -> Void

    init(title: String, body: String, type: String, onTap: @escaping () -> Void, onDismiss: @escaping () -> Void) {
        self.onTap = onTap
        self.onDismiss = onDismiss
        super.init(frame: .zero)
        setupView(title: title, body: body, type: type)
    }

    required init?(coder: NSCoder) { fatalError() }

    private func setupView(title: String, body: String, type: String) {
        layer.cornerRadius = 18
        layer.borderWidth = 1.4
        layer.borderColor = UIColor(red: 63/255.0, green: 156/255.0, blue: 255/255.0, alpha: 0.85).cgColor
        layer.shadowColor = UIColor(red: 16/255.0, green: 112/255.0, blue: 255/255.0, alpha: 1.0).cgColor
        layer.shadowOpacity = 0.42
        layer.shadowRadius = 16
        layer.shadowOffset = CGSize(width: 0, height: 6)

        let clipWrap = UIView()
        clipWrap.layer.cornerRadius = 17
        clipWrap.clipsToBounds = true
        clipWrap.translatesAutoresizingMaskIntoConstraints = false
        addSubview(clipWrap)

        gradientLayer.colors = [
            UIColor(red: 11/255.0, green: 26/255.0, blue: 58/255.0, alpha: 0.97).cgColor,
            UIColor(red: 18/255.0, green: 49/255.0, blue: 108/255.0, alpha: 0.97).cgColor
        ]
        gradientLayer.startPoint = CGPoint(x: 0, y: 0)
        gradientLayer.endPoint = CGPoint(x: 1, y: 1)
        clipWrap.layer.insertSublayer(gradientLayer, at: 0)

        accentBar.backgroundColor = UIColor(red: 89/255.0, green: 201/255.0, blue: 247/255.0, alpha: 1.0)
        accentBar.translatesAutoresizingMaskIntoConstraints = false
        clipWrap.addSubview(accentBar)

        let appMetaLbl = UILabel()
        appMetaLbl.text = ServiceAppI18n.tr("notif_now_label")
        appMetaLbl.font = ServiceTheme.semiBoldFont(11)
        appMetaLbl.textColor = UIColor(red: 125/255.0, green: 211/255.0, blue: 252/255.0, alpha: 1.0)

        let titleLbl = UILabel()
        titleLbl.text = title
        titleLbl.font = ServiceTheme.boldFont(14.5)
        titleLbl.textColor = .white
        titleLbl.numberOfLines = 2

        let bodyLbl = UILabel()
        bodyLbl.text = body
        bodyLbl.font = ServiceTheme.regularFont(13)
        bodyLbl.textColor = UIColor(red: 214/255.0, green: 226/255.0, blue: 245/255.0, alpha: 1.0)
        bodyLbl.numberOfLines = 3
        bodyLbl.isHidden = body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        let textCol = UIStackView(arrangedSubviews: [appMetaLbl, titleLbl, bodyLbl])
        textCol.axis = .vertical
        textCol.spacing = 2

        let closeBtn = UIButton(type: .system)
        closeBtn.setImage(UIImage(systemName: "xmark"), for: .normal)
        closeBtn.tintColor = UIColor.white.withAlphaComponent(0.75)
        closeBtn.addTarget(self, action: #selector(handleDismiss), for: .touchUpInside)
        closeBtn.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            closeBtn.widthAnchor.constraint(equalToConstant: 26),
            closeBtn.heightAnchor.constraint(equalToConstant: 26)
        ])

        let row = UIStackView(arrangedSubviews: [textCol, closeBtn])
        row.axis = .horizontal
        row.alignment = .top
        row.spacing = 8
        row.translatesAutoresizingMaskIntoConstraints = false
        clipWrap.addSubview(row)

        NSLayoutConstraint.activate([
            clipWrap.topAnchor.constraint(equalTo: topAnchor),
            clipWrap.leadingAnchor.constraint(equalTo: leadingAnchor),
            clipWrap.trailingAnchor.constraint(equalTo: trailingAnchor),
            clipWrap.bottomAnchor.constraint(equalTo: bottomAnchor),

            accentBar.topAnchor.constraint(equalTo: clipWrap.topAnchor),
            accentBar.leadingAnchor.constraint(equalTo: clipWrap.leadingAnchor),
            accentBar.bottomAnchor.constraint(equalTo: clipWrap.bottomAnchor),
            accentBar.widthAnchor.constraint(equalToConstant: 4),

            row.topAnchor.constraint(equalTo: clipWrap.topAnchor, constant: 12),
            row.bottomAnchor.constraint(equalTo: clipWrap.bottomAnchor, constant: -12),
            row.leadingAnchor.constraint(equalTo: accentBar.trailingAnchor, constant: 12),
            row.trailingAnchor.constraint(equalTo: clipWrap.trailingAnchor, constant: -10)
        ])

        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        addGestureRecognizer(tap)

        let swipe = UISwipeGestureRecognizer(target: self, action: #selector(handleDismiss))
        swipe.direction = .up
        addGestureRecognizer(swipe)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradientLayer.frame = bounds
    }

    @objc private func handleTap() { onTap() }
    @objc private func handleDismiss() { onDismiss() }
}

// MARK: - AppDelegate

@main
class AppDelegate: UIResponder, UIApplicationDelegate, UNUserNotificationCenterDelegate {

    var window: UIWindow?
    var strDeviceToken: String = ""

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {

        ServiceAppNewRelicLogger.startIfConfigured()
        configureFirebaseIfPresent()
        configureGoogleMapsIfConfigured()
        configureStripeIfConfigured()

        DropDown.startListeningToKeyboard()
        setAppearance()

        UNUserNotificationCenter.current().delegate = self
        ServiceAppNotificationManager.shared.registerNotificationCategories()
        getNotificationSettings()

        // Handle cold-start notification tap
        if let remotePayload = launchOptions?[.remoteNotification] as? [AnyHashable: Any] {
            ServiceAppNotificationManager.shared.handleNotificationTap(userInfo: remotePayload)
        }

        // Resume geofencing & arrival reconciliation when launched by iOS region event or normally
        if Helper.getToken()?.isEmpty == false {
            ArrivalTrackingManager.shared.startPeriodicReconciliation()
            ArrivalTrackingManager.shared.syncAndStartIfNeeded()
        }

        return true
    }

    func application(_ application: UIApplication,
                     configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }

    func applicationDidBecomeActive(_ application: UIApplication) {
        UIApplication.shared.applicationIconBadgeNumber = 0
        if Helper.getToken()?.isEmpty == false {
            syncPushTokenWithBackendIfLoggedIn()
            ArrivalTrackingManager.shared.startPeriodicReconciliation()
            ArrivalTrackingManager.shared.syncAndStartIfNeeded()
            WhatsAppInviteCampaign.shared.onSessionStart()
        }
    }

    // MARK: - Safe SDK Bootstrap

    private func configureFirebaseIfPresent() {
        #if canImport(FirebaseCore)
        if Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil {
            FirebaseApp.configure()
        }
        #endif
    }

    private func configureGoogleMapsIfConfigured() {
        let key = Constants.googleMapsAPIKey
        guard !key.isEmpty, !key.hasPrefix("$("), !key.contains("YOUR_") else { return }
        #if canImport(GoogleMaps)
        GMSServices.provideAPIKey(key)
        #endif
        #if canImport(GooglePlaces)
        GMSPlacesClient.provideAPIKey(key)
        #endif
    }

    private func configureStripeIfConfigured() {
        let key = Constants.stripePublishableKey
        guard !key.isEmpty, !key.hasPrefix("$("), !key.contains("YOUR_") else { return }
        #if canImport(StripeCore) || canImport(Stripe)
        StripeAPI.defaultPublishableKey = key
        #endif
        #if canImport(StripePaymentSheet)
        STPAPIClient.shared.publishableKey = key
        #endif
    }

    func application(_ app: UIApplication,
                     open url: URL,
                     options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
        if url.scheme?.lowercased() == "serviceapp", url.host?.lowercased() == "invite-whatsapp" {
            if let tabs = ViewControllerTabs.activeTabBar {
                WhatsAppInviteCampaign.shared.shareViaWhatsApp(from: tabs)
            }
            return true
        }
        if url.scheme?.lowercased() == "serviceapp",
           let host = url.host?.lowercased(),
           host == "receptionist" || host == "calendar-connected" || host == "billing-success" {
            NotificationCenter.default.post(name: Notification.Name("ReceptionistExternalCallback"), object: url)
            return true
        }
        #if canImport(StripeCore) || canImport(Stripe)
        if StripeAPI.handleURLCallback(with: url) {
            return true
        }
        #endif
        return false
    }

    // MARK: - Push Notifications (1:1 Android 1.4.50)

    func syncPushTokenWithBackendIfLoggedIn() {
        ServiceAppNotificationManager.shared.syncPushTokenWithBackendIfLoggedIn()
    }

    func application(_ application: UIApplication,
                     didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        let token = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
        strDeviceToken = token
        KeychainSwift().set(token, forKey: Keychain.deviceToken.rawValue)
        syncPushTokenWithBackendIfLoggedIn()
    }

    func application(_ application: UIApplication,
                     didReceiveRemoteNotification userInfo: [AnyHashable: Any],
                     fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        ServiceAppNotificationManager.shared.handleDataOnlyRemotePayload(userInfo)
        // If backend signals new accepted/changed order, trigger immediate geofence reconciliation
        if Helper.getToken()?.isEmpty == false {
            ArrivalTrackingManager.shared.syncAndStartIfNeeded()
        }
        completionHandler(.newData)
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        let content = notification.request.content
        let userInfo = content.userInfo
        if ServiceAppNotificationManager.shared.shouldPresentIncomingNotification(userInfo: userInfo) {
            ServiceAppNotificationManager.shared.presentInAppBanner(
                title: content.title,
                body: content.body,
                type: (userInfo["type"] as? String) ?? "general",
                userInfo: userInfo
            )
            if #available(iOS 14.0, *) {
                completionHandler([.list, .badge, .sound])
            } else {
                completionHandler([.badge, .sound])
            }
        } else {
            completionHandler([])
        }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let userInfo = response.notification.request.content.userInfo
        ServiceAppNotificationManager.shared.handleNotificationTap(userInfo: userInfo)
        completionHandler()
    }

    func application(_ application: UIApplication,
                     didFailToRegisterForRemoteNotificationsWithError error: Error) {
        print("APNs registration failed: \(error.localizedDescription)")
    }

    func getNotificationSettings() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized else { return }
            DispatchQueue.main.async {
                UIApplication.shared.registerForRemoteNotifications()
            }
        }
    }

    func registerForRemoteNotification() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.sound, .alert, .badge]) { granted, error in
            if error == nil && granted {
                DispatchQueue.main.async {
                    UIApplication.shared.registerForRemoteNotifications()
                }
            }
        }
        getNotificationSettings()
    }

    // MARK: - Shared Accessor & Appearance

    class func getAppDelegate() -> AppDelegate {
        return UIApplication.shared.delegate as! AppDelegate
    }

    fileprivate func setAppearance() {
        // Match Android 1.4.50 activity_main.xml Toolbar: white bar, #33323A Poppins-Bold 18pt, #E2E2E2 divider
        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithOpaqueBackground()
        navAppearance.backgroundColor = ServiceTheme.m3Surface
        navAppearance.shadowColor = ServiceTheme.androidLineColor
        navAppearance.titleTextAttributes = [
            .foregroundColor: ServiceTheme.androidDarkText,
            .font: ServiceTheme.boldFont(18)
        ]
        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
        UINavigationBar.appearance().compactAppearance = navAppearance
        UINavigationBar.appearance().tintColor = ServiceTheme.androidMain

        // Match Android 1.4.50 BottomNavigationView + bnv_tab_item_foreground.xml (#3F9CFF active, #803F9CFF inactive, Poppins-Medium 10pt)
        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithOpaqueBackground()
        tabAppearance.backgroundColor = ServiceTheme.m3Surface
        tabAppearance.shadowColor = ServiceTheme.androidLineColor
        let tabFont = ServiceTheme.mediumFont(10)
        tabAppearance.stackedLayoutAppearance.normal.iconColor = ServiceTheme.androidMainTr50
        tabAppearance.stackedLayoutAppearance.normal.titleTextAttributes = [
            .foregroundColor: ServiceTheme.androidMainTr50,
            .font: tabFont
        ]
        tabAppearance.stackedLayoutAppearance.selected.iconColor = ServiceTheme.androidMain
        tabAppearance.stackedLayoutAppearance.selected.titleTextAttributes = [
            .foregroundColor: ServiceTheme.androidMain,
            .font: tabFont
        ]
        UITabBar.appearance().standardAppearance = tabAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabAppearance
        UITabBar.appearance().barTintColor = ServiceTheme.m3Surface
        UITabBar.appearance().tintColor = ServiceTheme.androidMain
        UITabBar.appearance().unselectedItemTintColor = ServiceTheme.androidMainTr50

        DropDown.appearance().textFont = ServiceTheme.regularFont(14)
        DropDown.appearance().backgroundColor = ServiceTheme.m3Surface
        DropDown.appearance().textColor = ServiceTheme.androidText1
        DropDown.appearance().cornerRadius = 10
        UILabel.appearance(whenContainedInInstancesOf: [UISegmentedControl.self]).numberOfLines = 0
    }
}

// MARK: - SceneDelegate (Required for iOS 27 UIScene Lifecycle)

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(_ scene: UIScene,
               willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        if self.window == nil {
            let win = UIWindow(windowScene: windowScene)
            let storyboard = UIStoryboard(name: "Main", bundle: nil)
            win.rootViewController = storyboard.instantiateInitialViewController()
            win.makeKeyAndVisible()
            self.window = win
        }
        AppDelegate.getAppDelegate().window = self.window

        if !connectionOptions.urlContexts.isEmpty {
            self.scene(scene, openURLContexts: connectionOptions.urlContexts)
        }
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        if let win = self.window {
            AppDelegate.getAppDelegate().window = win
        }
        AppDelegate.getAppDelegate().applicationDidBecomeActive(UIApplication.shared)
    }

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        for context in URLContexts {
            _ = AppDelegate.getAppDelegate().application(UIApplication.shared, open: context.url, options: [:])
        }
    }
}
