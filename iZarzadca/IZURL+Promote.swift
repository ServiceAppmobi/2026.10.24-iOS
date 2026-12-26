//
//  IZURL+Promote.swift
//  ServiceApp (iOS 15+, Swift 5 — Android 1.4.50 / AWS FIX9 parity)
//

import Foundation

extension IZURL {
    // MARK: - Promotion Campaign Flow (AWS FIX9 live contract)
    static let promotionPolicyEndpoint = URL(string: baseWebServiceUrl + "/api/Payment/promotion-policy")
    // This is the live .NET 10 endpoint that returns the authenticated provider's
    // deliverable audience count. Service/GetPromotionRecipients is a stub.
    static let promotionAudienceEndpoint = URL(string: baseWebServiceUrl + "/api/Payment/promotion-audience")
    static let promotionQuoteEndpoint = URL(string: baseWebServiceUrl + "/api/Payment/promotion-quote")
    static let promotionCheckoutEndpoint = URL(string: baseWebServiceUrl + "/api/Payment/create-promotion-payment-intent")
    static let promotionVerifyPaymentEndpoint = URL(string: baseWebServiceUrl + "/api/Payment/verify-promotion-payment")

    static func promotionCampaignEndpoint(campaignId: String) -> URL? {
        URL(string: baseWebServiceUrl + "/api/Payment/promotion-campaign/\(campaignId)")
    }

    static func promotionCampaignVerifyEndpoint(campaignId: String) -> URL? {
        URL(string: baseWebServiceUrl + "/api/Payment/promotion-campaign/\(campaignId)/verify")
    }

    static func promotionCampaignCancelEndpoint(campaignId: String) -> URL? {
        URL(string: baseWebServiceUrl + "/api/Payment/promotion-campaign/\(campaignId)/cancel")
    }

    // MARK: - Order Acceptance Stripe + PIX BR (AWS FIX5 / FIX7 / FIX8)
    static let acceptanceCheckoutEndpoint = URL(string: baseWebServiceUrl + "/api/Provider/AcceptanceCheckout")
    static let acceptanceVerifyEndpoint = URL(string: baseWebServiceUrl + "/api/Provider/VerifyAcceptance")
    static let acceptanceCancelEndpoint = URL(string: baseWebServiceUrl + "/api/Provider/CancelAcceptance")
    static let acceptancePixEndpoint = URL(string: baseWebServiceUrl + "/api/PixPayment/AcceptancePix")

    // MARK: - Presupuesto document payment (Stripe PaymentSheet)
    static let presupuestoPricesEndpoint = URL(string: baseWebServiceUrl + "/api/Presupuesto/Prices")
    static let presupuestoCreatePaymentIntentEndpoint = URL(string: baseWebServiceUrl + "/api/Presupuesto/CreatePaymentIntent")
    static let presupuestoConfirmPaymentEndpoint = URL(string: baseWebServiceUrl + "/api/Presupuesto/ConfirmPayment")
    static let presupuestoCancelPaymentEndpoint = URL(string: baseWebServiceUrl + "/api/Presupuesto/CancelPayment")
    static let presupuestoArchiveEndpoint = URL(string: baseWebServiceUrl + "/api/Presupuesto/Archive")
    static let presupuestoAllQuotesEndpoint = URL(string: baseWebServiceUrl + "/api/Presupuesto/AllQuotes")

    // MARK: - Geofence / Arrival Tracking & Demand Map (AWS FIX3 / FIX4 / FIX8)
    static let arrivalOrdersEndpoint = URL(string: baseWebServiceUrl + "/api/Provider/Arrival/Orders")
    static let openRequestsMapEndpoint = URL(string: baseWebServiceUrl + "/api/Service/GetOpenRequestsMap")
    static let updateServiceAreaEndpoint = URL(string: baseWebServiceUrl + "/api/Account/service-area")

    static func arrivalLocationEndpoint(orderId: String) -> URL? {
        URL(string: baseWebServiceUrl + "/api/Provider/Arrival/\(orderId)/Location")
    }

    // MARK: - Profile Avatar Image (AWS Contact Image)
    static let uploadUserImageEndpoint = URL(string: baseWebServiceUrl + "/api/Account/contacts/image/upload")
    static let deleteUserImageEndpoint = URL(string: baseWebServiceUrl + "/api/Account/contacts/image/delete")
    static let deleteAccountEndpoint = URL(string: baseWebServiceUrl + "/api/Account/deleteContact")

    // MARK: - Legacy aliases kept for compilation compatibility
    static let secureBaseWebServiceUrl = baseWebServiceUrl
    static let getPotentialCustomersEndpoint = promotionAudienceEndpoint
    static let createPromotionPaymentIntentEndpoint = promotionCheckoutEndpoint
    static let getDynamicPinsEndpoint = openRequestsMapEndpoint
}

// MARK: - Constants for Android 1.4.50 / FIX9 Parity
extension Constants {
    static let PromotePricePerCustomer: Double = 0.50
    static let PromoteMinCustomers = 10
    static let PromoteMaxCustomers = 1000
    static let PromoteDefaultRadius: Double = 10.0

    static let MapDefaultZoom: Float = 12.0
    static let MapClusterRadius: Double = 50.0
    static let MapPinColor = BrandColor

    static var googleMapsAPIKey: String {
        (Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Android 1.4.50 live Stripe publishable key fallback when build setting $(STRIPE_PUBLISHABLE_KEY) is unset
    static let defaultLiveStripePublishableKey = "pk_live_51RaEuhJfsGTuLiItehzBCpSwFQdwaoWEFfOnGPk3CpTU6kHYWvqjLy9e2K3rkqTYAroKWsQJ7dIwn2OfeAcZWdN800B3Lk9vDF"

    /// Return URL scheme registered in Info.plist CFBundleURLTypes for Stripe 3DS / BLIK / P24 / PIX redirects
    static let stripeReturnURL = "com.izarzadca.bepro://stripe-redirect"

    static var stripePublishableKey: String {
        let configured = (Bundle.main.object(forInfoDictionaryKey: "StripePublishableKey") as? String ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !configured.isEmpty, !configured.hasPrefix("$("), !configured.contains("YOUR_") {
            return configured
        }
        return defaultLiveStripePublishableKey
    }

    static var newRelicApplicationToken: String {
        let configured = (Bundle.main.object(forInfoDictionaryKey: "NewRelicApplicationToken") as? String ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if configured.isEmpty || configured.hasPrefix("$(") || configured.contains("YOUR_") {
            return ""
        }
        return configured
    }
}

// MARK: - Segue Identifiers for Promote & Map Flows
extension SegueIdentifier {
    static let PromoteMyService = "PromoteMyService"
    static let PromoteChooseService = "PromoteChooseService"
    static let PromotePotentialCustomers = "PromotePotentialCustomers"
    static let PromoteSendAmount = "PromoteSendAmount"
    static let PromotePayment = "PromotePayment"
    static let PromoteDistanceSettings = "PromoteDistanceSettings"
    static let PromoteHistory = "PromoteHistory"

    static let DynamicMap = "DynamicMap"
    static let MapWithClusters = "MapWithClusters"
}
