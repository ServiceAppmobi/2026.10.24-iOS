//
//  PaymentHelper.swift
//  ServiceApp (iOS 15+, Swift 5 — AWS FIX7/FIX9 Order Acceptance Payment Engine)
//
//  Replaces obsolete 2017 Przelewy24 static library with the live Android 1.4.50
//  Order Acceptance checkout flow:
//    1. POST /api/Provider/AcceptanceCheckout  { "id": orderId }
//    2. If paymentRequired == false or already accepted -> success immediately
//    3. If currency == "BRL" -> choice between PIX (CPF/CNPJ + QR + 5s auto-verify)
//       and Card (Stripe PaymentSheet)
//    4. Otherwise -> Stripe PaymentSheet
//    5. POST /api/Provider/VerifyAcceptance { "id": orderId, "acceptanceId": ... }
//

import UIKit
import Alamofire
import SwiftyJSON
import KeychainSwift
import StripePaymentSheet

final class PaymentHelper: NSObject {

    private var activePaymentSheet: PaymentSheet?

    func startAcceptancePayment(
        orderId: String,
        user: User?,
        from viewController: UIViewController,
        onAccepted: @escaping () -> Void,
        onError: @escaping (String) -> Void,
        onCancel: @escaping () -> Void
    ) {
        guard let token = Helper.getToken(),
              let url = IZURL.acceptanceCheckoutEndpoint else {
            onError(Constants.defaultErrorMessage)
            return
        }

        LoadingView.cover()
        let headers = ["Authorization": token, "Content-Type": ContentType.json]
        let params: [String: Any] = ["id": orderId]

        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: params, encoding: JSONEncoding.default, headers: headers)
            .responseJSON { [weak self, weak viewController] response in
                LoadingView.hide()
                guard let self = self, let vc = viewController else { return }

                let statusCode = response.response?.statusCode ?? 0

                // Handle HTTP errors before checking Alamofire's result. Alamofire
                // represents non-2xx responses as failures, so checking result first
                // hides the WebService's actual error message behind a generic error.
                if statusCode == 401 {
                    Helper.removeTokenInfo()
                    vc.presentingViewController?.dismiss(animated: true, completion: nil)
                    return
                }

                if statusCode >= 400 {
                    let errorJSON = response.data.flatMap { try? JSON(data: $0) } ?? JSON()
                    let msg = errorJSON["message"].string
                        ?? errorJSON["Message"].string
                        ?? response.result.error?.localizedDescription
                        ?? Constants.defaultErrorMessage
                    onError(msg)
                    return
                }

                guard let raw = response.data, let json = try? JSON(data: raw) else {
                    onError(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage)
                    return
                }

                // Check if order is already accepted or requires no payment
                let paymentRequired = json["paymentRequired"].bool ?? true
                let status = (json["status"].string ?? "").lowercased()
                if !paymentRequired || status == "accepted" || status == "paid" || status == "succeeded" {
                    onAccepted()
                    return
                }

                let acceptanceId = json["acceptanceId"].string ?? json["id"].string ?? ""
                let clientSecret = json["clientSecret"].string ?? json["paymentIntentClientSecret"].string ?? ""
                let serverKey = (json["publishableKey"].string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let publishableKey = !serverKey.isEmpty ? serverKey : Constants.stripePublishableKey
                let currency = (json["currency"].string ?? "EUR").uppercased()
                let amountCents = json["totalAmountMinor"].int ?? json["amountCents"].int ?? json["amount"].int ?? 0
                let customerId = json["customer"]["id"].string
                    ?? json["customer"].string
                    ?? json["customerId"].string
                    ?? json["stripeCustomerId"].string
                    ?? ""
                let ephemeralKeySecret = json["customer"]["ephemeralKeySecret"].string
                    ?? json["ephemeralKeySecret"].string
                    ?? json["ephemeralKey"].string
                    ?? json["customerEphemeralKeySecret"].string
                    ?? ""
                let customerSessionClientSecret = json["customer"]["customerSessionClientSecret"].string
                    ?? json["customerSessionClientSecret"].string
                    ?? ""

                if !publishableKey.isEmpty {
                    StripeAPI.defaultPublishableKey = publishableKey
                    STPAPIClient.shared.publishableKey = publishableKey
                }

                let startCardFlow: () -> Void = {
                    guard !clientSecret.isEmpty else {
                        onError(Constants.defaultErrorMessage)
                        return
                    }
                    self.presentStripeSheet(
                        clientSecret: clientSecret,
                        customerId: customerId,
                        ephemeralKeySecret: ephemeralKeySecret,
                        customerSessionClientSecret: customerSessionClientSecret,
                        user: user,
                        orderId: orderId,
                        acceptanceId: acceptanceId,
                        from: vc,
                        onAccepted: onAccepted,
                        onError: onError,
                        onCancel: onCancel
                    )
                }

                if currency == "BRL", !acceptanceId.isEmpty {
                    // Android 1.4.50 parity: Brazilian accounts get PIX vs Card choice dialog
                    let amountText = amountCents > 0 ? String(format: "R$ %.2f", Double(amountCents) / 100.0) : nil
                    PixPaymentChoiceViewController.present(
                        from: vc,
                        amountDisplay: amountText,
                        onPixSelected: {
                            let pixVC = PixPaymentViewController(
                                mode: .acceptance(orderId: orderId, acceptanceId: acceptanceId),
                                defaultName: user?.companyName ?? "",
                                defaultEmail: user?.email ?? "",
                                amountDisplay: amountText,
                                onPaid: onAccepted,
                                onFallbackToCard: startCardFlow,
                                onCancel: {
                                    self.cancelAcceptance(orderId: orderId, acceptanceId: acceptanceId)
                                    onCancel()
                                }
                            )
                            vc.present(pixVC, animated: true)
                        },
                        onCardSelected: startCardFlow,
                        onCancel: {
                            self.cancelAcceptance(orderId: orderId, acceptanceId: acceptanceId)
                            onCancel()
                        }
                    )
                } else {
                    startCardFlow()
                }
            }
    }

    private func presentStripeSheet(
        clientSecret: String,
        customerId: String,
        ephemeralKeySecret: String,
        customerSessionClientSecret: String,
        user: User?,
        orderId: String,
        acceptanceId: String,
        from viewController: UIViewController,
        onAccepted: @escaping () -> Void,
        onError: @escaping (String) -> Void,
        onCancel: @escaping () -> Void
    ) {
        if (STPAPIClient.shared.publishableKey ?? "").isEmpty {
            let key = Constants.stripePublishableKey
            StripeAPI.defaultPublishableKey = key
            STPAPIClient.shared.publishableKey = key
        }

        var config = PaymentSheet.Configuration()
        config.merchantDisplayName = "ServiceApp"
        config.returnURL = Constants.stripeReturnURL
        config.allowsDelayedPaymentMethods = true
        config.savePaymentMethodOptInBehavior = .requiresOptOut
        config.billingDetailsCollectionConfiguration.attachDefaultsToPaymentMethod = true

        if let user = user {
            let fullName = [user.name, user.lastname].map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }.joined(separator: " ")
            if !fullName.isEmpty {
                config.defaultBillingDetails.name = fullName
            }
            if !user.email.isEmpty {
                config.defaultBillingDetails.email = user.email
            }
            if !user.phone.isEmpty {
                config.defaultBillingDetails.phone = user.phone
            }
            let line1 = [user.street, user.number].map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }.joined(separator: " ")
            if !line1.isEmpty {
                config.defaultBillingDetails.address.line1 = line1
            }
            if !user.city.isEmpty {
                config.defaultBillingDetails.address.city = user.city
            }
            if !user.postalCode.isEmpty {
                config.defaultBillingDetails.address.postalCode = user.postalCode
            }
        }

        if !customerId.isEmpty, !ephemeralKeySecret.isEmpty {
            config.customer = .init(id: customerId, ephemeralKeySecret: ephemeralKeySecret)
        }

        let sheet = PaymentSheet(paymentIntentClientSecret: clientSecret, configuration: config)
        self.activePaymentSheet = sheet

        sheet.present(from: viewController) { [weak self] result in
            self?.activePaymentSheet = nil
            switch result {
            case .completed:
                self?.verifyAcceptance(orderId: orderId, acceptanceId: acceptanceId, onAccepted: onAccepted, onError: onError)
            case .canceled:
                self?.cancelAcceptance(orderId: orderId, acceptanceId: acceptanceId)
                onCancel()
            case .failed(let error):
                onError(error.localizedDescription)
            }
        }
    }

    func verifyAcceptance(
        orderId: String,
        acceptanceId: String,
        onAccepted: @escaping () -> Void,
        onError: @escaping (String) -> Void
    ) {
        guard let token = Helper.getToken(),
              let url = IZURL.acceptanceVerifyEndpoint else {
            onError(Constants.defaultErrorMessage)
            return
        }

        LoadingView.cover()
        let headers = ["Authorization": token, "Content-Type": ContentType.json]
        var params: [String: Any] = ["id": orderId]
        if !acceptanceId.isEmpty {
            params["acceptanceId"] = acceptanceId
        }

        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: params, encoding: JSONEncoding.default, headers: headers)
            .responseData { response in
                LoadingView.hide()
                let code = response.response?.statusCode ?? 0
                if (200...299).contains(code) {
                    onAccepted()
                } else {
                    let msg: String
                    if let data = response.data, let json = try? JSON(data: data) {
                        msg = json["message"].string ?? json["Message"].string ?? Constants.defaultErrorMessage
                    } else {
                        msg = response.result.error?.localizedDescription ?? Constants.defaultErrorMessage
                    }
                    onError(msg)
                }
            }
    }

    private func cancelAcceptance(orderId: String, acceptanceId: String) {
        guard let token = Helper.getToken(),
              let url = IZURL.acceptanceCancelEndpoint else { return }
        let headers = ["Authorization": token, "Content-Type": ContentType.json]
        var params: [String: Any] = ["id": orderId]
        if !acceptanceId.isEmpty {
            params["acceptanceId"] = acceptanceId
        }
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: params, encoding: JSONEncoding.default, headers: headers)
            .responseData { _ in }
    }
}
