//
//  PixPaymentViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 / AWS FIX7 + FIX9 PIX BR Parity)
//
//  Supports both:
//    - Order Acceptance PIX: POST /api/PixPayment/AcceptancePix -> POST /api/Provider/VerifyAcceptance
//    - Promotion Campaign PIX: POST /api/PixPayment/PromotionPix -> POST /api/Payment/promotion-campaign/{id}/verify
//

import UIKit
import CoreImage
import Alamofire
import SwiftyJSON
import KeychainSwift

// MARK: - Brazilian CPF (11 digits) & CNPJ (14 digits) Validator (Matches ServiceApp.Pix.cs)

enum BrazilianTaxIdValidator {
    static func digitsOnly(_ raw: String) -> String {
        raw.filter { $0.isNumber }
    }

    static func normalizeAndValidate(_ raw: String) -> String? {
        let digits = digitsOnly(raw)
        if digits.count == 11 { return isValidCpf(digits) ? digits : nil }
        if digits.count == 14 { return isValidCnpj(digits) ? digits : nil }
        return nil
    }

    static func format(_ raw: String) -> String {
        let d = Array(digitsOnly(raw).prefix(14))
        if d.count <= 11 {
            // CPF: 000.000.000-00
            var out = ""
            for (i, ch) in d.enumerated() {
                if i == 3 || i == 6 { out.append(".") }
                if i == 9 { out.append("-") }
                out.append(ch)
            }
            return out
        } else {
            // CNPJ: 00.000.000/0000-00
            var out = ""
            for (i, ch) in d.enumerated() {
                if i == 2 || i == 5 { out.append(".") }
                if i == 8 { out.append("/") }
                if i == 12 { out.append("-") }
                out.append(ch)
            }
            return out
        }
    }

    private static func allSame(_ s: String) -> Bool {
        guard let first = s.first else { return true }
        return s.allSatisfy { $0 == first }
    }

    private static func isValidCpf(_ digits: String) -> Bool {
        guard digits.count == 11, !allSame(digits) else { return false }
        let nums = digits.compactMap { Int(String($0)) }
        guard nums.count == 11 else { return false }

        var sum1 = 0
        for i in 0..<9 { sum1 += nums[i] * (10 - i) }
        var d1 = 11 - (sum1 % 11)
        if d1 >= 10 { d1 = 0 }
        guard nums[9] == d1 else { return false }

        var sum2 = 0
        for i in 0..<10 { sum2 += nums[i] * (11 - i) }
        var d2 = 11 - (sum2 % 11)
        if d2 >= 10 { d2 = 0 }
        return nums[10] == d2
    }

    private static func isValidCnpj(_ digits: String) -> Bool {
        guard digits.count == 14, !allSame(digits) else { return false }
        let nums = digits.compactMap { Int(String($0)) }
        guard nums.count == 14 else { return false }

        let w1 = [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2]
        var sum1 = 0
        for i in 0..<12 { sum1 += nums[i] * w1[i] }
        let rem1 = sum1 % 11
        let d1 = rem1 < 2 ? 0 : 11 - rem1
        guard nums[12] == d1 else { return false }

        let w2 = [6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2]
        var sum2 = 0
        for i in 0..<13 { sum2 += nums[i] * w2[i] }
        let rem2 = sum2 % 11
        let d2 = rem2 < 2 ? 0 : 11 - rem2
        return nums[13] == d2
    }
}

// MARK: - Payment Method Choice Popup (PIX vs Card — Matches Android 1.4.50)

final class PixPaymentChoiceViewController: UIViewController {
    private let amountDisplay: String?
    private let onPixSelected: () -> Void
    private let onCardSelected: () -> Void
    private let onCancel: () -> Void

    static func present(
        from presenter: UIViewController,
        amountDisplay: String?,
        onPixSelected: @escaping () -> Void,
        onCardSelected: @escaping () -> Void,
        onCancel: @escaping () -> Void
    ) {
        let vc = PixPaymentChoiceViewController(
            amountDisplay: amountDisplay,
            onPixSelected: onPixSelected,
            onCardSelected: onCardSelected,
            onCancel: onCancel
        )
        presenter.present(vc, animated: true)
    }

    init(amountDisplay: String?,
         onPixSelected: @escaping () -> Void,
         onCardSelected: @escaping () -> Void,
         onCancel: @escaping () -> Void) {
        self.amountDisplay = amountDisplay
        self.onPixSelected = onPixSelected
        self.onCardSelected = onCardSelected
        self.onCancel = onCancel
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.black.withAlphaComponent(0.55)

        let card = ServiceAppPopupCardView()
        view.addSubview(card)
        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            card.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            card.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.88)
        ])

        let titleLbl = UILabel()
        titleLbl.text = ServiceAppI18n.tr("choose_payment_method")
        titleLbl.textColor = .white
        titleLbl.font = ServiceTheme.boldFont(18)
        titleLbl.textAlignment = .center
        titleLbl.numberOfLines = 0
        card.bodyStack.addArrangedSubview(titleLbl)

        if let amount = amountDisplay, !amount.isEmpty {
            let amtLbl = UILabel()
            amtLbl.text = amount
            amtLbl.textColor = ServiceTheme.navCyan
            amtLbl.font = ServiceTheme.boldFont(22)
            amtLbl.textAlignment = .center
            card.bodyStack.addArrangedSubview(amtLbl)
        }

        let pixBtn = ServiceTheme.makePrimaryPillButton(title: ServiceAppI18n.tr("pay_with_pix"), height: 48)
        pixBtn.backgroundColor = UIColor(red: 0/255.0, green: 168/255.0, blue: 150/255.0, alpha: 1.0) // PIX teal
        pixBtn.addTarget(self, action: #selector(pixTapped), for: .touchUpInside)
        card.bodyStack.addArrangedSubview(pixBtn)

        let cardBtn = ServiceTheme.makePrimaryPillButton(title: ServiceAppI18n.tr("pay_with_card"), height: 48)
        cardBtn.addTarget(self, action: #selector(cardTapped), for: .touchUpInside)
        card.bodyStack.addArrangedSubview(cardBtn)

        let cancelBtn = ServiceTheme.makeSecondaryDarkButton(title: ServiceAppI18n.tr("cancel"), height: 44)
        cancelBtn.addTarget(self, action: #selector(cancelTapped), for: .touchUpInside)
        card.bodyStack.addArrangedSubview(cancelBtn)
    }

    @objc private func pixTapped() {
        dismiss(animated: true) { [onPixSelected] in onPixSelected() }
    }

    @objc private func cardTapped() {
        dismiss(animated: true) { [onCardSelected] in onCardSelected() }
    }

    @objc private func cancelTapped() {
        dismiss(animated: true) { [onCancel] in onCancel() }
    }
}

// MARK: - PIX Payer Form + QR Code + Auto-Verification Modal

final class PixPaymentViewController: UIViewController {

    enum Mode {
        case acceptance(orderId: String, acceptanceId: String)
        case promotion(campaignId: String)
        case receptionist(planId: String)
    }

    private let mode: Mode
    private let defaultName: String
    private let defaultEmail: String
    private let amountDisplay: String?
    private let onPaid: () -> Void
    private let onFallbackToCard: () -> Void
    private let onCancel: () -> Void

    private let card = ServiceAppPopupCardView()
    private let formStack = UIStackView()
    private let qrStack = UIStackView()

    private let nameField = UITextField()
    private let emailField = UITextField()
    private let taxIdField = UITextField()
    private let errorLabel = UILabel()

    private let qrImageView = UIImageView()
    private let codePreviewLabel = UILabel()
    private let statusLabel = UILabel()

    private var currentPixCode: String = ""
    private var receptionistCheckoutPending = false
    private var pollTimer: Timer?
    private var isVerifying = false
    private var completed = false

    init(mode: Mode,
         defaultName: String,
         defaultEmail: String,
         amountDisplay: String?,
         onPaid: @escaping () -> Void,
         onFallbackToCard: @escaping () -> Void,
         onCancel: @escaping () -> Void) {
        self.mode = mode
        self.defaultName = defaultName
        self.defaultEmail = defaultEmail
        self.amountDisplay = amountDisplay
        self.onPaid = onPaid
        self.onFallbackToCard = onFallbackToCard
        self.onCancel = onCancel
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        stopPolling()
        NotificationCenter.default.removeObserver(self)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.black.withAlphaComponent(0.60)
        hideKeyboardWhenTappedAround()
        setupLayout()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAppForeground),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )
    }

    private func setupLayout() {
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsVerticalScrollIndicator = false
        view.addSubview(scrollView)
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])

        scrollView.addSubview(card)
        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: scrollView.centerXAnchor),
            card.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.90),
            card.topAnchor.constraint(greaterThanOrEqualTo: scrollView.topAnchor, constant: 24),
            card.bottomAnchor.constraint(lessThanOrEqualTo: scrollView.bottomAnchor, constant: -24),
            card.centerYAnchor.constraint(equalTo: scrollView.centerYAnchor).withPriority(.defaultLow)
        ])

        buildFormStack()
        buildQrStack()

        card.bodyStack.addArrangedSubview(formStack)
        card.bodyStack.addArrangedSubview(qrStack)
        qrStack.isHidden = true
    }

    private func styleDarkTextField(_ tf: UITextField, placeholder: String, keyboard: UIKeyboardType = .default) {
        tf.backgroundColor = UIColor.white.withAlphaComponent(0.10)
        tf.textColor = .white
        tf.font = ServiceTheme.regularFont(15)
        tf.attributedPlaceholder = NSAttributedString(
            string: placeholder,
            attributes: [.foregroundColor: ServiceTheme.cardSubtitleText]
        )
        tf.layer.cornerRadius = 10
        tf.layer.borderWidth = 1
        tf.layer.borderColor = ServiceTheme.cardRimCyan.withAlphaComponent(0.35).cgColor
        tf.keyboardType = keyboard
        tf.autocorrectionType = .no
        tf.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 1))
        tf.leftViewMode = .always
        tf.translatesAutoresizingMaskIntoConstraints = false
        tf.heightAnchor.constraint(equalToConstant: 44).isActive = true
    }

    private func buildFormStack() {
        formStack.axis = .vertical
        formStack.spacing = 12

        let titleLbl = UILabel()
        titleLbl.text = ServiceAppI18n.tr("pix_payer_title")
        titleLbl.textColor = .white
        titleLbl.font = ServiceTheme.boldFont(18)
        titleLbl.textAlignment = .center
        formStack.addArrangedSubview(titleLbl)

        if let amount = amountDisplay, !amount.isEmpty {
            let amtLbl = UILabel()
            amtLbl.text = amount
            amtLbl.textColor = ServiceTheme.navCyan
            amtLbl.font = ServiceTheme.boldFont(20)
            amtLbl.textAlignment = .center
            formStack.addArrangedSubview(amtLbl)
        }

        let subtitleLbl = UILabel()
        subtitleLbl.text = ServiceAppI18n.tr("pix_payer_subtitle")
        subtitleLbl.textColor = ServiceTheme.cardBodyText
        subtitleLbl.font = ServiceTheme.regularFont(13)
        subtitleLbl.textAlignment = .center
        subtitleLbl.numberOfLines = 0
        formStack.addArrangedSubview(subtitleLbl)

        styleDarkTextField(nameField, placeholder: ServiceAppI18n.tr("pix_full_name"))
        nameField.text = defaultName
        nameField.autocapitalizationType = .words

        styleDarkTextField(emailField, placeholder: ServiceAppI18n.tr("pix_email"), keyboard: .emailAddress)
        emailField.text = defaultEmail
        emailField.autocapitalizationType = .none

        styleDarkTextField(taxIdField, placeholder: ServiceAppI18n.tr("pix_tax_id"), keyboard: .numberPad)
        taxIdField.addTarget(self, action: #selector(taxIdChanged), for: .editingChanged)

        formStack.addArrangedSubview(nameField)
        formStack.addArrangedSubview(emailField)
        formStack.addArrangedSubview(taxIdField)
        if case .receptionist = mode {
            // Stripe Checkout collects the legal name and Brazilian CPF/CNPJ
            // for the recurring Pix Automático mandate on the shared backend.
            nameField.isHidden = true
            taxIdField.isHidden = true
        }

        errorLabel.textColor = ServiceTheme.coralAlert
        errorLabel.font = ServiceTheme.regularFont(13)
        errorLabel.textAlignment = .center
        errorLabel.numberOfLines = 0
        errorLabel.isHidden = true
        formStack.addArrangedSubview(errorLabel)

        let generateBtn = ServiceTheme.makePrimaryPillButton(title: ServiceAppI18n.tr("pix_generate_qr"), height: 46)
        generateBtn.backgroundColor = UIColor(red: 0/255.0, green: 168/255.0, blue: 150/255.0, alpha: 1.0)
        generateBtn.addTarget(self, action: #selector(generatePixTapped), for: .touchUpInside)
        formStack.addArrangedSubview(generateBtn)

        let cardBtn = ServiceTheme.makeSecondaryDarkButton(title: ServiceAppI18n.tr("pay_with_card"), height: 42)
        cardBtn.addTarget(self, action: #selector(fallbackCardTapped), for: .touchUpInside)
        formStack.addArrangedSubview(cardBtn)

        let cancelBtn = ServiceTheme.makeSecondaryDarkButton(title: ServiceAppI18n.tr("cancel"), height: 40)
        cancelBtn.addTarget(self, action: #selector(cancelTapped), for: .touchUpInside)
        formStack.addArrangedSubview(cancelBtn)
    }

    private func buildQrStack() {
        qrStack.axis = .vertical
        qrStack.spacing = 12
        qrStack.alignment = .fill

        let titleLbl = UILabel()
        titleLbl.text = ServiceAppI18n.tr("pix_qr_title")
        titleLbl.textColor = .white
        titleLbl.font = ServiceTheme.boldFont(17)
        titleLbl.textAlignment = .center
        qrStack.addArrangedSubview(titleLbl)

        let qrContainer = UIView()
        qrContainer.backgroundColor = .white
        qrContainer.layer.cornerRadius = 14
        qrContainer.translatesAutoresizingMaskIntoConstraints = false
        qrImageView.contentMode = .scaleAspectFit
        qrImageView.translatesAutoresizingMaskIntoConstraints = false
        qrContainer.addSubview(qrImageView)
        NSLayoutConstraint.activate([
            qrImageView.topAnchor.constraint(equalTo: qrContainer.topAnchor, constant: 12),
            qrImageView.leadingAnchor.constraint(equalTo: qrContainer.leadingAnchor, constant: 12),
            qrImageView.trailingAnchor.constraint(equalTo: qrContainer.trailingAnchor, constant: -12),
            qrImageView.bottomAnchor.constraint(equalTo: qrContainer.bottomAnchor, constant: -12),
            qrImageView.widthAnchor.constraint(equalToConstant: 196),
            qrImageView.heightAnchor.constraint(equalToConstant: 196)
        ])

        let qrCenter = UIView()
        qrCenter.addSubview(qrContainer)
        NSLayoutConstraint.activate([
            qrContainer.centerXAnchor.constraint(equalTo: qrCenter.centerXAnchor),
            qrContainer.topAnchor.constraint(equalTo: qrCenter.topAnchor),
            qrContainer.bottomAnchor.constraint(equalTo: qrCenter.bottomAnchor)
        ])
        qrStack.addArrangedSubview(qrCenter)

        codePreviewLabel.textColor = ServiceTheme.cardSubtitleText
        codePreviewLabel.font = UIFont.monospacedSystemFont(ofSize: 11, weight: .regular)
        codePreviewLabel.textAlignment = .center
        codePreviewLabel.numberOfLines = 2
        codePreviewLabel.lineBreakMode = .byTruncatingMiddle
        qrStack.addArrangedSubview(codePreviewLabel)

        let copyBtn = ServiceTheme.makePrimaryPillButton(title: ServiceAppI18n.tr("pix_copy_code"), height: 46)
        copyBtn.backgroundColor = UIColor(red: 0/255.0, green: 168/255.0, blue: 150/255.0, alpha: 1.0)
        copyBtn.addTarget(self, action: #selector(copyCodeTapped), for: .touchUpInside)
        qrStack.addArrangedSubview(copyBtn)

        statusLabel.text = ServiceAppI18n.tr("pix_waiting")
        statusLabel.textColor = ServiceTheme.cardBodyText
        statusLabel.font = ServiceTheme.regularFont(13)
        statusLabel.textAlignment = .center
        statusLabel.numberOfLines = 0
        qrStack.addArrangedSubview(statusLabel)

        let verifyBtn = ServiceTheme.makePrimaryPillButton(title: ServiceAppI18n.tr("pix_verify_now"), height: 44)
        verifyBtn.addTarget(self, action: #selector(manualVerifyTapped), for: .touchUpInside)
        qrStack.addArrangedSubview(verifyBtn)

        let cancelBtn = ServiceTheme.makeSecondaryDarkButton(title: ServiceAppI18n.tr("cancel"), height: 40)
        cancelBtn.addTarget(self, action: #selector(cancelTapped), for: .touchUpInside)
        qrStack.addArrangedSubview(cancelBtn)
    }

    @objc private func taxIdChanged() {
        taxIdField.text = BrazilianTaxIdValidator.format(taxIdField.text ?? "")
    }

    @objc private func generatePixTapped() {
        view.endEditing(true)
        errorLabel.isHidden = true

        let payerName = Helper.trim(nameField.text)
        let payerEmail = Helper.trim(emailField.text)

        if case .receptionist(let planId) = mode {
            guard payerEmail.contains("@") else {
                showFormError(ServiceAppI18n.tr("pix_invalid_payer"))
                return
            }
            LoadingView.cover()
            Task { [weak self] in
                guard let self else { return }
                do {
                    let checkoutURL = try await ReceptionistAPI.shared.createPixAutomaticoCheckout(
                        plan: planId,
                        email: payerEmail
                    )
                    await MainActor.run {
                        LoadingView.hide()
                        self.receptionistCheckoutPending = true
                        self.formStack.isHidden = true
                        self.qrStack.isHidden = false
                        (self.qrStack.arrangedSubviews.first as? UILabel)?.text = ServiceAppI18n.tr("PIX Automático — autoryzacja miesięczna", "PIX Automático — monthly authorization")
                        // Hosted Checkout performs the recurring bank mandate;
                        // there is no one-time PIX QR code for this flow.
                        for index in [1, 2, 3] where self.qrStack.arrangedSubviews.indices.contains(index) {
                            self.qrStack.arrangedSubviews[index].isHidden = true
                        }
                        self.statusLabel.text = "Authorize the monthly Pix Automático mandate in the secure Stripe checkout. Return to ServiceApp after authorization; activation follows Stripe confirmation."
                        UIApplication.shared.open(checkoutURL, options: [:]) { opened in
                            if !opened {
                                self.statusLabel.text = "Unable to open the secure Stripe checkout. Tap Verify after opening the link again."
                            }
                        }
                        self.startPolling()
                    }
                } catch {
                    await MainActor.run {
                        LoadingView.hide()
                        self.showFormError(error.localizedDescription)
                    }
                }
            }
            return
        }

        guard !payerName.isEmpty, payerEmail.contains("@") else {
            showFormError(ServiceAppI18n.tr("pix_invalid_payer"))
            return
        }
        guard let normalizedTaxId = BrazilianTaxIdValidator.normalizeAndValidate(taxIdField.text ?? "") else {
            showFormError(ServiceAppI18n.tr("pix_invalid_tax_id"))
            return
        }

        guard let token = Helper.getToken() else {
            showFormError(Constants.defaultErrorMessage)
            return
        }

        let endpoint: URL?
        let params: [String: Any]
        switch mode {
        case .acceptance(let orderId, let acceptanceId):
            endpoint = IZURL.acceptancePixEndpoint
            params = [
                "id": orderId,
                "acceptanceId": acceptanceId,
                "payerName": payerName,
                "payerEmail": payerEmail,
                "taxId": normalizedTaxId
            ]
        case .promotion(let campaignId):
            endpoint = IZURL.promotionPixEndpoint
            params = [
                "campaignId": campaignId,
                "payerName": payerName,
                "payerEmail": payerEmail,
                "taxId": normalizedTaxId
            ]
        case .receptionist:
            return
        }

        guard let url = endpoint else { return }

        LoadingView.cover()
        let headers = ["Authorization": token, "Content-Type": ContentType.json]
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: params, encoding: JSONEncoding.default, headers: headers)
            .responseJSON { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }

                guard response.result.isSuccess, let raw = response.result.value else {
                    self.showFormError(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage)
                    return
                }

                let code = response.response?.statusCode ?? 0
                let json = JSON(raw)
                if code >= 400 {
                    let msg = json["message"].string ?? json["Message"].string ?? Constants.defaultErrorMessage
                    self.showFormError(msg)
                    return
                }

                let status = (json["status"].string ?? "").lowercased()
                if status == "paid" || status == "succeeded" {
                    self.verifyPaymentStatus(forceNotifyOnPending: false)
                    return
                }

                let pixCode = json["pixCode"].stringValue
                guard !pixCode.isEmpty else {
                    self.showFormError(Constants.defaultErrorMessage)
                    return
                }

                self.currentPixCode = pixCode
                self.codePreviewLabel.text = pixCode
                self.qrImageView.image = self.generateQRCode(from: pixCode)
                self.formStack.isHidden = true
                self.qrStack.isHidden = false
                self.startPolling()
            }
    }

    @objc private func copyCodeTapped() {
        UIPasteboard.general.string = currentPixCode
        statusLabel.text = ServiceAppI18n.tr("pix_copied")
        statusLabel.textColor = ServiceTheme.navCyan
    }

    @objc private func manualVerifyTapped() {
        verifyPaymentStatus(forceNotifyOnPending: true)
    }

    @objc private func handleAppForeground() {
        if !qrStack.isHidden && !completed {
            verifyPaymentStatus(forceNotifyOnPending: false)
        }
    }

    @objc private func fallbackCardTapped() {
        stopPolling()
        dismiss(animated: true) { [onFallbackToCard] in onFallbackToCard() }
    }

    @objc private func cancelTapped() {
        stopPolling()
        dismiss(animated: true) { [onCancel] in onCancel() }
    }

    private func startPolling() {
        stopPolling()
        pollTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            self?.verifyPaymentStatus(forceNotifyOnPending: false)
        }
    }

    private func stopPolling() {
        pollTimer?.invalidate()
        pollTimer = nil
    }

    private func verifyPaymentStatus(forceNotifyOnPending: Bool) {
        guard !isVerifying, !completed else { return }

        if case .receptionist = mode {
            guard receptionistCheckoutPending else { return }
            isVerifying = true
            if forceNotifyOnPending { LoadingView.cover() }
            Task { [weak self] in
                guard let self else { return }
                let usage = try? await ReceptionistAPI.shared.usage()
                await MainActor.run {
                    self.isVerifying = false
                    if forceNotifyOnPending { LoadingView.hide() }
                    if usage?.hasPaidPlan == true {
                        self.completed = true
                        self.stopPolling()
                        let paidCallback = self.onPaid
                        self.dismiss(animated: true) { paidCallback() }
                    } else if forceNotifyOnPending {
                        self.statusLabel.text = "Pix Automático authorization is still pending. The plan activates only after Stripe confirms the recurring payment."
                        self.statusLabel.textColor = ServiceTheme.cardBodyText
                    }
                }
            }
            return
        }

        guard let token = Helper.getToken() else { return }

        let endpoint: URL?
        let params: [String: Any]
        switch mode {
        case .acceptance(let orderId, let acceptanceId):
            endpoint = IZURL.acceptanceVerifyEndpoint
            params = ["id": orderId, "acceptanceId": acceptanceId]
        case .promotion(let campaignId):
            endpoint = IZURL.promotionCampaignVerifyEndpoint(campaignId: campaignId)
            params = [:]
        case .receptionist:
            return
        }

        guard let url = endpoint else { return }
        isVerifying = true
        if forceNotifyOnPending { LoadingView.cover() }

        let headers: [String: String] = ["Authorization": token, "Content-Type": ContentType.json]
        let reqParams: Parameters?
        if params.isEmpty {
            reqParams = nil
        } else {
            reqParams = params
        }
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: reqParams, encoding: JSONEncoding.default, headers: headers)
            .responseJSON { [weak self] response in
                guard let self = self else { return }
                self.isVerifying = false
                if forceNotifyOnPending { LoadingView.hide() }

                let code = response.response?.statusCode ?? 0
                let json = JSON(response.result.value ?? [:])
                let status = (json["status"].string ?? "").lowercased()
                let paidStatuses: Set<String> = ["paid", "succeeded", "active", "accepted", "completed"]
                let paid = json["paid"].boolValue || json["accepted"].boolValue || paidStatuses.contains(status)

                if (200...299).contains(code) && (paid || status.isEmpty) {
                    self.completed = true
                    self.stopPolling()
                    let paidCallback = self.onPaid
                    self.dismiss(animated: true) {
                        paidCallback()
                    }
                } else if forceNotifyOnPending {
                    self.statusLabel.text = ServiceAppI18n.tr("pix_waiting")
                    self.statusLabel.textColor = ServiceTheme.cardBodyText
                }
            }
    }

    private func showFormError(_ message: String) {
        errorLabel.text = message
        errorLabel.isHidden = false
    }

    private func generateQRCode(from string: String) -> UIImage? {
        guard let data = string.data(using: .utf8),
              let filter = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        filter.setValue(data, forKey: "inputMessage")
        filter.setValue("M", forKey: "inputCorrectionLevel")
        guard let output = filter.outputImage else { return nil }
        let scaled = output.transformed(by: CGAffineTransform(scaleX: 8, y: 8))
        if let cgImage = CIContext().createCGImage(scaled, from: scaled.extent) {
            return UIImage(cgImage: cgImage)
        }
        return UIImage(ciImage: scaled)
    }
}

private extension NSLayoutConstraint {
    func withPriority(_ priority: UILayoutPriority) -> NSLayoutConstraint {
        self.priority = priority
        return self
    }
}
