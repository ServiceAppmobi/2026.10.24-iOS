//
//  SMSAndWhatsAppManager.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 Twilio SMS, WhatsApp & WebService Notification Parity)
//
//  Implements the exact Android 1.4.50 modules verified against the production APK & WebService:
//   1. PhoneNumberNormalizer (E.164 normalization, 6..15 digits, Italy +39 leading-zero preservation)
//   2. SmsSendLimiter (5-minute cooldown, max 3 SMS codes / 24h block per phone number via Twilio WebService)
//   3. RegistrationSmsCode (6-character alphanumeric uppercase OTP extraction regex matching Android)
//   4. WhatsAppInviteCampaign + WhatsAppInvitePromptViewController (1:1 InviteCampaign / InviteSchedule / WhatsAppInviteCard:
//      first delay 3 min after authenticated session start, 150 days x 6 rounds after send, 2 months x 24 rounds after decline)
//   5. AndroidInviteFriendsViewController (1:1 InviteFriendActivity -> POST /api/Register/RequestContacts
//      for WebService Twilio SMS [notificationType=1] & Email [notificationType=2] notifications)
//

import UIKit
import Contacts
import Alamofire
import SwiftyJSON
import UserNotifications

// MARK: - 1. PhoneNumberNormalizer (1:1 Android 1.4.50 PhoneNumberNormalizer.java)

enum PhoneNumberNormalizer {

    static let minDigits = 6
    static let maxDigits = 15
    private static let italyAreaDigits = "39"

    static func hasOnlyAllowedChars(_ raw: String) -> Bool {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        let regex = try? NSRegularExpression(pattern: "^[0-9+\\-\\s.()]+$")
        let range = NSRange(location: 0, length: (trimmed as NSString).length)
        return regex?.firstMatch(in: trimmed, options: [], range: range) != nil
    }

    static func isValidLength(_ normalizedLocal: String) -> Bool {
        let len = normalizedLocal.count
        return len >= minDigits && len <= maxDigits
    }

    /// Normalizes a local or international phone input against the selected country area code (e.g. "+48", "+55", "+39").
    static func normalize(raw: String, areaCode: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let areaDigits = areaCode.filter { $0.isNumber }
        var digits = trimmed.filter { $0.isNumber }

        // Strip international prefix ("+" or "00") and duplicate country code if user pasted full number
        let isInternational = trimmed.hasPrefix("+") || digits.hasPrefix("00")
        if digits.hasPrefix("00") {
            digits = String(digits.dropFirst(2))
        }
        if isInternational && !areaDigits.isEmpty && digits.hasPrefix(areaDigits) {
            digits = String(digits.dropFirst(areaDigits.count))
        } else if !areaDigits.isEmpty && digits.hasPrefix(areaDigits) && digits.count > areaDigits.count + 7 {
            digits = String(digits.dropFirst(areaDigits.count))
        }

        // Preserve leading zeros ONLY for Italy (+39), strip leading zeros everywhere else (exact Android 1.4.50 rule)
        if areaDigits != italyAreaDigits {
            while digits.hasPrefix("0") {
                digits.removeFirst()
            }
        }
        return digits
    }

    /// Area code (e.g. "+353") that an international input ("+353 87…", "00353…") starts with.
    /// iOS suggests the owner's number in this form; the longest known code wins ("+1" vs "+1242").
    static func internationalAreaCode(in raw: String, knownAreaCodes: [String]) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        var digits = trimmed.filter { $0.isNumber }
        if digits.hasPrefix("00") {
            digits = String(digits.dropFirst(2))
        } else if !trimmed.hasPrefix("+") {
            return nil
        }
        return knownAreaCodes
            .filter { code in
                let codeDigits = code.filter { $0.isNumber }
                return !codeDigits.isEmpty && digits.hasPrefix(codeDigits)
            }
            .max { $0.count < $1.count }
    }

    /// Returns full E.164 string sent to WebService POST /api/Register/AccountVerification (Twilio SMS)
    static func e164(raw: String, areaCode: String) -> String {
        let prefix = areaCode.hasPrefix("+") ? areaCode : "+\(areaCode.filter { $0.isNumber })"
        return prefix + normalize(raw: raw, areaCode: prefix)
    }
}

// MARK: - 2. SmsSendLimiter (1:1 Android 1.4.50 SmsSendLimiter.java)

final class SmsSendLimiter {

    static let shared = SmsSendLimiter()

    static let cooldownSeconds: TimeInterval = 5 * 60           // 5 minutes
    static let blockSeconds: TimeInterval = 24 * 60 * 60        // 24 hours
    static let maxSends = 3

    private let defaults = UserDefaults.standard
    private let suitePrefix = "sms_send_limiter."

    enum Status {
        case allowed
        case cooldown(retryAfterSeconds: TimeInterval)
        case blocked(retryAfterSeconds: TimeInterval)

        var isAllowed: Bool {
            if case .allowed = self { return true }
            return false
        }
    }

    private init() {}

    private func phoneKey(_ phone: String) -> String {
        let digits = phone.filter { $0.isNumber }
        return suitePrefix + (digits.isEmpty ? "default" : digits)
    }

    func check(phone: String, now: TimeInterval = Date().timeIntervalSince1970) -> Status {
        let key = phoneKey(phone)
        let blockedUntil = defaults.double(forKey: key + ".blocked")
        if blockedUntil > now {
            return .blocked(retryAfterSeconds: blockedUntil - now)
        }

        let lastSent = defaults.double(forKey: key + ".last")
        let count = defaults.integer(forKey: key + ".count")

        // Reset window automatically after 24h since last send
        if lastSent > 0 && (now - lastSent) >= Self.blockSeconds {
            return .allowed
        }

        if count >= Self.maxSends && lastSent > 0 {
            let remaining = max(0, (lastSent + Self.blockSeconds) - now)
            if remaining > 0 {
                return .blocked(retryAfterSeconds: remaining)
            }
        }

        if count > 0 && lastSent > 0 {
            let elapsed = now - lastSent
            if elapsed < Self.cooldownSeconds {
                return .cooldown(retryAfterSeconds: Self.cooldownSeconds - elapsed)
            }
        }
        return .allowed
    }

    func recordSent(phone: String, now: TimeInterval = Date().timeIntervalSince1970) {
        let key = phoneKey(phone)
        let blockedUntil = defaults.double(forKey: key + ".blocked")
        let lastSent = defaults.double(forKey: key + ".last")
        var count = defaults.integer(forKey: key + ".count")

        if (blockedUntil > 0 && now >= blockedUntil) || (lastSent > 0 && (now - lastSent) >= Self.blockSeconds) {
            count = 0
        }

        count += 1
        defaults.set(count, forKey: key + ".count")
        defaults.set(now, forKey: key + ".last")
        if count >= Self.maxSends {
            defaults.set(now + Self.blockSeconds, forKey: key + ".blocked")
        } else {
            defaults.set(0.0, forKey: key + ".blocked")
        }
    }

    /// Shows the exact Android 1.4.50 SMS rate-limit alert if sending is currently restricted.
    /// Returns true if blocked/on cooldown (caller should NOT call WebService).
    @discardableResult
    func presentLimitAlertIfNeeded(phone: String, from vc: UIViewController) -> Bool {
        let status = check(phone: phone)
        switch status {
        case .allowed:
            return false
        case .cooldown(let retryAfter):
            let mins = max(1, Int(ceil(retryAfter / 60.0)))
            let msg = String(format: ServiceAppI18n.tr("reg_sms_wait"), mins)
            vc.present(Helper.standardAlert(msg), animated: true)
            return true
        case .blocked(let retryAfter):
            let hours = max(1, Int(ceil(retryAfter / 3600.0)))
            let msg = String(format: ServiceAppI18n.tr("reg_sms_blocked"), hours)
            vc.present(Helper.standardAlert(msg), animated: true)
            return true
        }
    }
}

// MARK: - 3. RegistrationSmsCode (1:1 Android 1.4.50 RegistrationSmsCode.java)

enum RegistrationSmsCode {

    private static let codeRegex = try? NSRegularExpression(
        pattern: "(?<![A-Za-z0-9])([A-Za-z0-9]{6})(?![A-Za-z0-9])"
    )

    /// Extracts an unambiguous 6-character alphanumeric verification code (uppercased) from an SMS body or pasted text.
    static func extract(from text: String) -> String? {
        let nsText = text as NSString
        guard let matches = codeRegex?.matches(in: text, options: [], range: NSRange(location: 0, length: nsText.length)) else {
            return nil
        }

        var colonCandidates: [String] = []
        var digitCandidates: [String] = []

        for m in matches where m.numberOfRanges >= 2 {
            let code = nsText.substring(with: m.range(at: 1))
            let hasDigit = code.rangeOfCharacter(from: .decimalDigits) != nil
            guard hasDigit else { continue }

            let prefix = nsText.substring(to: m.range(at: 1).location).trimmingCharacters(in: .whitespacesAndNewlines)
            if prefix.hasSuffix(":") {
                colonCandidates.append(code.uppercased())
            }
            digitCandidates.append(code.uppercased())
        }

        if colonCandidates.count == 1 { return colonCandidates[0] }
        if digitCandidates.count == 1 { return digitCandidates[0] }
        return colonCandidates.first ?? digitCandidates.first
    }
}

// MARK: - 4. WhatsAppInviteCampaign (1:1 Android 1.4.50 InviteCampaign + InviteSchedule + WhatsAppInviteCard)

final class WhatsAppInviteCampaign {

    static let shared = WhatsAppInviteCampaign()

    static let firstDelaySeconds: TimeInterval = 3 * 60            // 3 minutes after login/session start
    static let sentIntervalSeconds: TimeInterval = 150 * 86400     // 150 days
    static let sentMaxRounds = 6
    static let declinedIntervalMonths = 2
    static let declinedMaxRounds = 24
    static let notificationIdentifier = "whatsapp_invite_campaign"

    private let defaults = UserDefaults.standard
    private let keyDueAt = "invite_campaign.due_at"
    private let keyRounds = "invite_campaign.rounds"
    private let keySentEver = "invite_campaign.sent_ever"
    private let keyFinished = "invite_campaign.finished"

    struct State {
        var dueAt: TimeInterval
        var rounds: Int
        var sentEver: Bool
        var finished: Bool
    }

    private init() {}

    func loadState() -> State {
        State(
            dueAt: defaults.double(forKey: keyDueAt),
            rounds: defaults.integer(forKey: keyRounds),
            sentEver: defaults.bool(forKey: keySentEver),
            finished: defaults.bool(forKey: keyFinished)
        )
    }

    private func saveState(_ s: State) {
        defaults.set(s.dueAt, forKey: keyDueAt)
        defaults.set(s.rounds, forKey: keyRounds)
        defaults.set(s.sentEver, forKey: keySentEver)
        defaults.set(s.finished, forKey: keyFinished)
    }

    /// Mirrors Android InviteCampaign.onSessionStart(context)
    func onSessionStart() {
        guard let token = Helper.getToken(), !token.isEmpty else {
            // Exact Android rule: "Invitation notification skipped without an authenticated session"
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Self.notificationIdentifier])
            return
        }

        let now = Date().timeIntervalSince1970
        var state = loadState()
        guard !state.finished else { return }

        if state.dueAt <= 0 {
            state.dueAt = now + Self.firstDelaySeconds
            saveState(state)
        }

        scheduleLocalNotification(at: state.dueAt, now: now)
    }

    /// Mirrors Android InviteCampaign.onSent(context) -> next due in 150 days, max 6 rounds
    func onSent() {
        let now = Date().timeIntervalSince1970
        var state = loadState()
        state.sentEver = true
        state.rounds += 1
        if state.rounds >= Self.sentMaxRounds {
            state.finished = true
            state.dueAt = 0
            saveState(state)
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Self.notificationIdentifier])
            return
        }
        state.dueAt = now + Self.sentIntervalSeconds
        saveState(state)
        scheduleLocalNotification(at: state.dueAt, now: now)
    }

    /// Mirrors Android InviteCampaign.onDeclined(context) -> next due in +2 months, max 24 rounds
    func onDeclined() {
        let nowDate = Date()
        let now = nowDate.timeIntervalSince1970
        var state = loadState()
        state.rounds += 1
        let maxRounds = state.sentEver ? Self.sentMaxRounds : Self.declinedMaxRounds
        if state.rounds >= maxRounds {
            state.finished = true
            state.dueAt = 0
            saveState(state)
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Self.notificationIdentifier])
            return
        }
        let nextDate = Calendar.current.date(byAdding: .month, value: Self.declinedIntervalMonths, to: nowDate)
            ?? nowDate.addingTimeInterval(60 * 86400)
        state.dueAt = nextDate.timeIntervalSince1970
        saveState(state)
        scheduleLocalNotification(at: state.dueAt, now: now)
    }

    private func scheduleLocalNotification(at dueAt: TimeInterval, now: TimeInterval) {
        let delay = max(10.0, dueAt - now)
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [Self.notificationIdentifier])

        let content = UNMutableNotificationContent()
        content.title = ServiceAppI18n.tr("whatsapp_invite_title")
        content.body = ServiceAppI18n.tr("whatsapp_invite_body")
        content.sound = .default
        content.categoryIdentifier = ServiceAppNotificationManager.Category.social.rawValue
        content.userInfo = [
            "type": "WhatsAppInvite",
            "inviteReceivedAt": Int64(dueAt * 1000)
        ]

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
        let req = UNNotificationRequest(identifier: Self.notificationIdentifier, content: content, trigger: trigger)
        center.add(req, withCompletionHandler: nil)
    }

    /// Opens WhatsApp / WhatsApp Business with the exact localized invite message + https://serviceapp.mobi/#/
    func shareViaWhatsApp(from vc: UIViewController, completion: (() -> Void)? = nil) {
        let message = ServiceAppI18n.tr("whatsapp_invite_message")
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&+#=?")
        let encoded = message.addingPercentEncoding(withAllowedCharacters: allowed) ?? ""

        if let waURL = URL(string: "whatsapp://send?text=\(encoded)"), UIApplication.shared.canOpenURL(waURL) {
            UIApplication.shared.open(waURL, options: [:]) { [weak self] ok in
                if ok { self?.onSent() }
                completion?()
            }
            return
        }

        if let smbURL = URL(string: "whatsapp-smb://send?text=\(encoded)"), UIApplication.shared.canOpenURL(smbURL) {
            UIApplication.shared.open(smbURL, options: [:]) { [weak self] ok in
                if ok { self?.onSent() }
                completion?()
            }
            return
        }

        // Web fallback / iOS Share Sheet so user can still send via WhatsApp or Messages
        let sheet = UIActivityViewController(activityItems: [message], applicationActivities: nil)
        sheet.completionWithItemsHandler = { [weak self] _, completed, _, _ in
            if completed { self?.onSent() }
            completion?()
        }
        if let pop = sheet.popoverPresentationController {
            pop.sourceView = vc.view
            pop.sourceRect = CGRect(x: vc.view.bounds.midX, y: vc.view.bounds.midY, width: 1, height: 1)
        }
        vc.present(sheet, animated: true)
    }
}

// MARK: - WhatsAppInvitePromptViewController (1:1 Android InvitePromptActivity + WhatsAppInviteCard)

final class WhatsAppInvitePromptViewController: UIViewController {

    private let cardView = UIView()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.black.withAlphaComponent(0.55)
        buildCard()
    }

    private func buildCard() {
        cardView.backgroundColor = .white
        cardView.layer.cornerRadius = 22
        cardView.layer.shadowColor = UIColor.black.cgColor
        cardView.layer.shadowOpacity = 0.22
        cardView.layer.shadowRadius = 18
        cardView.layer.shadowOffset = CGSize(width: 0, height: 8)
        cardView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(cardView)

        let stack = UIStackView()
        stack.axis = .vertical
        stack.alignment = .fill
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(stack)

        let logoWrap = UIView()
        let logo = ServiceAppLogoBadgeView()
        logo.translatesAutoresizingMaskIntoConstraints = false
        logoWrap.addSubview(logo)
        NSLayoutConstraint.activate([
            logo.topAnchor.constraint(equalTo: logoWrap.topAnchor),
            logo.bottomAnchor.constraint(equalTo: logoWrap.bottomAnchor),
            logo.centerXAnchor.constraint(equalTo: logoWrap.centerXAnchor),
            logo.widthAnchor.constraint(equalToConstant: 64),
            logo.heightAnchor.constraint(equalToConstant: 64)
        ])
        stack.addArrangedSubview(logoWrap)

        let titleLbl = UILabel()
        titleLbl.text = ServiceAppI18n.tr("whatsapp_invite_title")
        titleLbl.font = ServiceTheme.boldFont(19)
        titleLbl.textColor = UIColor(red: 15/255.0, green: 23/255.0, blue: 42/255.0, alpha: 1.0)
        titleLbl.textAlignment = .center
        titleLbl.numberOfLines = 0
        stack.addArrangedSubview(titleLbl)

        let bodyLbl = UILabel()
        bodyLbl.text = ServiceAppI18n.tr("whatsapp_invite_body")
        bodyLbl.font = ServiceTheme.regularFont(14)
        bodyLbl.textColor = UIColor(red: 71/255.0, green: 85/255.0, blue: 105/255.0, alpha: 1.0)
        bodyLbl.textAlignment = .center
        bodyLbl.numberOfLines = 0
        stack.addArrangedSubview(bodyLbl)

        let waBtn = ServiceTheme.makeAndroidWhatsAppButton(
            title: ServiceAppI18n.tr("whatsapp_invite_action"),
            height: 50
        )
        waBtn.addTarget(self, action: #selector(sendTapped), for: .touchUpInside)
        stack.addArrangedSubview(waBtn)

        let declineBtn = UIButton(type: .system)
        declineBtn.setTitle(ServiceAppI18n.tr("whatsapp_invite_not_now"), for: .normal)
        declineBtn.setTitleColor(UIColor(red: 100/255.0, green: 116/255.0, blue: 139/255.0, alpha: 1.0), for: .normal)
        declineBtn.titleLabel?.font = ServiceTheme.mediumFont(14)
        declineBtn.heightAnchor.constraint(equalToConstant: 42).isActive = true
        declineBtn.addTarget(self, action: #selector(declineTapped), for: .touchUpInside)
        stack.addArrangedSubview(declineBtn)

        NSLayoutConstraint.activate([
            cardView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            cardView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            cardView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),

            stack.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -16)
        ])
    }

    @objc private func sendTapped() {
        let presenter = presentingViewController
        dismiss(animated: true) {
            if let presenter = presenter {
                WhatsAppInviteCampaign.shared.shareViaWhatsApp(from: presenter)
            }
        }
    }

    @objc private func declineTapped() {
        WhatsAppInviteCampaign.shared.onDeclined()
        dismiss(animated: true)
    }
}

// MARK: - 5. AndroidInviteFriendsViewController (1:1 Android InviteFriendActivity -> POST /api/Register/RequestContacts)

final class AndroidInviteFriendsViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate {

    enum Channel: Int {
        case sms = 1    // Exact Android InviteFriendActivity.SMS_API_TYPE = 1 (WebService Twilio SMS)
        case email = 2  // Exact Android InviteFriendActivity.EMAIL_API_TYPE = 2 (WebService Email)
    }

    private struct SelectableContact {
        let id: String
        let firstName: String
        let lastName: String
        let displayName: String
        let phone: String?
        let email: String?
    }

    private let channel: Channel
    private let onFinish: (() -> Void)?

    private var allContacts: [SelectableContact] = []
    private var filteredContacts: [SelectableContact] = []
    private var selectedIds: Set<String> = []

    private let searchField = UITextField()
    private let tableView = UITableView(frame: .zero, style: .plain)
    private let emptyLabel = UILabel()
    private let sendButton = UIButton(type: .system)

    init(channel: Channel, onFinish: (() -> Void)? = nil) {
        self.channel = channel
        self.onFinish = onFinish
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ServiceTheme.androidInputBg
        navigationItem.title = channel == .sms
            ? ServiceAppI18n.tr("invite_contacts_title_sms")
            : ServiceAppI18n.tr("invite_contacts_title_email")
        navigationItem.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: self, action: #selector(closeTapped))

        setupUI()
        loadContacts()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
    }

    private func setupUI() {
        let searchBox = UIView()
        searchBox.backgroundColor = .white
        searchBox.layer.cornerRadius = 10
        searchBox.layer.borderWidth = 1
        searchBox.layer.borderColor = ServiceTheme.androidStroke.cgColor
        searchBox.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(searchBox)

        searchField.placeholder = ServiceAppI18n.tr("reg_search")
        searchField.font = ServiceTheme.regularFont(15)
        searchField.textColor = ServiceTheme.androidText1
        searchField.clearButtonMode = .whileEditing
        searchField.delegate = self
        searchField.addTarget(self, action: #selector(searchChanged), for: .editingChanged)
        searchField.translatesAutoresizingMaskIntoConstraints = false
        searchBox.addSubview(searchField)

        tableView.backgroundColor = .clear
        tableView.separatorColor = ServiceTheme.androidLineColor
        tableView.dataSource = self
        tableView.delegate = self
        tableView.keyboardDismissMode = .onDrag
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)

        emptyLabel.font = ServiceTheme.regularFont(14)
        emptyLabel.textColor = ServiceTheme.androidGrey1
        emptyLabel.textAlignment = .center
        emptyLabel.numberOfLines = 0
        emptyLabel.isHidden = true
        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(emptyLabel)

        sendButton.backgroundColor = ServiceTheme.androidMain
        sendButton.setTitleColor(.white, for: .normal)
        sendButton.titleLabel?.font = ServiceTheme.boldFont(15)
        sendButton.layer.cornerRadius = 10
        sendButton.addTarget(self, action: #selector(sendTapped), for: .touchUpInside)
        sendButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(sendButton)

        NSLayoutConstraint.activate([
            searchBox.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            searchBox.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            searchBox.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            searchBox.heightAnchor.constraint(equalToConstant: 46),

            searchField.leadingAnchor.constraint(equalTo: searchBox.leadingAnchor, constant: 12),
            searchField.trailingAnchor.constraint(equalTo: searchBox.trailingAnchor, constant: -12),
            searchField.topAnchor.constraint(equalTo: searchBox.topAnchor),
            searchField.bottomAnchor.constraint(equalTo: searchBox.bottomAnchor),

            sendButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            sendButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            sendButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -14),
            sendButton.heightAnchor.constraint(equalToConstant: 50),

            tableView.topAnchor.constraint(equalTo: searchBox.bottomAnchor, constant: 10),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: sendButton.topAnchor, constant: -10),

            emptyLabel.centerYAnchor.constraint(equalTo: tableView.centerYAnchor),
            emptyLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 28),
            emptyLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -28)
        ])

        updateSendButtonState()
    }

    private func updateSendButtonState() {
        let count = selectedIds.count
        sendButton.setTitle(String(format: ServiceAppI18n.tr("invite_contacts_send"), count), for: .normal)
        sendButton.isEnabled = count > 0
        sendButton.alpha = count > 0 ? 1.0 : 0.45
    }

    private func loadContacts() {
        let store = CNContactStore()
        store.requestAccess(for: .contacts) { [weak self] granted, _ in
            guard let self = self else { return }
            guard granted else {
                DispatchQueue.main.async {
                    self.emptyLabel.text = ServiceAppI18n.tr("invite_contacts_permission")
                    self.emptyLabel.isHidden = false
                }
                return
            }

            DispatchQueue.global(qos: .userInitiated).async {
                let keys: [CNKeyDescriptor] = [
                    CNContactIdentifierKey as CNKeyDescriptor,
                    CNContactGivenNameKey as CNKeyDescriptor,
                    CNContactFamilyNameKey as CNKeyDescriptor,
                    CNContactPhoneNumbersKey as CNKeyDescriptor,
                    CNContactEmailAddressesKey as CNKeyDescriptor
                ]
                let req = CNContactFetchRequest(keysToFetch: keys)
                var loaded: [SelectableContact] = []
                try? store.enumerateContacts(with: req) { contact, _ in
                    let first = contact.givenName.trimmingCharacters(in: .whitespacesAndNewlines)
                    let last = contact.familyName.trimmingCharacters(in: .whitespacesAndNewlines)
                    let phone = contact.phoneNumbers.first?.value.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
                    let email = contact.emailAddresses.first.map { String($0.value).trimmingCharacters(in: .whitespacesAndNewlines) }

                    if self.channel == .sms {
                        guard let p = phone, !p.isEmpty else { return }
                    } else {
                        guard let e = email, !e.isEmpty else { return }
                    }

                    let full = [first, last].filter { !$0.isEmpty }.joined(separator: " ")
                    let fallback = self.channel == .sms ? (phone ?? "") : (email ?? "")
                    loaded.append(SelectableContact(
                        id: contact.identifier,
                        firstName: first.isEmpty ? fallback : first,
                        lastName: last,
                        displayName: full.isEmpty ? fallback : full,
                        phone: phone,
                        email: email
                    ))
                }
                loaded.sort { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
                DispatchQueue.main.async {
                    self.allContacts = loaded
                    self.filteredContacts = loaded
                    self.emptyLabel.text = ServiceAppI18n.tr("invite_contacts_empty")
                    self.emptyLabel.isHidden = !loaded.isEmpty
                    self.tableView.reloadData()
                }
            }
        }
    }

    @objc private func searchChanged() {
        let q = (searchField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if q.isEmpty {
            filteredContacts = allContacts
        } else {
            filteredContacts = allContacts.filter {
                $0.displayName.lowercased().contains(q)
                || ($0.phone?.lowercased().contains(q) ?? false)
                || ($0.email?.lowercased().contains(q) ?? false)
            }
        }
        tableView.reloadData()
    }

    @objc private func closeTapped() {
        if let nav = navigationController, nav.viewControllers.count > 1 {
            nav.popViewController(animated: true)
            onFinish?()
        } else {
            dismiss(animated: true) { [weak self] in self?.onFinish?() }
        }
    }

    @objc private func sendTapped() {
        let chosen = allContacts.filter { selectedIds.contains($0.id) }
        guard !chosen.isEmpty,
              let token = Helper.getToken(),
              let url = IZURL.requestContactsEndpoint else { return }

        // Exact Android ContactApiModel / RecommendContact payload for POST /api/Register/RequestContacts
        let contactsPayload: [[String: Any]] = chosen.map { c in
            var dict: [String: Any] = [
                "name": c.firstName,
                "surname": c.lastName,
                "notificationType": channel.rawValue
            ]
            if let p = c.phone, !p.isEmpty { dict["phone"] = p } else { dict["phone"] = "" }
            if let e = c.email, !e.isEmpty { dict["email"] = e } else { dict["email"] = "" }
            return dict
        }

        let headers: HTTPHeaders = ["Content-Type": ContentType.json, "Authorization": token]
        LoadingView.cover()
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: ["contacts": contactsPayload], encoding: JSONEncoding.default, headers: headers)
            .responseJSON { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }
                guard response.result.isSuccess else {
                    self.present(Helper.standardAlert(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage), animated: true)
                    return
                }
                let code = response.response?.statusCode ?? 0
                if code == 200 || code == 204 {
                    let alert = Helper.standardAlert(ServiceAppI18n.tr("invite_contacts_sent")) { [weak self] in
                        self?.closeTapped()
                    }
                    self.present(alert, animated: true)
                } else {
                    let msg = (response.result.value.flatMap { JSON($0)["message"].string }) ?? Constants.defaultErrorMessage
                    self.present(Helper.standardAlert(msg), animated: true)
                }
            }
    }

    // MARK: - UITableViewDataSource / Delegate

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        filteredContacts.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "InviteContactCell")
            ?? UITableViewCell(style: .subtitle, reuseIdentifier: "InviteContactCell")
        let item = filteredContacts[indexPath.row]
        let isSelected = selectedIds.contains(item.id)

        cell.backgroundColor = .white
        cell.selectionStyle = .none
        cell.textLabel?.text = item.displayName
        cell.textLabel?.font = ServiceTheme.mediumFont(15)
        cell.textLabel?.textColor = ServiceTheme.androidText1
        cell.detailTextLabel?.text = channel == .sms ? item.phone : item.email
        cell.detailTextLabel?.font = ServiceTheme.regularFont(13)
        cell.detailTextLabel?.textColor = ServiceTheme.androidGrey1

        let iconName = isSelected ? "checkmark.circle.fill" : "circle"
        let iv = UIImageView(image: UIImage(systemName: iconName))
        iv.tintColor = isSelected ? ServiceTheme.androidMain : ServiceTheme.androidGrey1
        cell.accessoryView = iv
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let id = filteredContacts[indexPath.row].id
        if selectedIds.contains(id) {
            selectedIds.remove(id)
        } else {
            selectedIds.insert(id)
        }
        tableView.reloadRows(at: [indexPath], with: .none)
        updateSendButtonState()
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
}
