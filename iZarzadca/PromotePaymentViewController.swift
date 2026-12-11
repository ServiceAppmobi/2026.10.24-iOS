//
//  PromotePaymentViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — AWS FIX9 Promotion Checkout + PIX BR + Stripe PaymentSheet)
//
//  Matches Android 1.4.50 / FIX9 Promotion Payment Flow:
//    1. POST /api/Payment/promotion-checkout
//    2. If feeWaived / already paid -> verify & finish
//    3. If currency == "BRL" -> PixPaymentChoiceViewController (PIX BR via
//       POST /api/PixPayment/PromotionPix + /verify OR Card via Stripe PaymentSheet)
//    4. Otherwise -> Stripe PaymentSheet -> POST /api/Payment/promotion-campaign/{id}/verify
//

import UIKit
import StripePaymentSheet
import Alamofire
import SwiftyJSON
import KeychainSwift

class PromotePaymentViewController: UIViewController {

    var token: String?
    var serviceId: String?
    var customerAmount: Int = 0
    var totalPrice: Double = 0.0
    var currencyCode: String = "EUR"

    private var campaignId: String?
    private var paymentIntentClientSecret: String?
    private var paymentSheet: PaymentSheet?
    private var isPaymentCompleted: Bool = false
    private var payerName: String = ""
    private var payerEmail: String = ""

    @IBOutlet weak var summaryLabel: UILabel!
    @IBOutlet weak var amountLabel: UILabel!
    @IBOutlet weak var priceLabel: UILabel!
    @IBOutlet weak var payButton: UIButton! {
        didSet {
            payButton.layer.cornerRadius = 10
            payButton.backgroundColor = ServiceTheme.royalBlue
            payButton.setTitleColor(.white, for: .normal)
        }
    }
    @IBOutlet weak var cardTextField: UIView?

    override func viewDidLoad() {
        super.viewDidLoad()
        loadUserDefaults()
        setupUI()
        createPromotionCheckout()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if (isBeingDismissed || isMovingFromParent) && !isPaymentCompleted {
            cancelCampaignIfNeeded()
        }
    }

    private func loadUserDefaults() {
        if token == nil {
            token = Helper.getToken()
        }
        if let userData = Helper.getUserData(),
           let decoded = try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(userData) as? User {
            payerName = decoded.companyName ?? ""
            payerEmail = decoded.email ?? ""
        }
    }

    func setupUI() {
        cardTextField?.isHidden = true // Native Stripe PaymentSheet + PIX BR modal replaces legacy inline card view
        amountLabel?.text = "\(customerAmount) \(NSLocalizedString("customers", comment: ""))"
        priceLabel?.text = formattedAmount(totalPrice, currency: currencyCode)
        summaryLabel?.text = ServiceAppI18n.tr("promote_summary")
        navigationItem.title = ServiceAppI18n.tr("promote_title")
    }

    private func formattedAmount(_ amount: Double, currency: String) -> String {
        switch currency.uppercased() {
        case "BRL": return String(format: "R$ %.2f", amount)
        case "PLN": return String(format: "%.2f zł", amount)
        case "USD": return String(format: "$%.2f", amount)
        default: return String(format: "€%.2f", amount)
        }
    }

    private func createPromotionCheckout() {
        guard let url = IZURL.promotionCheckoutEndpoint,
              let token = token else { return }

        LoadingView.cover()
        let headers = ["Authorization": token, "Content-Type": ContentType.json]
        let params: [String: Any] = [
            "serviceId": serviceId ?? "",
            "targetCount": customerAmount,
            "recipientCount": customerAmount
        ]

        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: params, encoding: JSONEncoding.default, headers: headers)
            .responseJSON { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }

                guard response.result.isSuccess, let raw = response.result.value else {
                    self.present(Helper.standardAlert(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage), animated: true)
                    return
                }

                let code = response.response?.statusCode ?? 0
                let json = JSON(raw)
                if code >= 400 {
                    let msg = json["message"].string ?? json["Message"].string ?? Constants.defaultErrorMessage
                    self.present(Helper.standardAlert(msg), animated: true)
                    return
                }

                self.campaignId = json["campaignId"].string ?? json["id"].string
                self.paymentIntentClientSecret = json["clientSecret"].string ?? json["paymentIntentClientSecret"].string
                if let curr = json["currency"].string, !curr.isEmpty {
                    self.currencyCode = curr.uppercased()
                }
                if let amountMinor = json["totalAmountMinor"].int ?? json["amountCents"].int ?? json["amount"].int, amountMinor > 0 {
                    self.totalPrice = Double(amountMinor) / 100.0
                }
                let serverKey = (json["publishableKey"].string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let resolvedKey = !serverKey.isEmpty ? serverKey : Constants.stripePublishableKey
                StripeAPI.defaultPublishableKey = resolvedKey
                STPAPIClient.shared.publishableKey = resolvedKey

                let customerId = json["customer"]["id"].string ?? json["customerId"].string ?? ""
                let ephemeralKeySecret = json["customer"]["ephemeralKeySecret"].string ?? json["ephemeralKeySecret"].string ?? ""

                self.priceLabel?.text = self.formattedAmount(self.totalPrice, currency: self.currencyCode)

                let paymentRequired = json["paymentRequired"].bool ?? true
                let feeWaived = json["feeWaived"].bool ?? false
                if !paymentRequired || feeWaived {
                    self.promotionSuccess()
                    return
                }

                if let secret = self.paymentIntentClientSecret, !secret.isEmpty {
                    var config = PaymentSheet.Configuration()
                    config.merchantDisplayName = "ServiceApp"
                    config.returnURL = Constants.stripeReturnURL
                    config.allowsDelayedPaymentMethods = true
                    if !customerId.isEmpty, !ephemeralKeySecret.isEmpty {
                        config.customer = .init(id: customerId, ephemeralKeySecret: ephemeralKeySecret)
                    }
                    self.paymentSheet = PaymentSheet(paymentIntentClientSecret: secret, configuration: config)
                }
            }
    }

    @IBAction func payTapped(_ sender: UIButton) {
        if currencyCode == "BRL", let cid = campaignId, !cid.isEmpty {
            let amountText = formattedAmount(totalPrice, currency: "BRL")
            PixPaymentChoiceViewController.present(
                from: self,
                amountDisplay: amountText,
                onPixSelected: { [weak self] in
                    guard let self = self else { return }
                    let pixVC = PixPaymentViewController(
                        mode: .promotion(campaignId: cid),
                        defaultName: self.payerName,
                        defaultEmail: self.payerEmail,
                        amountDisplay: amountText,
                        onPaid: { [weak self] in self?.promotionSuccess() },
                        onFallbackToCard: { [weak self] in self?.presentStripeCardSheet() },
                        onCancel: { [weak self] in self?.cancelCampaignIfNeeded() }
                    )
                    self.present(pixVC, animated: true)
                },
                onCardSelected: { [weak self] in
                    self?.presentStripeCardSheet()
                },
                onCancel: { [weak self] in
                    self?.cancelCampaignIfNeeded()
                }
            )
        } else {
            presentStripeCardSheet()
        }
    }

    private func presentStripeCardSheet() {
        guard let sheet = paymentSheet else {
            createPromotionCheckout()
            return
        }
        sheet.present(from: self) { [weak self] result in
            guard let self = self else { return }
            switch result {
            case .completed:
                self.isPaymentCompleted = true
                self.verifyPromotionCampaign()
            case .canceled:
                self.cancelCampaignIfNeeded()
            case .failed(let error):
                self.cancelCampaignIfNeeded()
                self.present(Helper.standardAlert(error.localizedDescription), animated: true)
            }
        }
    }

    private func verifyPromotionCampaign() {
        guard let cid = campaignId, !cid.isEmpty,
              let url = IZURL.promotionCampaignVerifyEndpoint(campaignId: cid),
              let token = token else {
            promotionSuccess()
            return
        }

        LoadingView.cover()
        let headers = ["Authorization": token, "Content-Type": ContentType.json]
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: nil, encoding: JSONEncoding.default, headers: headers)
            .responseData { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }
                let code = response.response?.statusCode ?? 0
                if (200...299).contains(code) {
                    self.promotionSuccess()
                } else {
                    let msg: String
                    if let data = response.data, let json = try? JSON(data: data) {
                        msg = json["message"].string ?? json["Message"].string ?? Constants.defaultErrorMessage
                    } else {
                        msg = Constants.defaultErrorMessage
                    }
                    self.present(Helper.standardAlert(msg), animated: true)
                }
            }
    }

    private func cancelCampaignIfNeeded() {
        guard let cid = campaignId, !cid.isEmpty else { return }
        self.campaignId = nil
        self.paymentSheet = nil
        guard let url = IZURL.promotionCampaignCancelEndpoint(campaignId: cid),
              let token = token, !token.isEmpty else { return }
        let headers = ["Authorization": token, "Content-Type": ContentType.json]
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: nil, encoding: JSONEncoding.default, headers: headers)
            .responseData { _ in }
    }

    func promotionSuccess() {
        isPaymentCompleted = true
        campaignId = nil
        let alert = Helper.standardAlert(ServiceAppI18n.tr("promote_success")) { [weak self] in
            if let nav = self?.navigationController, nav.presentingViewController != nil {
                nav.dismiss(animated: true)
            } else {
                self?.navigationController?.popToRootViewController(animated: true)
            }
        }
        present(alert, animated: true)
    }
}
