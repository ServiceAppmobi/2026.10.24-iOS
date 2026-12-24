import Foundation
import UIKit
import StripePaymentSheet

/// Client for the ServiceApp AI Receptionist backend (`/api/*`).
/// Identifies the tenant by its per-tenant API key (header `x-api-key`).
final class ReceptionistAPI {

    static let shared = ReceptionistAPI()

    struct Config: Codable {
        var tenantId: String
        var apiKey: String
        var baseURL: URL

        private static let tenantKey = "serviceapp_receptionist_tenant_id"
        private static let apiKeyKey = "serviceapp_receptionist_api_key"
        private static let baseURLKey = "serviceapp_receptionist_base_url"

        static func load() -> Config? {
            let d = UserDefaults.standard
            guard let id = d.string(forKey: tenantKey),
                  let key = d.string(forKey: apiKeyKey) else { return nil }
            let base = d.string(forKey: baseURLKey).flatMap(URL.init(string:))
                ?? URL(string: IZURL.baseWebServiceUrl)!
            return Config(tenantId: id, apiKey: key, baseURL: base)
        }

        func save() {
            let d = UserDefaults.standard
            d.set(tenantId, forKey: Config.tenantKey)
            d.set(apiKey, forKey: Config.apiKeyKey)
            d.set(baseURL.absoluteString, forKey: Config.baseURLKey)
        }
    }

    struct ReceptionistConfig: Codable {
        var businessName: String
        var receptionistName: String
        var greetingStyle: String      // "company" | "personal"
        var greetingText: String?
        var ownerName: String?
        var servicesText: String?
        var pricingText: String?
        var hoursText: String?
        var factsText: String?
        var transferNumber: String?
        var bookingEnabled: Bool
        var voiceName: String?
        var voiceLanguage: String?
        var speakingStyle: String?
        var mode: String?
        var ringDelaySeconds: Int?
        var visitDurationMinutes: Int?
        var acceptedLanguages: String?
        var smsConfirmation: Bool?
        var whatsappSummaries: Bool?
        var pushNotifications: Bool?

        enum CodingKeys: String, CodingKey {
            case businessName = "business_name"
            case receptionistName = "receptionist_name"
            case greetingStyle = "greeting_style"
            case greetingText = "greeting_text"
            case ownerName = "owner_name"
            case servicesText = "services_text"
            case pricingText = "pricing_text"
            case hoursText = "hours_text"
            case factsText = "facts_text"
            case transferNumber = "transfer_number"
            case bookingEnabled = "booking_enabled"
            case voiceName = "voice_name"
            case voiceLanguage = "voice_language"
            case speakingStyle = "speaking_style"
            case mode
            case ringDelaySeconds = "ring_delay_seconds"
            case visitDurationMinutes = "visit_duration_minutes"
            case acceptedLanguages = "accepted_languages"
            case smsConfirmation = "sms_confirmation"
            case whatsappSummaries = "whatsapp_summaries"
            case pushNotifications = "push_notifications"
        }
    }

    struct VoiceOption: Codable {
        var id: String
        var name: String
        var gender: String
        var style: String
        var languages: [String]
    }

    struct LiveTokenResponse: Codable {
        var token: String
        var model: String
        var voiceName: String
        var voiceLanguage: String
        var webSocketUrl: String
        var systemInstruction: String
        var expiresAt: String

        enum CodingKeys: String, CodingKey {
            case token, model
            case voiceName = "voice_name"
            case voiceLanguage = "voice_language"
            case webSocketUrl = "websocket_url"
            case systemInstruction = "system_instruction"
            case expiresAt = "expires_at"
        }
    }

    struct Booking: Codable {
        var id: String
        var callerName: String
        var callerPhone: String
        var callerEmail: String?
        var startsAt: String
        var mode: String
        var status: String
        var notes: String?

        var startsAtDate: Date {
            ISO8601DateFormatter().date(from: startsAt) ?? Date()
        }

        enum CodingKeys: String, CodingKey {
            case id, mode, status, notes
            case callerName = "caller_name"
            case callerPhone = "caller_phone"
            case callerEmail = "caller_email"
            case startsAt = "starts_at"
        }
    }

    struct TranscriptLine: Codable {
        var speaker: String?
        var role: String?
        var text: String
    }

    struct Call: Codable {
        var id: String
        var name: String
        var service: String
        var time: String
        var dateLabel: String
        var status: CallStatus
        var phone: String?
        var duration: String?
        var summary: String?
        var calendarNote: String?
        var recordingUrl: String?
        var transcript: [TranscriptLine]?

        var startedAtDate: Date {
            ISO8601DateFormatter().date(from: time) ?? Date()
        }

        enum CodingKeys: String, CodingKey {
            case id, name, service, time, dateLabel, status, phone, duration, summary, transcript
            case calendarNote
            case calendarNoteSnake = "calendar_note"
            case recordingUrl
            case recordingUrlSnake = "recording_url"
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            id = try c.decode(String.self, forKey: .id)
            name = try c.decode(String.self, forKey: .name)
            service = try c.decode(String.self, forKey: .service)
            time = try c.decode(String.self, forKey: .time)
            dateLabel = try c.decode(String.self, forKey: .dateLabel)
            status = try c.decode(CallStatus.self, forKey: .status)
            phone = try c.decodeIfPresent(String.self, forKey: .phone)
            duration = try c.decodeIfPresent(String.self, forKey: .duration)
            summary = try c.decodeIfPresent(String.self, forKey: .summary)
            calendarNote = try c.decodeIfPresent(String.self, forKey: .calendarNote)
                ?? c.decodeIfPresent(String.self, forKey: .calendarNoteSnake)
            recordingUrl = try c.decodeIfPresent(String.self, forKey: .recordingUrl)
                ?? c.decodeIfPresent(String.self, forKey: .recordingUrlSnake)
            transcript = try c.decodeIfPresent([TranscriptLine].self, forKey: .transcript)
        }

        func encode(to encoder: Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(id, forKey: .id)
            try c.encode(name, forKey: .name)
            try c.encode(service, forKey: .service)
            try c.encode(time, forKey: .time)
            try c.encode(dateLabel, forKey: .dateLabel)
            try c.encode(status, forKey: .status)
            try c.encodeIfPresent(phone, forKey: .phone)
            try c.encodeIfPresent(duration, forKey: .duration)
            try c.encodeIfPresent(summary, forKey: .summary)
            try c.encodeIfPresent(calendarNote, forKey: .calendarNoteSnake)
            try c.encodeIfPresent(recordingUrl, forKey: .recordingUrlSnake)
            try c.encodeIfPresent(transcript, forKey: .transcript)
        }
    }

    enum CallStatus: String, Codable {
        case answered, missed, callback
        var title: String { rawValue.capitalized }
        var tint: UIColor { self == .missed ? .systemRed : .systemGreen }
        var background: UIColor { tint.withAlphaComponent(0.12) }
    }

    struct TenantInfo: Codable {
        var id: String
        var apiKey: String?
        var config: ReceptionistConfig?
        var phones: [PhoneNumber]

        enum CodingKeys: String, CodingKey {
            case id, config, phones
            case apiKey = "api_key"
        }
    }

    struct PhoneNumber: Codable {
        var id: String
        var phone_number: String
        var country: String
        var status: String
    }

    struct ForwardingPayload: Codable {
        var forwarding_number: String
        var code_when_no_answer: String
        var code_always: String
        var disable_code: String
    }

    /// Hosted inside the existing ServiceApp Elastic Beanstalk backend (shared with iOS & Android).
    private static let productionBaseURL = URL(string: IZURL.baseWebServiceUrl)!

    private var cfg: Config?
    private init() {
        cfg = Config.load()
        // All Receptionist requests must use the same production API as the
        // main ServiceApp payment flows. Migrate any persisted legacy host.
        if var saved = cfg, saved.baseURL != Self.productionBaseURL {
            saved.baseURL = Self.productionBaseURL
            saved.save()
            cfg = saved
        }
    }

    var isLinked: Bool { cfg != nil }
    var currentTenantId: String? { cfg?.tenantId }
    var baseURL: URL? { Self.productionBaseURL }
    var apiKey: String? { cfg?.apiKey }

    /// Login token for `Authorization: Bearer …`. `Helper.saveToken` already
    /// stores it with the "Bearer " prefix; normalise defensively so a raw
    /// token stored by an older build still sends a valid header. Backend
    /// 161 rejects provision/tenant calls without this header (401), which
    /// the UI used to misreport as "No connection".
    private func addLoginAuthorization(to req: inout URLRequest) {
        guard let stored = Helper.getToken() else { return }
        // An expired JWT must not ride along: tenant routes also accept
        // the per-tenant x-api-key, and a backend that validates a
        // present-but-expired Bearer would 401 a call the api key alone
        // would have passed. Provisioning checks the session separately
        // and asks for a fresh login.
        if let exp = Self.jwtClaims(Helper.rawToken(stored))?["exp"] as? NSNumber,
           exp.doubleValue <= Date().timeIntervalSince1970 {
            return
        }
        // Helper.getToken() already collapses repeated/missing prefixes.
        req.setValue(stored, forHTTPHeaderField: "Authorization")
    }

    /// True when a usable login session exists. A missing token, or a JWT
    /// whose `exp` has passed, can never prove tenant ownership, so
    /// provisioning must stop with a friendly re-login message instead of
    /// unlinking the tenant and looping on HTTP 401. Non-JWT (opaque)
    /// tokens have no readable expiry and are left to the backend.
    static var hasUsableLoginSession: Bool {
        guard let stored = Helper.getToken() else { return false }
        let raw = Helper.rawToken(stored)
        guard !raw.isEmpty else { return false }
        if let exp = jwtClaims(raw)?["exp"] as? NSNumber {
            return exp.doubleValue > Date().timeIntervalSince1970
        }
        return true
    }

    /// Decoded JWT payload (identity/expiry hints only — never trusted for
    /// authorisation; the backend verifies the signature), or nil for an
    /// opaque token.
    private static func jwtClaims(_ raw: String) -> [String: Any]? {
        let parts = raw.split(separator: ".")
        guard parts.count == 3 else { return nil }
        var base64 = String(parts[1])
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        while base64.count % 4 != 0 { base64 += "=" }
        guard let data = Data(base64Encoded: base64),
              let object = try? JSONSerialization.jsonObject(with: data),
              let claims = object as? [String: Any] else { return nil }
        return claims
    }

    /// The signed-in account's identity for `user_id` — NEVER the device id.
    ///
    /// Root cause of the build-187 "HTTP 401:
    /// tenant_recovery_requires_login": the screens read UserDefaults keys
    /// "login"/"userEmail" that nothing in the app ever writes, so
    /// `user_id` always fell back to `identifierForVendor`. Tenants were
    /// therefore created owned by a device UUID, while the login Bearer
    /// proves the account identity — the two can never match, so backend
    /// 164 rightly refused to hand the tenant (and its api key) back.
    ///
    /// Prefer the archived profile's userId, then its e-mail, then the
    /// usual JWT identity claims. The backend remains the authority: it
    /// derives ownership from the verified Bearer, this value is only the
    /// lookup hint that must agree with it.
    static func loginIdentity() -> String? {
        if let data = Helper.getUserData(),
           let user = (try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(data)) as? User {
            if !user.userId.trimmingCharacters(in: .whitespaces).isEmpty { return user.userId }
            if !user.email.trimmingCharacters(in: .whitespaces).isEmpty { return user.email }
        }
        if let stored = Helper.getToken(),
           let claims = jwtClaims(Helper.rawToken(stored)) {
            for key in ["sub", "nameid",
                        "http://schemas.xmlsoap.org/ws/2005/05/identity/claims/nameidentifier",
                        "unique_name", "upn", "email", "login", "username"] {
                if let value = claims[key] as? String,
                   !value.trimmingCharacters(in: .whitespaces).isEmpty {
                    return value
                }
            }
            if let value = claims["sub"] as? NSNumber { return value.stringValue }
        }
        return nil
    }

    /// Friendly, localised text for auth/tenant failures. Raw backend
    /// codes (e.g. `tenant_recovery_requires_login`) are for logs, never
    /// for the screen.
    static func friendlyAuthMessage(sessionExpired: Bool = false) -> String {
        switch ServiceAppI18n.currentLanguageCode {
        case "pl":
            return sessionExpired
                ? "Sesja wygasła. Zaloguj się ponownie, aby otworzyć Recepcjonistkę."
                : "Nie udało się połączyć konta z Recepcjonistką. Zaloguj się ponownie i spróbuj jeszcze raz."
        case "pt":
            return sessionExpired
                ? "A sessão expirou. Faça login novamente para abrir a Recepcionista."
                : "Não foi possível vincular a conta à Recepcionista. Faça login novamente e tente outra vez."
        case "es":
            return sessionExpired
                ? "La sesión ha caducado. Inicia sesión de nuevo para abrir la Recepcionista."
                : "No se pudo vincular la cuenta con la Recepcionista. Inicia sesión de nuevo e inténtalo otra vez."
        default:
            return sessionExpired
                ? "Your session has expired. Log in again to open your Receptionist."
                : "We could not link your account to your Receptionist. Log in again and try once more."
        }
    }

    static func sessionExpiredError() -> NSError {
        NSError(domain: "ReceptionistAPI", code: 401,
                userInfo: [NSLocalizedDescriptionKey: friendlyAuthMessage(sessionExpired: true),
                           "ReceptionistErrorCode": "session_expired"])
    }

    /// Real HTTP error (status + backend message) instead of a generic
    /// `URLError(.badServerResponse)`, so the UI can show e.g.
    /// "HTTP 401: …" rather than "No connection" for a server answer.
    static func httpError(data: Data, http: HTTPURLResponse, domain: String = "ReceptionistAPI") -> NSError {
        struct ErrBody: Decodable {
            var error: String?
            var message: String?
            var Message: String?
            var title: String?
            var detail: String?
        }
        let body = try? JSONDecoder().decode(ErrBody.self, from: data)
        var msg = body?.error ?? body?.message ?? body?.Message ?? body?.detail ?? body?.title
        if msg == nil, let text = String(data: data, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !text.isEmpty, !text.hasPrefix("<") {
            msg = String(text.prefix(200))
        }
        // Machine-readable backend code stays in userInfo for the
        // self-heal logic; the user only ever sees friendly text.
        let machineCode = (msg ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let knownAuthCodes = ["tenant_recovery_requires_login",
                              "tenant_ownership_required",
                              "unauthorized", "invalid_token", "token_expired"]
        let description: String
        if http.statusCode == 401 || knownAuthCodes.contains(machineCode) {
            description = friendlyAuthMessage(
                sessionExpired: machineCode == "token_expired" || !hasUsableLoginSession)
        } else if machineCode.contains("_") && !machineCode.contains(" ") {
            // Unknown snake_case code: still never show it raw.
            description = "HTTP \(http.statusCode)"
        } else {
            description = msg.map { "HTTP \(http.statusCode): \($0)" }
                ?? "HTTP \(http.statusCode)"
        }
        return NSError(domain: domain, code: http.statusCode,
                       userInfo: [NSLocalizedDescriptionKey: description,
                                  "ReceptionistErrorCode": machineCode])
    }

    /// Message to show for a server (HTTP) failure, or nil for a genuine
    /// network failure (offline/timeout), where "No connection" is correct.
    static func displayMessage(for error: Error) -> String? {
        let ns = error as NSError
        guard ["ReceptionistAPI", "ReceptionistBilling", "ReceptionistPIX"].contains(ns.domain),
              (400...599).contains(ns.code) else { return nil }
        if ns.code == 401 { return friendlyAuthMessage(sessionExpired: !hasUsableLoginSession) }
        return String(ns.localizedDescription.prefix(200))
    }

    /// One retry on timeout only (slow first hit on the backend); other
    /// errors, and a second timeout, propagate unchanged.
    private func dataRetryingTimeoutOnce(for req: URLRequest) async throws -> (Data, URLResponse) {
        do {
            return try await URLSession.shared.data(for: req)
        } catch let error as URLError where error.code == .timedOut {
            return try await URLSession.shared.data(for: req)
        }
    }

    /// Old tenant link captured before unlinking, offered to the backend
    /// as ownership proof on the recovery retry so it can migrate the
    /// existing subscription/settings instead of starting empty.
    /// Transient only — never persisted beyond the stored config itself.
    private var recoveryProof: Config?

    /// Automatically provisions or retrieves the Receptionist tenant for
    /// the signed-in account on Elastic Beanstalk.
    ///
    /// Self-heal for a stale/device-owned tenant (build 187 loop):
    /// 1. `user_id` is the LOGIN identity (see `loginIdentity()`); a
    ///    caller-supplied device UUID is ignored, never sent.
    /// 2. If the backend still answers 401
    ///    `tenant_recovery_requires_login` — an existing tenant is owned
    ///    by something the Bearer cannot prove (the old device UUID) —
    ///    retry once with NO `user_id`, so the backend creates/links the
    ///    tenant for the verified Bearer identity, and include the old
    ///    tenant id + api key as `recovery_tenant_id` /
    ///    `recovery_api_key` ownership proof.
    /// 3. If that retry is rejected as a bad request (backend build that
    ///    does not know the recovery fields), retry plain, no user_id.
    ///
    /// Backend contract assumed (164): ownership is derived from the
    /// verified Bearer; provision with no `user_id` is idempotent per
    /// account and returns that account's tenant; the recovery fields,
    /// when honoured, let it carry the old tenant's subscription over.
    /// Without backend support for the recovery fields the new tenant
    /// starts on the free plan — the app cannot prove or move a paid
    /// subscription on its own, and must not pretend otherwise.
    @discardableResult
    func provisionTenantIfNeeded(userId: String?, businessName: String? = nil, ownerName: String? = nil, phone: String? = nil, language: String? = nil) async throws -> TenantInfo {
        guard Self.hasUsableLoginSession else {
            // No/expired session: keep any existing tenant link intact
            // and ask for a fresh login instead of provisioning a
            // device-owned tenant nobody can recover later.
            throw Self.sessionExpiredError()
        }
        if isLinked {
            do { return try await getTenantInfo() }
            catch let error as NSError where error.code == 401 {
                // ONLY HTTP 401 (tenant gone / not provably ours) may
                // unlink and re-provision. Offline / timeout / 5xx must
                // keep the existing tenant: deleting it would lose the
                // paid subscription, calls and settings on a transient
                // failure.
                recoveryProof = cfg
                unlink()
            }
            // Any other error propagates with the tenant link intact.
        }
        // Ignore a device UUID passed by older call sites: identity is
        // the account, not this handset.
        let deviceId = UIDevice.current.identifierForVendor?.uuidString
        let identity = (userId != nil && userId != deviceId) ? userId : Self.loginIdentity()
        do {
            return try await provision(userId: identity, businessName: businessName,
                                       ownerName: ownerName, phone: phone,
                                       language: language, includeRecoveryProof: false)
        } catch let error as NSError
            where error.code == 401
                && (error.userInfo["ReceptionistErrorCode"] as? String) == "tenant_recovery_requires_login" {
            // Stale tenant owned by the old device identity: link a
            // tenant to the login identity instead of looping on 401.
            do {
                return try await provision(userId: nil, businessName: businessName,
                                           ownerName: ownerName, phone: phone,
                                           language: language, includeRecoveryProof: true)
            } catch let retryError as NSError where retryError.code == 400 {
                return try await provision(userId: nil, businessName: businessName,
                                           ownerName: ownerName, phone: phone,
                                           language: language, includeRecoveryProof: false)
            }
        }
    }

    private func provision(userId: String?, businessName: String?, ownerName: String?,
                           phone: String?, language: String?,
                           includeRecoveryProof: Bool) async throws -> TenantInfo {
        struct Body: Encodable {
            let user_id: String?
            let business_name: String?
            let owner_name: String?
            let phone: String?
            let language: String?
            let recovery_tenant_id: String?
            let recovery_api_key: String?
        }
        let proof = includeRecoveryProof ? recoveryProof : nil
        let url = Self.productionBaseURL.appendingPathComponent("api/tenants/provision")
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 10
        req.setValue(Constants.APIKey, forHTTPHeaderField: "Api-Key")
        addLoginAuthorization(to: &req)
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONEncoder().encode(Body(
            user_id: userId,
            business_name: businessName,
            owner_name: ownerName,
            phone: phone,
            language: language ?? ServiceAppI18n.currentLanguageCode,
            recovery_tenant_id: proof?.tenantId,
            recovery_api_key: proof?.apiKey
        ))
        let (data, resp) = try await dataRetryingTimeoutOnce(for: req)
        guard let http = resp as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        guard (200...299).contains(http.statusCode) else {
            throw Self.httpError(data: data, http: http)
        }
        let info = try JSONDecoder().decode(TenantInfo.self, from: data)
        if let key = info.apiKey, !key.isEmpty {
            link(tenantId: info.id, apiKey: key, baseURL: Self.productionBaseURL)
            recoveryProof = nil
        }
        if let activePhone = info.phones.first(where: { $0.status == "active" })?.phone_number {
            UserDefaults.standard.set(activePhone, forKey: "serviceapp_receptionist_forwarding_number")
        }
        return info
    }

    /// One monthly Receptionist plan as returned by `GET /api/billing/plans?country=XX`.
    /// Decodes both the current backend shape (`id`, `price_brl`, `amount_minor`,
    /// `stripe_price_id`, `country`) and the all-regions catalogue shape
    /// (`tier`, `amount`, `priceId`, `region`, `languages`), so the app keeps
    /// working whichever backend build answers.
    struct Plan: Codable {
        var id: String
        var name: String
        var price_brl: Int
        var minutes: Int
        var country: String?
        var region: String?
        var currency: String?
        var amount_minor: Int?
        /// Major-unit amount when the backend sends `amount` instead of minor units.
        var amount: Double?
        var interval: String?
        var priceId: String?
        var languages: [String]?

        init(id: String, name: String, price_brl: Int, minutes: Int,
             country: String? = nil, region: String? = nil, currency: String? = nil,
             amount_minor: Int? = nil, amount: Double? = nil, interval: String? = nil,
             priceId: String? = nil, languages: [String]? = nil) {
            self.id = id
            self.name = name
            self.price_brl = price_brl
            self.minutes = minutes
            self.country = country
            self.region = region
            self.currency = currency
            self.amount_minor = amount_minor
            self.amount = amount
            self.interval = interval
            self.priceId = priceId
            self.languages = languages
        }

        private enum CodingKeys: String, CodingKey {
            case id, tier, name, price_brl, minutes, country, region, currency
            case amount_minor, amountMinor, amount, interval, languages
            case stripe_price_id, price_id, priceId
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            let rawId = try c.decodeIfPresent(String.self, forKey: .id)
                ?? c.decodeIfPresent(String.self, forKey: .tier) ?? ""
            id = rawId
            name = try c.decodeIfPresent(String.self, forKey: .name)
                ?? rawId.capitalized
            minutes = try c.decodeIfPresent(Int.self, forKey: .minutes) ?? 0
            country = try c.decodeIfPresent(String.self, forKey: .country)
            region = try c.decodeIfPresent(String.self, forKey: .region)
            currency = try c.decodeIfPresent(String.self, forKey: .currency)
            amount_minor = try c.decodeIfPresent(Int.self, forKey: .amount_minor)
                ?? c.decodeIfPresent(Int.self, forKey: .amountMinor)
            // `amount` may arrive as a number or as a locale string ("97,00").
            if let value = try? c.decodeIfPresent(Double.self, forKey: .amount) {
                amount = value
            } else if let text = try? c.decodeIfPresent(String.self, forKey: .amount) {
                amount = Double(text.replacingOccurrences(of: ",", with: "."))
            } else {
                amount = nil
            }
            price_brl = try c.decodeIfPresent(Int.self, forKey: .price_brl)
                ?? amount.map { Int($0.rounded()) }
                ?? amount_minor.map { $0 / 100 } ?? 0
            interval = try c.decodeIfPresent(String.self, forKey: .interval)
            priceId = try c.decodeIfPresent(String.self, forKey: .stripe_price_id)
                ?? c.decodeIfPresent(String.self, forKey: .price_id)
                ?? c.decodeIfPresent(String.self, forKey: .priceId)
            languages = try c.decodeIfPresent([String].self, forKey: .languages)
        }

        func encode(to encoder: Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(id, forKey: .id)
            try c.encode(name, forKey: .name)
            try c.encode(price_brl, forKey: .price_brl)
            try c.encode(minutes, forKey: .minutes)
            try c.encodeIfPresent(country, forKey: .country)
            try c.encodeIfPresent(region, forKey: .region)
            try c.encodeIfPresent(currency, forKey: .currency)
            try c.encodeIfPresent(amount_minor, forKey: .amount_minor)
            try c.encodeIfPresent(amount, forKey: .amount)
            try c.encodeIfPresent(interval, forKey: .interval)
            try c.encodeIfPresent(priceId, forKey: .priceId)
            try c.encodeIfPresent(languages, forKey: .languages)
        }

        var currencyCode: String { (currency ?? "brl").uppercased() }

        var currencySymbol: String {
            switch currencyCode {
            case "BRL": return "R$"
            case "EUR": return "€"
            case "USD", "CAD", "CLP", "COP", "MXN": return "$"
            case "PLN": return "zł"
            case "GBP": return "£"
            case "PEN": return "S/"
            case "UYU": return "$U"
            default: return currencyCode + " "
            }
        }

        /// Whole major units, for places that only need a rounded figure.
        var priceMajor: Int {
            if let amount { return Int(amount.rounded()) }
            return amount_minor.map { $0 / 100 } ?? price_brl
        }

        /// Locale-formatted price in the plan's own currency (e.g. "R$ 97,00",
        /// "€29.00", "CLP 24,900"). Minor units are scaled by the currency's
        /// fraction digits, so zero-decimal currencies are not divided by 100.
        var formattedPrice: String {
            let formatter = NumberFormatter()
            formatter.numberStyle = .currency
            formatter.currencyCode = currencyCode
            let value: Double
            if let amount {
                value = amount
            } else if let amount_minor {
                let digits = formatter.maximumFractionDigits
                value = Double(amount_minor) / pow(10.0, Double(digits))
            } else {
                value = Double(price_brl)
            }
            return formatter.string(from: NSNumber(value: value))
                ?? "\(currencySymbol)\(priceMajor)"
        }
    }

    static var deviceCountry: String {
        if #available(iOS 16.0, *) { return Locale.current.region?.identifier ?? "BR" }
        return Locale.current.regionCode ?? "BR"
    }

    struct Usage: Codable {
        var allowed: Bool
        var reason: String?
        var plan: String?
        var minutes_used: Int?
        var minutes_left: Int?
        var upgraded: Bool?
        var payment_failed: Bool?
        var subscription_status: String?
        var paid_until_utc: String?
        var cancel_at_period_end: Bool?

        /// True once a paid plan is (or was, within its paid period) active:
        /// Stripe active/trialing, a PIX month still running, or the backend
        /// gate allowing Auto. Deliberately not just `allowed`, which also
        /// turns false when minutes run out mid-subscription.
        var hasPaidPlan: Bool {
            guard let plan, !plan.isEmpty, plan.lowercased() != "free" else { return false }
            if allowed { return true }
            let status = (subscription_status ?? "").lowercased()
            if status == "active" || status == "trialing" { return true }
            if let paid_until_utc {
                let iso = ISO8601DateFormatter()
                iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
                let date = iso.date(from: paid_until_utc) ?? ISO8601DateFormatter().date(from: paid_until_utc)
                if let date, date > Date() { return true }
            }
            return false
        }
    }

    /// Plans for the device country. The backend picks the region, currency,
    /// amount, minutes, Stripe price and default languages; the app only
    /// displays what it returns. Accepts a bare array or a
    /// `{ region, languages, plans: [...] }` wrapper.
    func listPlans() async throws -> [Plan] {
        let base = Self.productionBaseURL
        var comps = URLComponents(url: base.appendingPathComponent("api/billing/plans"), resolvingAgainstBaseURL: false)
        comps?.queryItems = [URLQueryItem(name: "country", value: Self.deviceCountry)]
        var req = URLRequest(url: comps?.url ?? base.appendingPathComponent("api/billing/plans"))
        req.timeoutInterval = 10
        req.setValue(Constants.APIKey, forHTTPHeaderField: "Api-Key")
        addLoginAuthorization(to: &req)
        let (data, resp) = try await dataRetryingTimeoutOnce(for: req)
        guard let http = resp as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        guard (200...299).contains(http.statusCode) else {
            throw Self.httpError(data: data, http: http)
        }
        struct Wrapper: Decodable {
            var region: String?
            var languages: [String]?
            var plans: [Plan]
        }
        var plans: [Plan]
        if let list = try? JSONDecoder().decode([Plan].self, from: data) {
            plans = list
        } else {
            let wrapper = try JSONDecoder().decode(Wrapper.self, from: data)
            plans = wrapper.plans.map { plan in
                var plan = plan
                if plan.region == nil { plan.region = wrapper.region }
                if plan.languages == nil { plan.languages = wrapper.languages }
                return plan
            }
        }
        plans.sort { $0.minutes < $1.minutes }
        // Remember the backend region/languages so the Receptionist language
        // defaults can follow them until the user picks languages explicitly.
        if let region = plans.first?.region, !region.isEmpty {
            UserDefaults.standard.set(region, forKey: "serviceapp_receptionist_region")
        }
        if let languages = plans.first?.languages, !languages.isEmpty {
            UserDefaults.standard.set(languages, forKey: "serviceapp_receptionist_backend_languages")
        }
        // Cache for offline use, tagged with the country they were fetched
        // for, so another country never sees these prices.
        if let encoded = try? JSONEncoder().encode(plans) {
            UserDefaults.standard.set(encoded, forKey: "serviceapp_receptionist_cached_plans")
            UserDefaults.standard.set(Self.deviceCountry, forKey: "serviceapp_receptionist_cached_plans_country")
        }
        return plans
    }

    /// Last plans fetched for THIS device country, or nil. Never returns
    /// another country's (e.g. BR) prices as an offline fallback.
    static func cachedPlansForDeviceCountry() -> [Plan]? {
        let d = UserDefaults.standard
        guard d.string(forKey: "serviceapp_receptionist_cached_plans_country") == deviceCountry,
              let data = d.data(forKey: "serviceapp_receptionist_cached_plans"),
              let plans = try? JSONDecoder().decode([Plan].self, from: data),
              !plans.isEmpty else { return nil }
        return plans
    }

    func usage() async throws -> Usage {
        guard let tenantId = cfg?.tenantId else { throw URLError(.userAuthenticationRequired) }
        let (data, http) = try await request("GET", "api/tenants/\(tenantId)/billing/usage")
        guard http.statusCode == 200 else { throw Self.httpError(data: data, http: http) }
        return try JSONDecoder().decode(Usage.self, from: data)
    }

    /// Server billing error with the backend's own message, so a Stripe/config
    /// failure is diagnosable instead of a generic "could not connect".
    static func billingError(data: Data, http: HTTPURLResponse) -> NSError {
        httpError(data: data, http: http, domain: "ReceptionistBilling")
    }

    /// Returns the Stripe Checkout URL for the chosen plan, or nil when the
    /// backend updated an existing subscription in place (plan change /
    /// re-subscribe: `{url: null, updated: true}` — no checkout needed).
    func checkoutURL(plan: String) async throws -> URL? {
        guard let tenantId = cfg?.tenantId else { throw URLError(.userAuthenticationRequired) }
        struct Body: Encodable { let plan: String; let country: String }
        struct Resp: Codable { let url: String?; let updated: Bool? }
        let (data, http) = try await request("POST", "api/tenants/\(tenantId)/billing/checkout", body: Body(plan: plan, country: Self.deviceCountry))
        guard http.statusCode == 200 else { throw Self.billingError(data: data, http: http) }
        let r = try JSONDecoder().decode(Resp.self, from: data)
        if r.updated == true { return nil }
        guard let urlString = r.url, let url = URL(string: urlString) else { throw URLError(.badURL) }
        return url
    }

    struct NativeSubscription: Codable {
        var customerId: String
        var ephemeralKeySecret: String?
        var paymentIntentClientSecret: String?
        var subscriptionId: String
        var status: String?
    }

    struct PixSession: Codable {
        var paymentIntentId: String
        var status: String
        var pixCode: String
        var qrImageUrl: String?
        var expiresAt: Int?
    }

    struct VerifyPaymentResult: Codable {
        var status: String
        var plan: String?
    }

    private var activePaymentSheet: PaymentSheet?

    /// Native in-app subscription via Stripe PaymentSheet.
    func subscribeNative(plan: String, email: String?, from vc: UIViewController) async throws -> Bool {
        guard let tenantId = cfg?.tenantId else { throw URLError(.userAuthenticationRequired) }
        struct Body: Encodable { let plan: String; let email: String?; let country: String }
        let (data, http) = try await request("POST", "api/tenants/\(tenantId)/billing/subscribe-native", body: Body(plan: plan, email: email, country: Self.deviceCountry))
        guard http.statusCode == 200 else { throw Self.billingError(data: data, http: http) }
        let sub = try JSONDecoder().decode(NativeSubscription.self, from: data)
        // Re-subscribing to the same (or a changed) plan on an already active
        // subscription: backend reuses it and the latest invoice is already
        // paid, so skip PaymentSheet instead of presenting a paid intent.
        if sub.status == "active" || sub.status == "trialing" {
            _ = try? await verifyReceptionistPayment(paymentIntentId: nil, subscriptionId: sub.subscriptionId, plan: plan)
            return true
        }
        guard let secret = sub.paymentIntentClientSecret, !secret.isEmpty else { throw URLError(.badServerResponse) }

        var config = PaymentSheet.Configuration()
        config.merchantDisplayName = "ServiceApp"
        config.returnURL = Constants.stripeReturnURL
        if let ek = sub.ephemeralKeySecret, !ek.isEmpty {
            config.customer = .init(id: sub.customerId, ephemeralKeySecret: ek)
        }
        config.allowsDelayedPaymentMethods = true
        if let email, !email.isEmpty { config.defaultBillingDetails.email = email }

        let publishableKey = Constants.stripePublishableKey
        if !publishableKey.isEmpty {
            StripeAPI.defaultPublishableKey = publishableKey
            STPAPIClient.shared.publishableKey = publishableKey
        }

        let paid: Bool = await withCheckedContinuation { continuation in
            DispatchQueue.main.async { [weak self] in
                let sheet = PaymentSheet(paymentIntentClientSecret: secret, configuration: config)
                self?.activePaymentSheet = sheet
                sheet.present(from: vc) { [weak self] result in
                    self?.activePaymentSheet = nil
                    switch result {
                    case .completed: continuation.resume(returning: true)
                    default: continuation.resume(returning: false)
                    }
                }
            }
        }
        if paid {
            _ = try? await verifyReceptionistPayment(paymentIntentId: nil, subscriptionId: sub.subscriptionId, plan: plan)
        }
        return paid
    }

    /// Creates a Brazilian PIX QR Code + Copia e Cola payment for the chosen Receptionist plan.
    func createReceptionistPix(plan: String, payerName: String, payerEmail: String, taxId: String) async throws -> PixSession {
        guard let tenantId = cfg?.tenantId else { throw URLError(.userAuthenticationRequired) }
        struct Body: Encodable {
            let plan: String
            let payerName: String
            let payerEmail: String
            let taxId: String
        }
        struct ErrBody: Codable { var error: String?; var message: String? }
        let (data, http) = try await request(
            "POST",
            "api/tenants/\(tenantId)/billing/pix",
            body: Body(plan: plan, payerName: payerName, payerEmail: payerEmail, taxId: taxId)
        )
        if http.statusCode >= 400 {
            let errObj = try? JSONDecoder().decode(ErrBody.self, from: data)
            let msg = errObj?.message ?? errObj?.error ?? "PIX payment creation failed"
            throw NSError(domain: "ReceptionistPIX", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: msg])
        }
        return try JSONDecoder().decode(PixSession.self, from: data)
    }

    /// Creates a recurring Brazilian PIX mandate through the shared ServiceApp API.
    /// Stripe Checkout collects the bank authorization and CPF/CNPJ; activation remains webhook-driven.
    func createPixAutomaticoCheckout(plan: String, email: String?) async throws -> URL {
        guard let tenantId = cfg?.tenantId else { throw URLError(.userAuthenticationRequired) }
        struct Body: Encodable { let plan: String; let country: String; let email: String? }
        struct Resp: Decodable { let url: String? }
        let (data, http) = try await request(
            "POST",
            "api/tenants/\(tenantId)/billing/pix-automatico",
            body: Body(plan: plan, country: "BR", email: email)
        )
        guard http.statusCode == 200 else { throw Self.billingError(data: data, http: http) }
        let result = try JSONDecoder().decode(Resp.self, from: data)
        guard let rawURL = result.url, let url = URL(string: rawURL),
              url.scheme == "https", url.host == "checkout.stripe.com" else {
            throw URLError(.badURL)
        }
        return url
    }

    /// Checks whether a Card subscription or PIX PaymentIntent has been paid and activates the plan immediately.
    func verifyReceptionistPayment(paymentIntentId: String?, subscriptionId: String?, plan: String) async throws -> VerifyPaymentResult {
        guard let tenantId = cfg?.tenantId else { throw URLError(.userAuthenticationRequired) }
        struct Body: Encodable {
            let paymentIntentId: String?
            let subscriptionId: String?
            let plan: String
        }
        let (data, http) = try await request(
            "POST",
            "api/tenants/\(tenantId)/billing/verify",
            body: Body(paymentIntentId: paymentIntentId, subscriptionId: subscriptionId, plan: plan)
        )
        guard (200...299).contains(http.statusCode) else { throw Self.httpError(data: data, http: http) }
        return try JSONDecoder().decode(VerifyPaymentResult.self, from: data)
    }

    func cancelSubscription() async throws -> Bool {
        guard let tenantId = cfg?.tenantId else { throw URLError(.userAuthenticationRequired) }
        struct Resp: Codable { let cancelled: Bool }
        let (data, http) = try await request("POST", "api/tenants/\(tenantId)/billing/cancel", body: Optional<String>.none as Encodable?)
        guard http.statusCode == 200 else { throw Self.httpError(data: data, http: http) }
        return (try? JSONDecoder().decode(Resp.self, from: data).cancelled) ?? false
    }
    /// The Twilio number the user forwards unanswered calls to.
    var forwardingNumber: String? {
        // TODO: fetch from backend (GET /api/tenants/:id returns phones array)
        UserDefaults.standard.string(forKey: "serviceapp_receptionist_forwarding_number")
    }

    /// Pair the app with a receptionist tenant (tenant id + per-tenant api key).
    func link(tenantId: String, apiKey: String, baseURL: URL? = nil) {
        cfg = Config(tenantId: tenantId, apiKey: apiKey,
                     baseURL: baseURL ?? Self.productionBaseURL)
        cfg?.save()
    }

    func unlink() {
        cfg = nil
        let d = UserDefaults.standard
        d.removeObject(forKey: "serviceapp_receptionist_tenant_id")
        d.removeObject(forKey: "serviceapp_receptionist_api_key")
    }

    /// Logout: drop the tenant link AND every locally stored Receptionist
    /// value (settings, greeting, forwarding number, demo-purged flag,
    /// cached plans, synced event ids) so the next account on this device
    /// never inherits the previous account's calls, billing or settings.
    func clearLocalDataForLogout() {
        cfg = nil
        recoveryProof = nil
        let d = UserDefaults.standard
        for key in d.dictionaryRepresentation().keys
        where key.hasPrefix("serviceapp_receptionist_") {
            d.removeObject(forKey: key)
        }
    }

    private func request(_ method: String, _ path: String, queryItems: [URLQueryItem]? = nil, body: Encodable? = nil, timeout: TimeInterval = 12, allowStaleRecovery: Bool = true) async throws -> (Data, HTTPURLResponse) {
        guard let cfg else { throw NSError(domain: "ReceptionistAPI", code: 401, userInfo: [NSLocalizedDescriptionKey: "Receptionist tenant not linked"]) }
        var url = Self.productionBaseURL.appendingPathComponent(path)
        if let queryItems, !queryItems.isEmpty, var comps = URLComponents(url: url, resolvingAgainstBaseURL: false) {
            comps.queryItems = queryItems
            if let built = comps.url { url = built }
        }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.timeoutInterval = timeout
        req.setValue(Constants.APIKey, forHTTPHeaderField: "Api-Key")
        req.setValue(cfg.apiKey, forHTTPHeaderField: "x-api-key")
        addLoginAuthorization(to: &req)
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let body { req.httpBody = try JSONEncoder().encode(AnyEncodable(body)) }
        let (data, resp) = try await dataRetryingTimeoutOnce(for: req)
        guard let http = resp as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        if http.statusCode == 401 && allowStaleRecovery {
            // Stale tenant link (tenant gone server-side, or its api key no
            // longer accepted): unlink, re-provision for this user with the
            // login Bearer token, and retry the original call once. Retry
            // even when re-provisioning returns the SAME tenant id — the
            // fresh api key is what fixes the 401, and requiring a changed
            // id used to fall through and surface the original 401 as
            // "No connection".
            guard Self.hasUsableLoginSession else {
                // Expired/missing login: keep the tenant link and ask
                // for a fresh login; re-provisioning now could only
                // create another unrecoverable device-owned tenant.
                throw Self.sessionExpiredError()
            }
            let oldCfg = cfg
            recoveryProof = oldCfg
            unlink()
            do {
                // Identity comes from the login (see loginIdentity());
                // never the device UUID that caused the stale tenant.
                _ = try await provisionTenantIfNeeded(userId: nil)
            } catch {
                // Re-provisioning failed (e.g. its own HTTP error): restore
                // the previous link so a paid tenant is not lost, and
                // surface the real error instead of the original 401.
                self.cfg = oldCfg
                oldCfg.save()
                throw error
            }
            guard let newId = self.cfg?.tenantId else {
                throw Self.httpError(data: data, http: http)
            }
            let newPath = path.replacingOccurrences(of: oldCfg.tenantId, with: newId)
            return try await request(method, newPath, queryItems: queryItems, body: body, timeout: timeout, allowStaleRecovery: false)
        }
        return (data, http)
    }

    func getTenantInfo() async throws -> TenantInfo {
        guard let tenantId = cfg?.tenantId else { throw URLError(.userAuthenticationRequired) }
        let (data, http) = try await request("GET", "api/tenants/\(tenantId)")
        guard http.statusCode == 200 else { throw Self.httpError(data: data, http: http) }
        let info = try JSONDecoder().decode(TenantInfo.self, from: data)
        if let activePhone = info.phones.first(where: { $0.status == "active" })?.phone_number {
            UserDefaults.standard.set(activePhone, forKey: "serviceapp_receptionist_forwarding_number")
        }
        return info
    }

    func getConfig() async throws -> ReceptionistConfig {
        let info = try await getTenantInfo()
        return info.config ?? ReceptionistConfig(
            businessName: "", receptionistName: "Sofia",
            greetingStyle: "company", greetingText: nil, ownerName: nil, servicesText: nil,
            pricingText: nil, hoursText: nil, factsText: nil, transferNumber: nil, bookingEnabled: true,
            voiceName: "Aoede", voiceLanguage: "pt-BR", speakingStyle: "warm_natural",
            mode: "auto", ringDelaySeconds: 15, visitDurationMinutes: 60,
            acceptedLanguages: nil, smsConfirmation: true, whatsappSummaries: true, pushNotifications: true
        )
    }

    func saveConfig(_ config: ReceptionistConfig) async throws {
        guard let tenantId = cfg?.tenantId else { throw URLError(.userAuthenticationRequired) }
        let (data, http) = try await request("PUT", "api/tenants/\(tenantId)/config", body: config)
        guard (200...299).contains(http.statusCode) else { throw Self.httpError(data: data, http: http) }
    }

    /// Lists curated natural Gemini 4 Live voices available for the Receptionist.
    func listVoices() async throws -> [VoiceOption] {
        guard let tenantId = cfg?.tenantId else { throw URLError(.userAuthenticationRequired) }
        let (data, http) = try await request("GET", "api/tenants/\(tenantId)/voices")
        guard http.statusCode == 200 else { throw Self.httpError(data: data, http: http) }
        return try JSONDecoder().decode([VoiceOption].self, from: data)
    }

    /// Requests a short-lived Gemini 4 Live ephemeral token from Elastic Beanstalk for live mic voice tests.
    func requestLiveToken() async throws -> LiveTokenResponse {
        guard let tenantId = cfg?.tenantId else { throw URLError(.userAuthenticationRequired) }
        let (data, http) = try await request("POST", "api/tenants/\(tenantId)/live-token", timeout: 20)
        guard http.statusCode == 200 else { throw Self.httpError(data: data, http: http) }
        return try JSONDecoder().decode(LiveTokenResponse.self, from: data)
    }

    /// Synthesizes a short natural WAV audio preview using Gemini 4 Live instead of robotic AVSpeechSynthesizer.
    func fetchVoicePreview(voiceName: String, language: String, text: String) async throws -> Data {
        guard let tenantId = cfg?.tenantId else { throw URLError(.userAuthenticationRequired) }
        struct Body: Encodable {
            let voice_name: String
            let language: String
            let text: String
        }
        let (data, http) = try await request(
            "POST",
            "api/tenants/\(tenantId)/voice-preview",
            body: Body(voice_name: voiceName, language: language, text: text),
            timeout: 20
        )
        guard http.statusCode == 200 else { throw Self.httpError(data: data, http: http) }
        guard !data.isEmpty else { throw URLError(.badServerResponse) }
        return data
    }

    func registerPushToken(_ token: String, platform: String = "ios") async throws {
        guard let tenantId = cfg?.tenantId else { throw URLError(.userAuthenticationRequired) }
        struct Body: Encodable { let token: String; let platform: String }
        let (data, http) = try await request("POST", "api/tenants/\(tenantId)/push-token", body: Body(token: token, platform: platform))
        guard (200...299).contains(http.statusCode) else { throw Self.httpError(data: data, http: http) }
    }

    func updateCallStatus(callId: String, status: CallStatus) async throws {
        guard let tenantId = cfg?.tenantId else { throw URLError(.userAuthenticationRequired) }
        struct Body: Encodable { let status: String }
        let (data, http) = try await request("PATCH", "api/tenants/\(tenantId)/calls/\(callId)", body: Body(status: status.rawValue))
        guard (200...299).contains(http.statusCode) else { throw Self.httpError(data: data, http: http) }
    }

    func googleCalendarAuthURL() async throws -> URL {
        guard let tenantId = cfg?.tenantId else { throw URLError(.userAuthenticationRequired) }
        struct Resp: Codable { let url: String }
        let (data, http) = try await request("GET", "api/tenants/\(tenantId)/calendar/google/url")
        guard http.statusCode == 200 else { throw Self.httpError(data: data, http: http) }
        let decoded = try JSONDecoder().decode(Resp.self, from: data)
        guard let authURL = URL(string: decoded.url) else { throw URLError(.badURL) }
        return authURL
    }

    func forwardingInfo() async throws -> ForwardingPayload {
        guard let tenantId = cfg?.tenantId else { throw URLError(.userAuthenticationRequired) }
        let (data, http) = try await request("GET", "api/tenants/\(tenantId)/forwarding")
        guard http.statusCode == 200 else { throw Self.httpError(data: data, http: http) }
        let payload = try JSONDecoder().decode(ForwardingPayload.self, from: data)
        UserDefaults.standard.set(payload.forwarding_number, forKey: "serviceapp_receptionist_forwarding_number")
        return payload
    }

    func verifyForwarding(since: Date) async throws -> Bool {
        guard let tenantId = cfg?.tenantId else { throw URLError(.userAuthenticationRequired) }
        struct Resp: Codable { let verified: Bool }
        let iso = ISO8601DateFormatter().string(from: since)
        let (data, http) = try await request(
            "GET",
            "api/tenants/\(tenantId)/forwarding/verify",
            queryItems: [URLQueryItem(name: "since", value: iso)]
        )
        guard http.statusCode == 200 else { return false }
        return (try? JSONDecoder().decode(Resp.self, from: data).verified) ?? false
    }

    func listBookings() async throws -> [Booking] {
        guard let tenantId = cfg?.tenantId else { throw URLError(.userAuthenticationRequired) }
        let (data, http) = try await request("GET", "api/tenants/\(tenantId)/bookings")
        guard http.statusCode == 200 else { throw Self.httpError(data: data, http: http) }
        return try JSONDecoder().decode([Booking].self, from: data)
    }

    func listCalls() async throws -> [Call] {
        guard let tenantId = cfg?.tenantId else { throw URLError(.userAuthenticationRequired) }
        let (data, http) = try await request("GET", "api/tenants/\(tenantId)/calls")
        guard http.statusCode == 200 else { throw Self.httpError(data: data, http: http) }
        return try JSONDecoder().decode([Call].self, from: data)
    }
}

/// Type-erasure helper so `request` can accept any Encodable body.
private struct AnyEncodable: Encodable {
    private let encodeFn: (Encoder) throws -> Void
    init(_ wrapped: Encodable) { encodeFn = wrapped.encode }
    func encode(to encoder: Encoder) throws { try encodeFn(encoder) }
}
