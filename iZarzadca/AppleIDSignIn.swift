//
//  AppleIDSignIn.swift
//  ServiceApp
//
//  Sign in / sign up with Apple shared by the login and registration screens.
//

import UIKit
import AuthenticationServices
import Alamofire
import SwiftyJSON
import KeychainSwift

struct AppleIDProfile {
    let identityToken: String
    let email: String
    let firstName: String
    let lastName: String

    /// Mirrors Android SocialData.login (e-mail local part), capped to the backend login limit.
    var suggestedLogin: String {
        let localPart = email.split(separator: "@").first.map(String.init) ?? ""
        return String(localPart.prefix(Constants.MaxLoginLength))
    }

    /// The backend finds the account by the `email` claim of the identity token,
    /// so this is the only e-mail an Apple registration may use.
    static func emailClaim(inIdentityToken token: String) -> String? {
        let segments = token.split(separator: ".")
        guard segments.count >= 2 else { return nil }
        var payload = segments[1]
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        payload += String(repeating: "=", count: (4 - payload.count % 4) % 4)
        guard let data = Data(base64Encoded: payload),
              let claims = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let email = claims["email"] as? String else { return nil }
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

enum AppleIDSignInOutcome {
    case loggedIn
    case registrationRequired(AppleIDProfile)
    case failed(String)
}

/// Remembers that Sign in with Apple was used on this device and for which account.
/// Kept in the keychain (not cleared on logout) so it survives signing out and reinstalling the app.
enum AppleIDAccount {
    private static let emailKey = "apple_id_account_email"

    /// True once a ServiceApp account was created or opened with Apple ID on this device.
    static var isLinked: Bool {
        return !(linkedEmail ?? "").isEmpty
    }

    static func isLinked(toEmail email: String) -> Bool {
        guard let linked = linkedEmail, !linked.isEmpty else { return false }
        return linked.caseInsensitiveCompare(email.trimmingCharacters(in: .whitespacesAndNewlines)) == .orderedSame
    }

    static func markLinked(email: String) {
        KeychainSwift().set(email, forKey: emailKey)
        UserDefaults.standard.set(email, forKey: "sa_fallback_\(emailKey)")
    }

    private static var linkedEmail: String? {
        if let email = KeychainSwift().get(emailKey), !email.isEmpty { return email }
        return UserDefaults.standard.string(forKey: "sa_fallback_\(emailKey)")
    }
}

/// `POST api/Account/AppleLogin` binds `[FromBody] string userToken`, so the body must be a bare JSON string.
struct JSONStringBodyEncoding: ParameterEncoding {
    let value: String

    func encode(_ urlRequest: URLRequestConvertible, with parameters: Parameters?) throws -> URLRequest {
        var request = try urlRequest.asURLRequest()
        request.httpBody = try JSONEncoder().encode(value)
        request.setValue(ContentType.json, forHTTPHeaderField: "Content-Type")
        return request
    }
}

final class AppleIDSignInCoordinator: NSObject {

    private weak var presenter: UIViewController?
    private var completion: ((AppleIDSignInOutcome) -> Void)?

    init(presenter: UIViewController) {
        self.presenter = presenter
    }

    /// Cancelling the Apple sheet ends silently, without calling `completion`.
    func start(completion: @escaping (AppleIDSignInOutcome) -> Void) {
        self.completion = completion
        presenter?.view.endEditing(true)

        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = [.fullName, .email]

        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self
        controller.performRequests()
    }

    private func finish(_ outcome: AppleIDSignInOutcome) {
        let handler = completion
        completion = nil
        handler?(outcome)
    }

    private func profile(from credential: ASAuthorizationAppleIDCredential) -> AppleIDProfile? {
        guard let token = credential.identityToken.flatMap({ String(data: $0, encoding: .utf8) }),
              !token.isEmpty else { return nil }

        // Apple hands over the name only on the very first authorization, so keep it for later attempts.
        let keychain = KeychainSwift()
        let userId = credential.user
        func remembered(_ fresh: String?, key: String) -> String {
            let value = (fresh ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if !value.isEmpty {
                keychain.set(value, forKey: key)
                return value
            }
            return keychain.get(key) ?? ""
        }
        var firstName = remembered(credential.fullName?.givenName, key: "apple_given_name_\(userId)")
        var lastName = remembered(credential.fullName?.familyName, key: "apple_family_name_\(userId)")
        if firstName.isEmpty && lastName.isEmpty,
           let legacyFullName = keychain.get("apple_name_\(userId)") {
            // Earlier builds stored the formatted full name under a single key.
            let parts = legacyFullName.split(separator: " ", maxSplits: 1).map(String.init)
            firstName = parts.first ?? ""
            lastName = parts.count > 1 ? parts[1] : ""
        }

        return AppleIDProfile(
            identityToken: token,
            email: AppleIDProfile.emailClaim(inIdentityToken: token) ?? "",
            firstName: firstName,
            lastName: lastName
        )
    }

    private func exchangeForSession(_ profile: AppleIDProfile) {
        guard let url = IZURL.appleLoginEndpoint else {
            finish(.failed(Constants.defaultErrorMessage))
            return
        }

        LoadingView.cover()
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, encoding: JSONStringBodyEncoding(value: profile.identityToken))
            .responseData { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }
                guard let statusCode = response.response?.statusCode else {
                    self.finish(.failed(response.error?.localizedDescription ?? TableViewMessage.NoInternetConnection))
                    return
                }
                let json = response.data.flatMap { try? JSON(data: $0) } ?? JSON.null
                self.finish(self.outcome(for: profile, statusCode: statusCode, json: json))
            }
    }

    private func outcome(for profile: AppleIDProfile, statusCode: Int, json: JSON) -> AppleIDSignInOutcome {
        if (200...299).contains(statusCode) {
            let accessToken = json["access_token"].string ?? json["accessToken"].string ?? json["token"].string ?? ""
            guard !accessToken.isEmpty else { return .failed(Constants.defaultErrorMessage) }
            Helper.saveToken(accessToken)
            let accountTypeId = json[Keychain.accountTypeId.rawValue].stringValue
            if !accountTypeId.isEmpty {
                Helper.saveAccountTypeId(accountTypeId)
            }
            AppDelegate.getAppDelegate().syncPushTokenWithBackendIfLoggedIn()
            if !profile.email.isEmpty {
                AppleIDAccount.markLinked(email: profile.email)
            }
            return .loggedIn
        }

        let code = json["code"].exists() ? json["code"].stringValue : json["Code"].stringValue
        let message = json["message"].string ?? json["Message"].string

        // 608: the identity token carries no e-mail claim, so the backend cannot identify the account.
        if code == "608" {
            return .failed(ServiceAppI18n.tr("apple_signin_no_email"))
        }
        // AppleLogin has no dedicated "unknown account" answer: an e-mail without an account fails
        // server-side and comes back as code 500, which Android also treats as a new user.
        // GoogleLogin/FacebookLogin report the same case as `social_registration_required`.
        if code == "500" || code == "social_registration_required" || statusCode == 500 {
            guard !profile.email.isEmpty else {
                return .failed(ServiceAppI18n.tr("apple_signin_no_email"))
            }
            return .registrationRequired(profile)
        }
        return .failed(message ?? ServiceAppI18n.tr("apple_signin_failed"))
    }
}

extension AppleIDSignInCoordinator: ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        return presenter?.view.window ?? ServiceTheme.keyWindow ?? UIWindow()
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let profile = profile(from: credential) else {
            finish(.failed(ServiceAppI18n.tr("apple_signin_failed")))
            return
        }
        exchangeForSession(profile)
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        let nsError = error as NSError
        if nsError.domain == ASAuthorizationError.errorDomain && nsError.code == ASAuthorizationError.canceled.rawValue {
            completion = nil
            return
        }
        #if DEBUG
        NSLog("[ServiceApp AppleID] authorization failed: %@", nsError)
        #endif
        finish(.failed(ServiceAppI18n.tr("apple_signin_failed")))
    }
}
