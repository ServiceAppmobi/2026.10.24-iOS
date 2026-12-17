//
//  Helper.swift
//  ServiceApp (iOS 15+, Swift 5 — Android 1.4.50 parity)
//

import UIKit
import Contacts
import KeychainSwift
import SwiftyJSON
import CoreLocation
import Alamofire
import MapKit

struct CreditCardTypeMatch {
    var regex: CreditCardRegex
    var typeId: String
}

enum CreditCardRegex: String {
    case visa = "^4[0-9]{12}(?:[0-9]{3})?$"
    case mastercard = "^5[1-5][0-9]{14}$"
    case americanexpress = "^3[47][0-9]{13}$"
    case discover = "^6(?:011|5[0-9]{2})[0-9]{12}$"
}

class Helper: NSObject {
    static let contactStore = CNContactStore()

    static func dateFormat(_ format: String) -> DateFormatter {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = format
        return dateFormatter
    }

    /// Redesigned Android 1.4.50 glowing dark-blue ServiceApp Message popup
    static func standardAlert(_ message: String) -> UIViewController {
        return ServiceAppMessageViewController(
            title: ServiceAppI18n.tr("message_title"),
            message: message,
            confirmTitle: ServiceAppI18n.tr("ok"),
            showAlertBadge: true
        )
    }

    /// Redesigned Message popup with custom OK callback
    static func standardAlert(_ message: String, onConfirm: @escaping () -> Void) -> UIViewController {
        return ServiceAppMessageViewController(
            title: ServiceAppI18n.tr("message_title"),
            message: message,
            confirmTitle: ServiceAppI18n.tr("ok"),
            showAlertBadge: true,
            onConfirm: onConfirm
        )
    }

    static func standardAlertDismissController(_ message: String, controller: UIViewController) -> UIViewController {
        return ServiceAppMessageViewController(
            title: ServiceAppI18n.tr("message_title"),
            message: message,
            confirmTitle: ServiceAppI18n.tr("ok"),
            showAlertBadge: true,
            onConfirm: { [weak controller] in
                controller?.dismiss(animated: true, completion: nil)
            }
        )
    }

    static func sortDictionaryByValuesAsc(_ dictionary: [String: String]) -> [String: String] {
        let sortedKeys = Array(dictionary.keys).sorted(by: <)
        var sortedDictionary = [String: String]()
        for key in sortedKeys {
            sortedDictionary[key] = dictionary[key]
        }
        return sortedDictionary
    }

    static func creditCardType(_ cardNumber: String) -> String? {
        let visa = CreditCardTypeMatch(regex: .visa, typeId: "936710000")
        let mastercard = CreditCardTypeMatch(regex: .mastercard, typeId: "936710002")
        let americanexpress = CreditCardTypeMatch(regex: .americanexpress, typeId: "936710001")
        let discover = CreditCardTypeMatch(regex: .discover, typeId: "936710003")

        let regexs: [CreditCardTypeMatch] = [visa, mastercard, americanexpress, discover]
        for card in regexs {
            if let regex = try? NSRegularExpression(pattern: card.regex.rawValue, options: []) {
                let matches = regex.matches(in: cardNumber, options: [], range: NSRange(location: 0, length: cardNumber.utf16.count))
                if !matches.isEmpty {
                    return card.typeId
                }
            }
        }
        return nil
    }

    static var currentViewController: UIViewController? {
        guard let root = ServiceTheme.keyWindow?.rootViewController else { return nil }
        if let nvc = root as? UINavigationController {
            return nvc.topViewController
        }
        return root.presentedViewController ?? root
    }

    static var languageAndCountryName: (String, String) {
        let languageCode = (Locale.current as NSLocale).object(forKey: .languageCode) as? String ?? "en"
        let countryCode = (Locale.current as NSLocale).object(forKey: .countryCode) as? String ?? Constants.DefaultCountryCode
        let countryName = (Locale.current as NSLocale).displayName(forKey: .countryCode, value: countryCode) ?? countryCode
        return (languageCode, countryName)
    }

    static var countryCode: String {
        return (Locale.current as NSLocale).object(forKey: .countryCode) as? String ?? Constants.DefaultCountryCode
    }

    static var culture: String {
        return Locale.preferredLanguages.first ?? Constants.DefaultCulture
    }

    static func requestForAccess(_ completionHandler: @escaping (_ accessGranted: Bool) -> Void) {
        let authorizationStatus = CNContactStore.authorizationStatus(for: .contacts)
        switch authorizationStatus {
        case .authorized:
            completionHandler(true)
        case .denied, .notDetermined:
            contactStore.requestAccess(for: .contacts) { access, _ in
                if access {
                    completionHandler(true)
                } else {
                    if authorizationStatus == .denied {
                        DispatchQueue.main.async {
                            let message = NSLocalizedString("Odmowa dostępu. Dostęp do kontaktów możesz zmienić w ustawieniach telefonu.", comment: "")
                            let alert = Helper.standardAlert(message)
                            currentViewController?.present(alert, animated: true, completion: nil)
                        }
                    }
                    completionHandler(false)
                }
            }
        default:
            completionHandler(false)
        }
    }

    static func getContactsFromAddressBook(_ notificationType: Int, completion: @escaping ([NotificationContact]) -> Void) {
        var contacts = [NotificationContact]()
        Helper.requestForAccess { accessGranted in
            if accessGranted {
                let keys: [CNKeyDescriptor] = [
                    CNContactGivenNameKey as CNKeyDescriptor,
                    CNContactFamilyNameKey as CNKeyDescriptor,
                    CNContactEmailAddressesKey as CNKeyDescriptor,
                    CNContactPhoneNumbersKey as CNKeyDescriptor
                ]
                let request = CNContactFetchRequest(keysToFetch: keys)
                do {
                    try Helper.contactStore.enumerateContacts(with: request) { contact, _ in
                        let cName = contact.givenName
                        let cSurname = contact.familyName
                        let cPhone = contact.phoneNumbers.first?.value.stringValue ?? ""
                        let cEmail = (contact.emailAddresses.first?.value as String?) ?? ""
                        let item = NotificationContact(name: cName, surname: cSurname, phone: cPhone, email: cEmail, notificationType: String(notificationType))
                        contacts.append(item)
                    }
                } catch {
                    print(error)
                }
            }
            completion(contacts)
        }
    }

    static func removeTokenInfo() {
        let keychain = KeychainSwift()
        keychain.delete(Keychain.token.rawValue)
        keychain.delete(Keychain.accountTypeId.rawValue)
        keychain.delete(Keychain.userData.rawValue)
        keychain.delete(Keychain.isCommunityMember.rawValue)
        UserDefaults.standard.removeObject(forKey: "sa_fallback_\(Keychain.token.rawValue)")
        UserDefaults.standard.removeObject(forKey: "sa_fallback_\(Keychain.accountTypeId.rawValue)")
        UserDefaults.standard.removeObject(forKey: "sa_fallback_\(Keychain.userData.rawValue)")
        UserDefaults.standard.removeObject(forKey: "sa_fallback_\(Keychain.isCommunityMember.rawValue)")
        // Session end: the Receptionist tenant belongs to the account, not
        // the device — clear it and all Receptionist data so the next
        // account does not inherit calls, billing or settings.
        ReceptionistAPI.shared.clearLocalDataForLogout()
        ReceptionistDemoStore.resetForLogout()
    }

    /// Raw login token with every leading "Bearer " prefix removed.
    /// `saveToken` used to prefix blindly, so a server answer that already
    /// carried the prefix was stored as "Bearer Bearer …" and rejected.
    static func rawToken(_ stored: String) -> String {
        var value = stored.trimmingCharacters(in: .whitespacesAndNewlines)
        while value.lowercased().hasPrefix("bearer ") {
            value = String(value.dropFirst("bearer ".count))
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return value
    }

@discardableResult static func saveToken(_ access_token: String) -> String {
        let token = Constants.TokenPrefix + " " + rawToken(access_token)
        let kc = KeychainSwift()
        let ok = kc.set(token, forKey: Keychain.token.rawValue)
        UserDefaults.standard.set(token, forKey: "sa_fallback_\(Keychain.token.rawValue)")
        #if DEBUG
        NSLog("[ServiceApp Keychain] saveToken ok=%d lastResultCode=%d len=%d", ok ? 1 : 0, kc.lastResultCode, token.count)
        #endif
        return token
    }

    static func getToken() -> String? {
        // Normalise on read as well, so a token stored by an older build
        // with a doubled (or missing) prefix still sends one valid header.
        if let token = KeychainSwift().get(Keychain.token.rawValue), !token.isEmpty {
            let raw = rawToken(token)
            return raw.isEmpty ? nil : Constants.TokenPrefix + " " + raw
        }
        guard let fallback = UserDefaults.standard.string(forKey: "sa_fallback_\(Keychain.token.rawValue)") else {
            return nil
        }
        let raw = rawToken(fallback)
        return raw.isEmpty ? nil : Constants.TokenPrefix + " " + raw
    }

    static func saveUserData(_ data: Data) {
        let kc = KeychainSwift()
        kc.delete(Keychain.userData.rawValue)
        kc.set(data, forKey: Keychain.userData.rawValue)
        UserDefaults.standard.set(data, forKey: "sa_fallback_\(Keychain.userData.rawValue)")
    }

    static func getUserData() -> Data? {
        if let data = KeychainSwift().getData(Keychain.userData.rawValue), !data.isEmpty {
            return data
        }
        return UserDefaults.standard.data(forKey: "sa_fallback_\(Keychain.userData.rawValue)")
    }

    static func saveIsCommunityMember(_ value: String) {
        KeychainSwift().set(value, forKey: Keychain.isCommunityMember.rawValue)
        UserDefaults.standard.set(value, forKey: "sa_fallback_\(Keychain.isCommunityMember.rawValue)")
    }

    static var isCommunityMember: Bool {
        if let val = KeychainSwift().get(Keychain.isCommunityMember.rawValue), !val.isEmpty {
            return val == "true"
        }
        return UserDefaults.standard.string(forKey: "sa_fallback_\(Keychain.isCommunityMember.rawValue)") == "true"
    }

    static func saveAccountTypeId(_ accountTypeId: String) {
        KeychainSwift().set(accountTypeId, forKey: Keychain.accountTypeId.rawValue)
        UserDefaults.standard.set(accountTypeId, forKey: "sa_fallback_\(Keychain.accountTypeId.rawValue)")
    }

    static var accountTypeId: String {
        if let id = KeychainSwift().get(Keychain.accountTypeId.rawValue), !id.isEmpty {
            return id
        }
        return UserDefaults.standard.string(forKey: "sa_fallback_\(Keychain.accountTypeId.rawValue)") ?? ""
    }

    private static let geofenceOverflowTag = 94501

    /// Wires the ☰ button to the left drawer.
    /// Root screens show it top-left, as in the redesign. Screens whose left slot holds a back button
    /// (pushed screens, or `leadingSlotTaken`) keep it on the right.
    /// Service Providers also get the ⋮ overflow with "Geofence — powiadomienia o przyjeździe" at the far right.
    static func AssignRevealMenuButton(_ viewController: UIViewController, menuButton: UIBarButtonItem, buttonBlueColor: Bool, leadingSlotTaken: Bool = false) {
        ServiceTheme.applyAndroidToolbarStyle(to: viewController.navigationController)
        if let reveal = viewController.revealViewController() {
            SideDrawer.shared.attach(to: reveal)
            let config = UIImage.SymbolConfiguration(pointSize: 16, weight: .bold)
            let icon = UIImage(systemName: "line.3.horizontal", withConfiguration: config) ?? UIImage(named: buttonBlueColor ? "icoMENUblue" : "icoMENUwht")
            let styledMenu = ServiceTheme.makeTopBarPillItem(
                image: icon,
                filled: false,
                accessibilityLabel: ServiceAppI18n.tr("drawer_menu_header"),
                target: reveal,
                action: #selector(SWRevealViewController.revealToggle(_:))
            )
            styledMenu.tag = menuButton.tag != 0 ? menuButton.tag : designKitMenuButtonTag

            let navigationController = viewController.navigationController
            let isPushed = navigationController != nil && navigationController?.viewControllers.first !== viewController
            if !isPushed && !leadingSlotTaken {
                var rightItems = viewController.navigationItem.rightBarButtonItems ?? []
                rightItems.removeAll { $0 === menuButton || $0.tag == designKitMenuButtonTag }
                viewController.navigationItem.rightBarButtonItems = rightItems
                viewController.navigationItem.leftBarButtonItem = styledMenu
            } else {
                var rightItems = viewController.navigationItem.rightBarButtonItems ?? []
                if let idx = rightItems.firstIndex(where: { $0 === menuButton }) {
                    rightItems[idx] = styledMenu
                } else {
                    rightItems.append(styledMenu)
                }
                viewController.navigationItem.rightBarButtonItems = rightItems
            }
        }
        attachAndroidGeofenceOverflowIfNeeded(to: viewController)
    }

    private static let designKitMenuButtonTag = 94502

    /// Gives the kit-based module screens the app's navigation bar style, unified back button, and on root screens the ☰ drawer button.
    static func installDesignKitHost() {
        guard DK.configureScreen == nil else { return }
        DK.configureScreen = { controller in
            ServiceTheme.applyAndroidToolbarStyle(to: controller.navigationController)
            let item = controller.navigationItem
            if let nav = controller.navigationController, nav.viewControllers.first !== controller {
                item.hidesBackButton = true
                item.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: nav, action: #selector(UINavigationController.popViewController(animated:)))
                return
            }
            let existing = (item.leftBarButtonItems ?? []) + (item.rightBarButtonItems ?? [])
            guard controller.revealViewController() != nil,
                  controller.navigationController?.viewControllers.first === controller,
                  !existing.contains(where: { $0.tag == designKitMenuButtonTag }) else { return }
            let menuButton = UIBarButtonItem(image: nil, style: .plain, target: nil, action: nil)
            menuButton.tag = designKitMenuButtonTag
            Helper.AssignRevealMenuButton(controller, menuButton: menuButton, buttonBlueColor: true)
        }
    }

    static func attachAndroidGeofenceOverflowIfNeeded(to viewController: UIViewController) {
        let isProvider = AccountType(rawValue: Helper.accountTypeId) == .ServiceProvider
        var items = viewController.navigationItem.rightBarButtonItems ?? []
        items.removeAll { $0.tag == geofenceOverflowTag }

        if isProvider {
            let geofenceAction = UIAction(
                title: ServiceAppI18n.tr("drawer_geofence"),
                image: UIImage(systemName: "location.circle.fill")
            ) { [weak viewController] _ in
                guard let vc = viewController else { return }
                ArrivalTrackingManager.shared.presentConsentScreen(from: vc)
            }
            let menu = UIMenu(title: "", children: [geofenceAction])
            let overflowImage = makeVerticalDotsIcon(color: DK.blue)
            let overflowItem = ServiceTheme.makeTopBarPillItem(
                image: overflowImage,
                accessibilityLabel: ServiceAppI18n.tr("drawer_geofence"),
                menu: menu
            )
            overflowItem.tag = geofenceOverflowTag
            items.insert(overflowItem, at: 0)
        }

        if !items.isEmpty {
            viewController.navigationItem.rightBarButtonItems = items
        }
    }

    static func refreshGeofenceOverflowMenus(in tabBarController: UITabBarController) {
        for vc in tabBarController.viewControllers ?? [] {
            if let nav = vc as? UINavigationController, let root = nav.viewControllers.first {
                attachAndroidGeofenceOverflowIfNeeded(to: root)
            }
        }
        if let profileRoot = ViewControllerTabs.cachedProfileNav?.viewControllers.first {
            attachAndroidGeofenceOverflowIfNeeded(to: profileRoot)
        }
    }

    private static func makeVerticalDotsIcon(color: UIColor) -> UIImage {
        let size = CGSize(width: 22, height: 22)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            color.setFill()
            let r: CGFloat = 2.1
            let cx = size.width / 2
            for cy in [5.0, 11.0, 17.0] as [CGFloat] {
                let rect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
                ctx.cgContext.fillEllipse(in: rect)
            }
        }.withRenderingMode(.alwaysTemplate)
    }

    static func dateTimeForLocalTimeZone(_ date: Date) -> Date? {
        let secondsFromGMT = TimeZone.current.secondsFromGMT()
        var comps = DateComponents()
        comps.second = secondsFromGMT
        return Calendar.current.date(byAdding: comps, to: date)
    }

    static func ServiceProvidersIds(_ row: Int?, serviceProviders: [ServiceProvider]) -> [String] {
        var ids = [String]()
        if let index = row, index < serviceProviders.count, let id = serviceProviders[index].id {
            ids.append(id)
        } else {
            for sp in serviceProviders {
                if let id = sp.id {
                    ids.append(id)
                }
            }
        }
        return ids
    }

    static func KilometersFromMeters(_ distance: Int?) -> String {
        guard let distance = distance else { return "" }
        let distanceInKilometers = Double(distance) / 1000.0
        let kilometers = Int(round(distanceInKilometers))
        return "\(kilometers) km"
    }

    static func setDateTimeForTextField(_ date: Date, dateTimeField: UITextField) {
        dateTimeField.text = Helper.dateFormat(Constants.LiteralDateTimeFormat).string(from: date)
    }

    static func setDateForTextField(_ date: Date, dateTimeField: UITextField) {
        dateTimeField.text = Helper.dateFormat(Constants.LiteralDateformat).string(from: date)
    }

    static func setTimeForTextField(_ date: Date, dateTimeField: UITextField) {
        dateTimeField.text = Helper.dateFormat(Constants.TimeFormat).string(from: date)
    }

    static func addSpinnerToView(_ spinner: UIActivityIndicatorView, view: UIView) {
        spinner.transform = CGAffineTransform(scaleX: 2, y: 2)
        spinner.color = Constants.BrandColor
        var frame = spinner.frame
        frame.origin.x = view.frame.size.width / 2
        frame.origin.y = view.frame.size.height / 3
        spinner.frame = frame
        view.addSubview(spinner)
        view.bringSubviewToFront(spinner)
    }

    static func trim(_ string: String?) -> String {
        return string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    static func centerMapOnLocation(_ location: CLLocation, _ mapView: MKMapView, _ regionRadius: CLLocationDistance = 1000) {
        let coordinateRegion = AndroidMapHelper.safeRegion(center: location.coordinate, radiusMeters: regionRadius)
        AndroidMapHelper.safeSetRegion(coordinateRegion, on: mapView, animated: true)
    }
}

class AlamofireSessionManager {
    static let sharedInstance: ServiceAppSession = ServiceAppSession()
}

// MARK: - Country Flag Helper (1:1 Android 1.4.50 CountryFlags parity — all ~250 ISO countries)

enum CountryFlagHelper {

    private static let nameToIsoMap: [String: String] = {
        var map: [String: String] = [:]
        let localeIds = [
            "en", "pl", "de", "fr", "es", "pt", "nl", "it",
            "ru", "tr", "ja", "zh-Hans", "zh-Hant", "uk", "cs", "sk",
            Locale.current.identifier
        ]
        for code in Locale.isoRegionCodes {
            let upper = code.uppercased()
            guard upper.count == 2 else { continue }
            map[upper.lowercased()] = upper
            for lid in localeIds {
                let loc = Locale(identifier: lid)
                if let localized = loc.localizedString(forRegionCode: upper), !localized.isEmpty {
                    map[normalizeKey(localized)] = upper
                }
            }
        }
        // Common API / backend aliases
        let aliases: [String: String] = [
            "poland": "PL", "polska": "PL",
            "united states": "US", "usa": "US", "stany zjednoczone": "US", "us": "US",
            "united kingdom": "GB", "uk": "GB", "great britain": "GB", "wielka brytania": "GB", "england": "GB",
            "germany": "DE", "niemcy": "DE", "deutschland": "DE",
            "brazil": "BR", "brasil": "BR", "brazylia": "BR",
            "czech republic": "CZ", "czechia": "CZ", "czechy": "CZ",
            "slovakia": "SK", "slowacja": "SK",
            "ukraine": "UA", "ukraina": "UA",
            "russia": "RU", "rosja": "RU", "russian federation": "RU",
            "netherlands": "NL", "holandia": "NL", "holland": "NL", "niderlandy": "NL",
            "france": "FR", "francja": "FR",
            "spain": "ES", "hiszpania": "ES",
            "italy": "IT", "wlochy": "IT",
            "portugal": "PT", "portugalia": "PT",
            "turkey": "TR", "turkiye": "TR", "turcja": "TR",
            "china": "CN", "chiny": "CN",
            "taiwan": "TW", "tajwan": "TW",
            "japan": "JP", "japonia": "JP",
            "south korea": "KR", "korea poludniowa": "KR", "korea": "KR",
            "switzerland": "CH", "szwajcaria": "CH",
            "austria": "AT", "belgium": "BE", "belgia": "BE",
            "sweden": "SE", "szwecja": "SE", "norway": "NO", "norwegia": "NO",
            "denmark": "DK", "dania": "DK", "finland": "FI", "finlandia": "FI",
            "ireland": "IE", "irlandia": "IE",
            "greece": "GR", "grecja": "GR",
            "hungary": "HU", "wegry": "HU",
            "romania": "RO", "rumunia": "RO",
            "bulgaria": "BG", "croatia": "HR", "chorwacja": "HR",
            "slovenia": "SI", "slowenia": "SI",
            "serbia": "RS", "lithuania": "LT", "litwa": "LT",
            "latvia": "LV", "lotwa": "LV", "estonia": "EE",
            "belarus": "BY", "bialorus": "BY",
            "moldova": "MD", "moldawia": "MD",
            "canada": "CA", "kanada": "CA",
            "mexico": "MX", "meksyk": "MX",
            "argentina": "AR", "argentyna": "AR",
            "chile": "CL", "colombia": "CO", "kolumbia": "CO", "peru": "PE",
            "australia": "AU", "new zealand": "NZ", "nowa zelandia": "NZ",
            "india": "IN", "indie": "IN",
            "united arab emirates": "AE", "uae": "AE", "zjednoczone emiraty arabskie": "AE",
            "saudi arabia": "SA", "arabia saudyjska": "SA",
            "israel": "IL", "izrael": "IL",
            "egypt": "EG", "egipt": "EG",
            "south africa": "ZA", "rpa": "ZA",
            "vietnam": "VN", "wietnam": "VN",
            "thailand": "TH", "tajlandia": "TH",
            "indonesia": "ID", "indonezja": "ID",
            "philippines": "PH", "filipiny": "PH",
            "malaysia": "MY", "malezja": "MY",
            "singapore": "SG", "singapur": "SG",
            "hong kong": "HK", "hongkong": "HK",
            "iceland": "IS", "islandia": "IS",
            "luxembourg": "LU", "luksemburg": "LU",
            "cyprus": "CY", "cypr": "CY", "malta": "MT",
            "bosnia and herzegovina": "BA", "bosnia i hercegowina": "BA",
            "north macedonia": "MK", "macedonia": "MK", "macedonia polnocna": "MK",
            "montenegro": "ME", "czarnogora": "ME",
            "albania": "AL", "georgia": "GE", "gruzja": "GE",
            "armenia": "AM", "azerbaijan": "AZ", "azerbejdzan": "AZ",
            "kazakhstan": "KZ", "kazachstan": "KZ",
            "ivory coast": "CI", "cote d'ivoire": "CI"
        ]
        for (k, v) in aliases {
            map[normalizeKey(k)] = v
        }
        return map
    }()

    private static let dialCodeToIso: [String: String] = [
        "48": "PL", "55": "BR", "49": "DE", "33": "FR", "34": "ES", "39": "IT",
        "31": "NL", "44": "GB", "351": "PT", "420": "CZ", "421": "SK", "380": "UA",
        "90": "TR", "81": "JP", "86": "CN", "886": "TW", "852": "HK", "853": "MO",
        "61": "AU", "64": "NZ", "43": "AT", "41": "CH", "32": "BE", "45": "DK",
        "46": "SE", "47": "NO", "358": "FI", "353": "IE", "30": "GR", "36": "HU",
        "40": "RO", "359": "BG", "385": "HR", "386": "SI", "381": "RS", "387": "BA",
        "382": "ME", "389": "MK", "355": "AL", "370": "LT", "371": "LV", "372": "EE",
        "375": "BY", "373": "MD", "354": "IS", "352": "LU", "356": "MT", "357": "CY",
        "91": "IN", "92": "PK", "880": "BD", "94": "LK", "977": "NP",
        "52": "MX", "54": "AR", "56": "CL", "57": "CO", "51": "PE", "58": "VE",
        "593": "EC", "591": "BO", "595": "PY", "598": "UY", "506": "CR", "507": "PA",
        "27": "ZA", "20": "EG", "212": "MA", "213": "DZ", "216": "TN", "234": "NG",
        "254": "KE", "233": "GH", "251": "ET", "255": "TZ",
        "971": "AE", "966": "SA", "974": "QA", "965": "KW", "973": "BH", "968": "OM",
        "972": "IL", "962": "JO", "961": "LB", "98": "IR", "964": "IQ",
        "82": "KR", "65": "SG", "60": "MY", "66": "TH", "84": "VN", "62": "ID", "63": "PH",
        "995": "GE", "374": "AM", "994": "AZ", "998": "UZ", "996": "KG", "992": "TJ",
        "1": "US", "7": "RU"
    ]

    private static func normalizeKey(_ s: String) -> String {
        let folded = s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
        return folded
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "  ", with: " ")
    }

    static func isoCode(explicitIso: String? = nil, name: String, areaCode: String? = nil) -> String? {
        if let raw = explicitIso?.trimmingCharacters(in: .whitespacesAndNewlines).uppercased(),
           raw.count == 2, raw.allSatisfy({ $0.isASCII && $0.isLetter }) {
            return raw
        }

        let norm = normalizeKey(name)
        if let exact = nameToIsoMap[norm] {
            return exact
        }

        // Handle "Poland (+48)" or parenthetical suffixes
        if let parenIdx = norm.firstIndex(of: "(") {
            let trimmed = String(norm[..<parenIdx]).trimmingCharacters(in: .whitespacesAndNewlines)
            if let hit = nameToIsoMap[trimmed] {
                return hit
            }
        }

        // Disambiguate shared dial codes (+1, +7, +44) by name first
        let digits = (areaCode ?? "").filter { $0.isNumber }
        if digits == "1" {
            if norm.contains("canad") || norm.contains("kanad") { return "CA" }
            if norm.contains("puerto") { return "PR" }
            return "US"
        }
        if digits == "7" {
            if norm.contains("kaz") { return "KZ" }
            return "RU"
        }
        if let byDial = dialCodeToIso[digits] {
            return byDial
        }

        // Prefix/contains fuzzy fallback for long official country names
        for (k, v) in nameToIsoMap where k.count >= 4 {
            if norm.contains(k) || k.contains(norm) {
                return v
            }
        }
        return nil
    }

    static func flagEmoji(forIsoCode iso: String?) -> String {
        guard let iso = iso?.uppercased(), iso.count == 2 else { return "🏳️" }
        var scalars = String.UnicodeScalarView()
        for scalar in iso.unicodeScalars {
            guard scalar.value >= 65 && scalar.value <= 90,
                  let regional = UnicodeScalar(127397 + scalar.value) else {
                return "🏳️"
            }
            scalars.append(regional)
        }
        return String(scalars)
    }

    static func flag(explicitIso: String? = nil, name: String, areaCode: String? = nil) -> String {
        return flagEmoji(forIsoCode: isoCode(explicitIso: explicitIso, name: name, areaCode: areaCode))
    }

    static func displayTitle(name: String, areaCode: String, explicitIso: String? = nil) -> String {
        let emoji = flag(explicitIso: explicitIso, name: name, areaCode: areaCode)
        return areaCode.isEmpty ? "\(emoji)  \(name)" : "\(emoji)  \(name) (\(areaCode))"
    }

    static func displayNameOnly(name: String, explicitIso: String? = nil) -> String {
        let emoji = flag(explicitIso: explicitIso, name: name, areaCode: nil)
        return "\(emoji)  \(name)"
    }
}

