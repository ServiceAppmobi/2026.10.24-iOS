//
//  RegisterStep1ViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 RegisterActivity Flow)
//
//  Implements the exact 5-step Android 1.4.50 registration process:
//   Step 0: register_phone_number.xml (Country + Phone + SMS Limit Info + Terms/Privacy + Next)
//   Step 1: register_activate_phone.xml (6-digit OTP boxes + Next)
//   Step 2: register_user_data.xml (Account Type, First Name, Surname, Email, Login, Password, Friend SMS/Email)
//   Step 3: register_company_data.xml + activity_services_selection.xml (Providers only)
//   Step 4: register_friends.xml (Invite via SMS / Email / Skip -> Main Tabs)
//

import UIKit
import AuthenticationServices
import Alamofire
import SwiftyJSON
import DropDown
import CoreLocation

class RegisterStep1ViewController: UIViewController, CLLocationManagerDelegate {

    // Preserve legacy Storyboard IBOutlets as hidden so Main.storyboard connections never crash
    @IBOutlet private weak var loginField: UITextField!
    @IBOutlet private weak var checkBoxButton: CheckBoxButton!
    @IBOutlet private weak var goForwardButton: UIButton!

    @IBAction func goForward(_ sender: UIButton) { phoneNextTapped() }
    @IBAction func openRegulation(_ sender: AnyObject) { openTermsURL() }

    private enum Step: Int {
        case phone = 0
        case otp = 1
        case userData = 2
        case companyData = 3
        case friends = 4
    }

    private lazy var appleSignIn = AppleIDSignInCoordinator(presenter: self)
    private let appleSignUpButton = ASAuthorizationAppleIDButton(authorizationButtonType: .signUp, authorizationButtonStyle: .black)
    private let appleDividerRow = UIStackView()

    private var currentStep: Step = .phone
    private let backButton = UIButton(type: .system)
    private let pageContainer = UIView()

    // Pages
    private let phoneScroll = UIScrollView()
    private let otpScroll = UIScrollView()
    private let userScroll = UIScrollView()
    private let companyScroll = UIScrollView()
    private let friendsView = UIView()

    // Step 0 (Phone)
    private var countries: [(id: String, name: String, areaCode: String, isoCode: String)] = []
    private var selectedCountry: (id: String, name: String, areaCode: String, isoCode: String)?
    private let countryButton = UIButton(type: .system)
    private let countryDropDown = DropDown()
    private let prefixLabel = UILabel()
    private let phoneTextField = UITextField()
    private let termsCheckButton = UIButton(type: .system)
    private var termsAccepted = false
    private var wholePhoneNumber = ""

    // Step 1 (6-char OTP + GetUserDataByPhone pre-registered lookup)
    private let otpSubtitleLabel = UILabel()
    private var otpFields: [UITextField] = []
    private let otpLimitInfoLabel = UILabel()
    private let otpCountdownLabel = UILabel()
    private let otpResendButton = UIButton(type: .system)
    private var otpCountdownTimer: Timer?
    private var activatingCode = ""
    private var createdByPropertyManager = false
    private var preRegisteredAccessToken: String?

    // Step 2 (User Data)
    private var accountTypes: [(id: String, name: String)] = []
    private var selectedAccountType: AccountType?
    private let accountTypeButton = UIButton(type: .system)
    private let accountTypeDropDown = DropDown()
    private let firstNameField = UITextField()
    private let surnameField = UITextField()
    private let emailField = UITextField()
    private let userLoginField = UITextField()
    private let userPasswordField = UITextField()
    private let userPasswordEye = UIButton(type: .system)
    private let cbSmsButton = UIButton(type: .system)
    private let cbEmailButton = UIButton(type: .system)
    private var informBySms = false
    private var informByEmail = false

    // Step 3 (Company Data)
    private let companyNameField = UITextField()
    private let streetField = UITextField()
    private let flatField = UITextField()
    private let postalField = UITextField()
    private let cityField = UITextField()
    private let nipField = UITextField()
    private let companyEmailField = UITextField()
    private let rangeButton = UIButton(type: .system)
    private let rangeDropDown = DropDown()
    private var distances: [(id: String, name: String)] = []
    private var selectedDistance: (id: String, name: String)?
    private let servicesSelectButton = UIButton(type: .system)
    private let selectedServicesLabel = UILabel()
    private var allServices: [Service] = []
    private var selectedServices: [Service] = []
    private let companyDescTextView = UITextView()

    // GPS for Customer lat/lng & Provider address autofill
    private let locationManager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private var currentLocation: CLLocation?

    override func viewDidLoad() {
        super.viewDidLoad()
        hideKeyboardWhenTappedAround()
        view.subviews.forEach { $0.isHidden = true }
        view.backgroundColor = .white

        setupRootLayout()
        buildPhonePage()
        buildOtpPage()
        buildUserDataPage()
        buildCompanyDataPage()
        buildFriendsPage()

        showStep(.phone, animated: false)
        loadCountries()
        loadAccountTypes()
        loadDistances()
        loadServices()
        startLocationIfAuthorized()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    // MARK: - Root Container (matches activity_register.xml)

    private func setupRootLayout() {
        let backCfg = UIImage.SymbolConfiguration(pointSize: 20, weight: .semibold)
        backButton.setImage(UIImage(systemName: "chevron.left", withConfiguration: backCfg), for: .normal)
        backButton.tintColor = ServiceTheme.androidText1
        backButton.addTarget(self, action: #selector(handleBack), for: .touchUpInside)
        backButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(backButton)

        pageContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(pageContainer)

        NSLayoutConstraint.activate([
            backButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            backButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 10),
            backButton.widthAnchor.constraint(equalToConstant: 40),
            backButton.heightAnchor.constraint(equalToConstant: 40),

            pageContainer.topAnchor.constraint(equalTo: backButton.bottomAnchor, constant: 2),
            pageContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            pageContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            pageContainer.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])

        for page in [phoneScroll, otpScroll, userScroll, companyScroll, friendsView] {
            page.translatesAutoresizingMaskIntoConstraints = false
            pageContainer.addSubview(page)
            NSLayoutConstraint.activate([
                page.topAnchor.constraint(equalTo: pageContainer.topAnchor),
                page.leadingAnchor.constraint(equalTo: pageContainer.leadingAnchor),
                page.trailingAnchor.constraint(equalTo: pageContainer.trailingAnchor),
                page.bottomAnchor.constraint(equalTo: pageContainer.bottomAnchor)
            ])
        }
    }

    private func showStep(_ step: Step, animated: Bool = true) {
        view.endEditing(true)
        currentStep = step
        backButton.isHidden = (step == .friends)

        let pages: [(Step, UIView)] = [
            (.phone, phoneScroll),
            (.otp, otpScroll),
            (.userData, userScroll),
            (.companyData, companyScroll),
            (.friends, friendsView)
        ]

        for (s, v) in pages {
            v.isHidden = (s != step)
        }

        if step == .otp {
            otpSubtitleLabel.text = String(format: ServiceAppI18n.tr("reg_code_subtitle"), wholePhoneNumber)
            otpFields.forEach { $0.text = "" }
            otpFields.first?.becomeFirstResponder()
            startOtpCountdownTimer()
        } else {
            stopOtpCountdownTimer()
        }
        if step == .companyData {
            if (companyNameField.text ?? "").isEmpty {
                let fullName = "\(Helper.trim(firstNameField.text)) \(Helper.trim(surnameField.text))".trimmingCharacters(in: .whitespaces)
                companyNameField.text = fullName
            }
            if (companyEmailField.text ?? "").isEmpty {
                companyEmailField.text = Helper.trim(emailField.text)
            }
        }
    }

    @objc private func handleBack() {
        switch currentStep {
        case .phone:
            if let nav = navigationController, nav.viewControllers.count > 1 {
                nav.popViewController(animated: true)
            } else {
                dismiss(animated: true)
            }
        case .otp:
            showStep(.phone)
        case .userData:
            showStep(.otp)
        case .companyData:
            showStep(.userData)
        case .friends:
            finishRegistrationAndEnterApp()
        }
    }

    // MARK: - Helpers (Android 1.4.50 Material Inputs)

    private func makeScrollStack(in scroll: UIScrollView, horizontalPadding: CGFloat = 24) -> UIStackView {
        scroll.alwaysBounceVertical = true
        scroll.keyboardDismissMode = .interactive
        scroll.backgroundColor = .white

        let stack = UIStackView()
        stack.axis = .vertical
        stack.alignment = .fill
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: scroll.topAnchor, constant: 6),
            stack.leadingAnchor.constraint(equalTo: scroll.leadingAnchor, constant: horizontalPadding),
            stack.trailingAnchor.constraint(equalTo: scroll.trailingAnchor, constant: -horizontalPadding),
            stack.bottomAnchor.constraint(equalTo: scroll.bottomAnchor, constant: -24),
            stack.widthAnchor.constraint(equalTo: scroll.widthAnchor, constant: -horizontalPadding * 2)
        ])
        return stack
    }

    private func addHeader(to stack: UIStackView, title: String, subtitle: String, subtitleLabelOut: UILabel? = nil) {
        let logoWrap = UIView()
        let logo = ServiceAppLogoBadgeView()
        logo.translatesAutoresizingMaskIntoConstraints = false
        logoWrap.addSubview(logo)
        NSLayoutConstraint.activate([
            logo.topAnchor.constraint(equalTo: logoWrap.topAnchor, constant: 4),
            logo.bottomAnchor.constraint(equalTo: logoWrap.bottomAnchor, constant: -4),
            logo.centerXAnchor.constraint(equalTo: logoWrap.centerXAnchor),
            logo.widthAnchor.constraint(equalToConstant: 78),
            logo.heightAnchor.constraint(equalToConstant: 78)
        ])
        stack.addArrangedSubview(logoWrap)

        let titleLbl = UILabel()
        titleLbl.text = title
        titleLbl.font = ServiceTheme.boldFont(20)
        titleLbl.textColor = UIColor(red: 15/255.0, green: 23/255.0, blue: 42/255.0, alpha: 1.0)
        titleLbl.textAlignment = .center
        titleLbl.numberOfLines = 0
        stack.addArrangedSubview(titleLbl)

        let subLbl = subtitleLabelOut ?? UILabel()
        subLbl.text = subtitle
        subLbl.font = ServiceTheme.regularFont(14)
        subLbl.textColor = UIColor(red: 100/255.0, green: 116/255.0, blue: 139/255.0, alpha: 1.0)
        subLbl.textAlignment = .center
        subLbl.numberOfLines = 0
        stack.addArrangedSubview(subLbl)

        let sp = UIView()
        sp.heightAnchor.constraint(equalToConstant: 6).isActive = true
        stack.addArrangedSubview(sp)
    }

    private func makeOutlinedField(_ field: UITextField,
                                   placeholder: String,
                                   keyboard: UIKeyboardType = .default,
                                   isSecure: Bool = false,
                                   trailingView: UIView? = nil) -> UIView {
        let box = UIView()
        box.backgroundColor = ServiceTheme.androidInputBg
        box.layer.cornerRadius = 10
        box.layer.borderWidth = 1
        box.layer.borderColor = ServiceTheme.androidStroke.cgColor
        box.translatesAutoresizingMaskIntoConstraints = false
        box.heightAnchor.constraint(equalToConstant: 52).isActive = true

        field.placeholder = placeholder
        field.font = ServiceTheme.regularFont(15)
        field.textColor = ServiceTheme.androidText1
        field.keyboardType = keyboard
        field.isSecureTextEntry = isSecure
        field.autocorrectionType = .no
        field.borderStyle = .none
        field.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(field)

        NSLayoutConstraint.activate([
            field.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 14),
            field.topAnchor.constraint(equalTo: box.topAnchor),
            field.bottomAnchor.constraint(equalTo: box.bottomAnchor)
        ])

        if let trailing = trailingView {
            trailing.translatesAutoresizingMaskIntoConstraints = false
            box.addSubview(trailing)
            NSLayoutConstraint.activate([
                trailing.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -10),
                trailing.centerYAnchor.constraint(equalTo: box.centerYAnchor),
                trailing.widthAnchor.constraint(equalToConstant: 36),
                trailing.heightAnchor.constraint(equalToConstant: 36),
                field.trailingAnchor.constraint(equalTo: trailing.leadingAnchor, constant: -6)
            ])
        } else {
            field.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -14).isActive = true
        }
        return box
    }

    private func makeOutlinedDropdown(_ button: UIButton, placeholder: String, action: Selector) -> UIView {
        button.backgroundColor = ServiceTheme.androidInputBg
        button.layer.cornerRadius = 10
        button.layer.borderWidth = 1
        button.layer.borderColor = ServiceTheme.androidStroke.cgColor
        button.setTitle(placeholder, for: .normal)
        button.setTitleColor(ServiceTheme.androidGrey1, for: .normal)
        button.titleLabel?.font = ServiceTheme.regularFont(15)
        button.contentHorizontalAlignment = .left
        button.contentEdgeInsets = UIEdgeInsets(top: 14, left: 14, bottom: 14, right: 36)
        button.addTarget(self, action: action, for: .touchUpInside)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.heightAnchor.constraint(equalToConstant: 52).isActive = true

        let chevron = UIImageView(image: UIImage(systemName: "chevron.down"))
        chevron.tintColor = ServiceTheme.androidGrey1
        chevron.isUserInteractionEnabled = false
        chevron.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(chevron)
        NSLayoutConstraint.activate([
            chevron.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -14),
            chevron.centerYAnchor.constraint(equalTo: button.centerYAnchor),
            chevron.widthAnchor.constraint(equalToConstant: 16),
            chevron.heightAnchor.constraint(equalToConstant: 16)
        ])
        return button
    }

    private func styleCheckbox(_ btn: UIButton, checked: Bool, title: String) {
        let iconName = checked ? "checkmark.square.fill" : "square"
        let cfg = UIImage.SymbolConfiguration(pointSize: 20, weight: .medium)
        btn.setImage(UIImage(systemName: iconName, withConfiguration: cfg), for: .normal)
        btn.setTitle("  \(title)", for: .normal)
        btn.tintColor = checked ? ServiceTheme.androidMain : ServiceTheme.androidGrey1
        btn.setTitleColor(ServiceTheme.androidText1, for: .normal)
        btn.titleLabel?.font = ServiceTheme.regularFont(14)
        btn.contentHorizontalAlignment = .left
    }

    // MARK: - Step 0: register_phone_number.xml

    private func buildPhonePage() {
        let stack = makeScrollStack(in: phoneScroll)
        addHeader(
            to: stack,
            title: ServiceAppI18n.tr("reg_enter_phone_title"),
            subtitle: ServiceAppI18n.tr("reg_enter_phone_subtitle")
        )

        // Country picker
        stack.addArrangedSubview(makeOutlinedDropdown(
            countryButton,
            placeholder: ServiceAppI18n.tr("reg_select_country"),
            action: #selector(countryDropdownTapped)
        ))
        countryDropDown.anchorView = countryButton
        countryDropDown.bottomOffset = CGPoint(x: 0, y: 54)
        countryDropDown.backgroundColor = .white
        countryDropDown.cornerRadius = 10
        countryDropDown.cellHeight = 46
        countryDropDown.textFont = ServiceTheme.regularFont(15)
        countryDropDown.textColor = ServiceTheme.androidText1
        countryDropDown.selectionBackgroundColor = ServiceTheme.androidBlueBg
        countryDropDown.selectionAction = { [weak self] index, _ in
            guard let self = self, index < self.countries.count else { return }
            self.selectCountry(self.countries[index])
        }

        // Phone input box with area code prefix
        let phoneBox = UIView()
        phoneBox.backgroundColor = ServiceTheme.androidInputBg
        phoneBox.layer.cornerRadius = 10
        phoneBox.layer.borderWidth = 1
        phoneBox.layer.borderColor = ServiceTheme.androidStroke.cgColor
        phoneBox.translatesAutoresizingMaskIntoConstraints = false
        phoneBox.heightAnchor.constraint(equalToConstant: 52).isActive = true

        prefixLabel.text = "+48"
        prefixLabel.font = ServiceTheme.semiBoldFont(15)
        prefixLabel.textColor = ServiceTheme.androidMain
        prefixLabel.setContentHuggingPriority(.required, for: .horizontal)
        prefixLabel.translatesAutoresizingMaskIntoConstraints = false
        phoneBox.addSubview(prefixLabel)

        let sep = UIView()
        sep.backgroundColor = ServiceTheme.androidStroke
        sep.translatesAutoresizingMaskIntoConstraints = false
        phoneBox.addSubview(sep)

        phoneTextField.placeholder = ServiceAppI18n.tr("reg_enter_phone_title")
        phoneTextField.font = ServiceTheme.regularFont(15)
        phoneTextField.textColor = ServiceTheme.androidText1
        phoneTextField.keyboardType = .phonePad
        // iOS cannot hand the SIM number to an app; with this hint it offers the owner's number above the keyboard.
        phoneTextField.textContentType = .telephoneNumber
        phoneTextField.borderStyle = .none
        phoneTextField.translatesAutoresizingMaskIntoConstraints = false
        phoneBox.addSubview(phoneTextField)

        NSLayoutConstraint.activate([
            prefixLabel.leadingAnchor.constraint(equalTo: phoneBox.leadingAnchor, constant: 14),
            prefixLabel.centerYAnchor.constraint(equalTo: phoneBox.centerYAnchor),

            sep.leadingAnchor.constraint(equalTo: prefixLabel.trailingAnchor, constant: 10),
            sep.centerYAnchor.constraint(equalTo: phoneBox.centerYAnchor),
            sep.widthAnchor.constraint(equalToConstant: 1),
            sep.heightAnchor.constraint(equalToConstant: 24),

            phoneTextField.leadingAnchor.constraint(equalTo: sep.trailingAnchor, constant: 10),
            phoneTextField.trailingAnchor.constraint(equalTo: phoneBox.trailingAnchor, constant: -14),
            phoneTextField.topAnchor.constraint(equalTo: phoneBox.topAnchor),
            phoneTextField.bottomAnchor.constraint(equalTo: phoneBox.bottomAnchor)
        ])
        stack.addArrangedSubview(phoneBox)

        // Exact SMS limit info (12sp #64748B)
        let smsInfoLbl = UILabel()
        smsInfoLbl.text = ServiceAppI18n.tr("reg_sms_limit_info")
        smsInfoLbl.font = ServiceTheme.regularFont(12)
        smsInfoLbl.textColor = UIColor(red: 100/255.0, green: 116/255.0, blue: 139/255.0, alpha: 1.0)
        smsInfoLbl.textAlignment = .center
        smsInfoLbl.numberOfLines = 0
        stack.addArrangedSubview(smsInfoLbl)

        // Terms checkbox + Regulamin i Polityka prywatności links
        styleCheckbox(termsCheckButton, checked: false, title: ServiceAppI18n.tr("reg_accept"))
        termsCheckButton.addTarget(self, action: #selector(toggleTerms), for: .touchUpInside)
        stack.addArrangedSubview(termsCheckButton)

        let linksRow = UIStackView()
        linksRow.axis = .horizontal
        linksRow.alignment = .center
        linksRow.distribution = .fill
        linksRow.spacing = 6

        let termsBtn = UIButton(type: .system)
        termsBtn.setTitle(ServiceAppI18n.tr("reg_terms"), for: .normal)
        termsBtn.setTitleColor(UIColor(red: 2/255.0, green: 132/255.0, blue: 199/255.0, alpha: 1.0), for: .normal)
        termsBtn.titleLabel?.font = ServiceTheme.boldFont(14)
        termsBtn.addTarget(self, action: #selector(openTermsURL), for: .touchUpInside)

        let andLbl = UILabel()
        andLbl.text = ServiceAppI18n.tr("reg_and")
        andLbl.font = ServiceTheme.regularFont(14)
        andLbl.textColor = UIColor(red: 100/255.0, green: 116/255.0, blue: 139/255.0, alpha: 1.0)
        andLbl.setContentHuggingPriority(.required, for: .horizontal)

        let privacyBtn = UIButton(type: .system)
        privacyBtn.setTitle(ServiceAppI18n.tr("reg_privacy"), for: .normal)
        privacyBtn.setTitleColor(UIColor(red: 2/255.0, green: 132/255.0, blue: 199/255.0, alpha: 1.0), for: .normal)
        privacyBtn.titleLabel?.font = ServiceTheme.boldFont(14)
        privacyBtn.addTarget(self, action: #selector(openPrivacyURL), for: .touchUpInside)

        linksRow.addArrangedSubview(termsBtn)
        linksRow.addArrangedSubview(andLbl)
        linksRow.addArrangedSubview(privacyBtn)
        linksRow.addArrangedSubview(UIView())
        stack.addArrangedSubview(linksRow)

        let nextBtn = ServiceTheme.makeAndroidSolidBlueButton(
            title: ServiceAppI18n.tr("reg_next"),
            target: self,
            action: #selector(phoneNextTapped)
        )
        stack.addArrangedSubview(nextBtn)

        // "lub" divider + Sign up with Apple
        appleDividerRow.axis = .horizontal
        appleDividerRow.alignment = .center
        appleDividerRow.spacing = 12
        let leftLine = UIView()
        let rightLine = UIView()
        for line in [leftLine, rightLine] {
            line.backgroundColor = ServiceTheme.androidLineColor
            line.heightAnchor.constraint(equalToConstant: 1).isActive = true
        }
        let orLbl = UILabel()
        orLbl.text = ServiceAppI18n.tr("or_label")
        orLbl.font = ServiceTheme.mediumFont(13)
        orLbl.textColor = ServiceTheme.androidGrey1
        orLbl.setContentHuggingPriority(.required, for: .horizontal)
        appleDividerRow.addArrangedSubview(leftLine)
        appleDividerRow.addArrangedSubview(orLbl)
        appleDividerRow.addArrangedSubview(rightLine)
        leftLine.widthAnchor.constraint(equalTo: rightLine.widthAnchor).isActive = true
        stack.addArrangedSubview(appleDividerRow)

        appleSignUpButton.cornerRadius = 10
        appleSignUpButton.translatesAutoresizingMaskIntoConstraints = false
        appleSignUpButton.heightAnchor.constraint(equalToConstant: 52).isActive = true
        appleSignUpButton.addTarget(self, action: #selector(appleSignUpTapped), for: .touchUpInside)
        stack.addArrangedSubview(appleSignUpButton)
    }

    // MARK: - Sign up with Apple

    /// An Apple ID that already has an account logs in; a new one continues in the short sign-up form.
    @objc private func appleSignUpTapped() {
        appleSignIn.start { [weak self] outcome in
            guard let self = self else { return }
            switch outcome {
            case .loggedIn:
                self.finishRegistrationAndEnterApp()
            case .registrationRequired(let profile):
                ProfileFormViewController.presentAppleSignUp(profile, termsAccepted: self.termsAccepted, from: self)
            case .failed(let message):
                self.present(Helper.standardAlert(message), animated: true)
            }
        }
    }

    private func selectCountry(_ country: (id: String, name: String, areaCode: String, isoCode: String)) {
        selectedCountry = country
        countryButton.setTitle(
            CountryFlagHelper.displayTitle(name: country.name, areaCode: country.areaCode, explicitIso: country.isoCode),
            for: .normal
        )
        countryButton.setTitleColor(ServiceTheme.androidText1, for: .normal)
        prefixLabel.text = country.areaCode
        phoneTextField.isEnabled = true
    }

    @objc private func countryDropdownTapped() {
        if countries.isEmpty { loadCountries() }
        countryDropDown.show()
    }

    @objc private func toggleTerms() {
        termsAccepted.toggle()
        styleCheckbox(termsCheckButton, checked: termsAccepted, title: ServiceAppI18n.tr("reg_accept"))
    }

    @objc private func openTermsURL() {
        if let url = URL(string: "https://serviceapp.mobi/#/terms") {
            UIApplication.shared.open(url)
        }
    }

    @objc private func openPrivacyURL() {
        if let url = URL(string: "https://serviceapp.mobi/#/privacy-policy") {
            UIApplication.shared.open(url)
        }
    }

    @objc private func phoneNextTapped() {
        view.endEditing(true)
        guard termsAccepted else {
            present(Helper.standardAlert(NSLocalizedString("Zaakceptuj regulamin i politykę prywatności, aby kontynuować.", comment: "")), animated: true)
            return
        }
        let rawInput = Helper.trim(phoneTextField.text)
        // A number inserted from the iOS suggestion carries its own country code.
        if let code = PhoneNumberNormalizer.internationalAreaCode(in: rawInput, knownAreaCodes: countries.map { $0.areaCode }),
           code != selectedCountry?.areaCode,
           let country = countries.first(where: { $0.areaCode == code }) {
            selectCountry(country)
        }
        let prefix = selectedCountry?.areaCode ?? prefixLabel.text ?? "+48"
        let normalizedLocal = PhoneNumberNormalizer.normalize(raw: rawInput, areaCode: prefix)
        guard PhoneNumberNormalizer.hasOnlyAllowedChars(rawInput),
              PhoneNumberNormalizer.isValidLength(normalizedLocal) else {
            present(Helper.standardAlert(NSLocalizedString("Wprowadź poprawny numer telefonu.", comment: "")), animated: true)
            return
        }
        wholePhoneNumber = PhoneNumberNormalizer.e164(raw: rawInput, areaCode: prefix)
        sendVerificationSms(advanceToOtpOnSuccess: true)
    }

    private func sendVerificationSms(advanceToOtpOnSuccess: Bool) {
        // 1:1 Android 1.4.50 SmsSendLimiter (5-min cooldown, max 3 SMS / 24h block)
        if SmsSendLimiter.shared.presentLimitAlertIfNeeded(phone: wholePhoneNumber, from: self) {
            return
        }

        guard let url = IZURL.accountVerificationSMSEndpoint else { return }
        LoadingView.cover()
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: ["phone": wholePhoneNumber], encoding: JSONEncoding.default, headers: ["Content-Type": ContentType.json])
            .responseJSON { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }
                guard response.result.isSuccess else {
                    self.present(Helper.standardAlert(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage), animated: true)
                    return
                }
                let code = response.response?.statusCode ?? 0
                if code == 200 || code == 204 {
                    SmsSendLimiter.shared.recordSent(phone: self.wholePhoneNumber)
                    if advanceToOtpOnSuccess {
                        self.showStep(.otp)
                    } else {
                        self.startOtpCountdownTimer()
                        self.present(Helper.standardAlert(ServiceAppI18n.tr("reg_sms_resent")), animated: true)
                    }
                } else {
                    let msg = (response.result.value.flatMap { JSON($0)["message"].string }) ?? Constants.defaultErrorMessage
                    self.present(Helper.standardAlert(msg), animated: true)
                }
            }
    }

    // MARK: - Step 1: register_activate_phone.xml (6-char uppercase alphanumeric OTP + Resend)

    private func buildOtpPage() {
        let stack = makeScrollStack(in: otpScroll)
        addHeader(
            to: stack,
            title: ServiceAppI18n.tr("reg_code_title"),
            subtitle: "",
            subtitleLabelOut: otpSubtitleLabel
        )

        let codeRow = UIStackView()
        codeRow.axis = .horizontal
        codeRow.distribution = .fillEqually
        codeRow.spacing = 8
        codeRow.translatesAutoresizingMaskIntoConstraints = false
        codeRow.heightAnchor.constraint(equalToConstant: 58).isActive = true

        otpFields = (0..<6).map { idx in
            let tf = UITextField()
            tf.tag = 900 + idx
            tf.backgroundColor = ServiceTheme.androidInputBg
            tf.layer.cornerRadius = 10
            tf.layer.borderWidth = 1.2
            tf.layer.borderColor = ServiceTheme.androidStroke.cgColor
            tf.font = ServiceTheme.boldFont(22)
            tf.textColor = ServiceTheme.androidText1
            tf.textAlignment = .center
            tf.keyboardType = .asciiCapable
            tf.autocapitalizationType = .allCharacters
            tf.autocorrectionType = .no
            if idx == 0 { tf.textContentType = .oneTimeCode }
            tf.delegate = self
            tf.addTarget(self, action: #selector(otpFieldChanged(_:)), for: .editingChanged)
            codeRow.addArrangedSubview(tf)
            return tf
        }
        stack.addArrangedSubview(codeRow)

        otpLimitInfoLabel.text = ServiceAppI18n.tr("reg_sms_limit_info")
        otpLimitInfoLabel.font = ServiceTheme.regularFont(12.5)
        otpLimitInfoLabel.textColor = ServiceTheme.androidGrey1
        otpLimitInfoLabel.textAlignment = .center
        otpLimitInfoLabel.numberOfLines = 0
        stack.addArrangedSubview(otpLimitInfoLabel)

        otpCountdownLabel.font = ServiceTheme.semiBoldFont(13.5)
        otpCountdownLabel.textColor = ServiceTheme.androidText1
        otpCountdownLabel.textAlignment = .center
        otpCountdownLabel.numberOfLines = 0
        otpCountdownLabel.isHidden = true
        stack.addArrangedSubview(otpCountdownLabel)

        otpResendButton.setTitle(ServiceAppI18n.tr("reg_resend_sms"), for: .normal)
        otpResendButton.setTitleColor(ServiceTheme.androidMain, for: .normal)
        otpResendButton.setTitleColor(ServiceTheme.androidGrey1, for: .disabled)
        otpResendButton.titleLabel?.font = ServiceTheme.semiBoldFont(14)
        otpResendButton.heightAnchor.constraint(equalToConstant: 38).isActive = true
        otpResendButton.addTarget(self, action: #selector(resendSmsTapped), for: .touchUpInside)
        stack.addArrangedSubview(otpResendButton)

        let sp = UIView()
        sp.heightAnchor.constraint(equalToConstant: 8).isActive = true
        stack.addArrangedSubview(sp)

        let nextBtn = ServiceTheme.makeAndroidSolidBlueButton(
            title: ServiceAppI18n.tr("reg_next"),
            target: self,
            action: #selector(otpNextTapped)
        )
        stack.addArrangedSubview(nextBtn)
    }

    private func startOtpCountdownTimer() {
        stopOtpCountdownTimer()
        updateOtpCountdownUI()
        otpCountdownTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateOtpCountdownUI()
        }
    }

    private func stopOtpCountdownTimer() {
        otpCountdownTimer?.invalidate()
        otpCountdownTimer = nil
    }

    private func updateOtpCountdownUI() {
        guard !wholePhoneNumber.isEmpty else {
            otpCountdownLabel.isHidden = true
            otpResendButton.isEnabled = true
            otpResendButton.alpha = 1.0
            return
        }
        switch SmsSendLimiter.shared.check(phone: wholePhoneNumber) {
        case .allowed:
            otpCountdownLabel.isHidden = true
            otpResendButton.isEnabled = true
            otpResendButton.alpha = 1.0
            stopOtpCountdownTimer()
        case .cooldown(let remaining):
            let secs = max(1, Int(ceil(remaining)))
            let timeStr = String(format: "%02d:%02d", secs / 60, secs % 60)
            otpCountdownLabel.text = String(format: ServiceAppI18n.tr("reg_sms_countdown"), timeStr)
            otpCountdownLabel.textColor = ServiceTheme.androidText1
            otpCountdownLabel.isHidden = false
            otpResendButton.isEnabled = false
            otpResendButton.alpha = 0.45
        case .blocked(let remaining):
            let secs = max(1, Int(ceil(remaining)))
            let hours = secs / 3600
            let mins = (secs % 3600) / 60
            let remSecs = secs % 60
            let timeStr = String(format: "%02d:%02d:%02d", hours, mins, remSecs)
            otpCountdownLabel.text = String(format: ServiceAppI18n.tr("reg_sms_daily_limit_countdown"), timeStr)
            otpCountdownLabel.textColor = ServiceTheme.androidRed
            otpCountdownLabel.isHidden = false
            otpResendButton.isEnabled = false
            otpResendButton.alpha = 0.45
        }
    }

    @objc private func resendSmsTapped() {
        view.endEditing(true)
        guard !wholePhoneNumber.isEmpty else { return }
        sendVerificationSms(advanceToOtpOnSuccess: false)
    }

    @objc private func otpFieldChanged(_ sender: UITextField) {
        let idx = sender.tag - 900
        let rawText = sender.text ?? ""

        // Support paste of full Twilio SMS body or iOS .oneTimeCode AutoFill
        if rawText.count > 1 {
            let extracted = RegistrationSmsCode.extract(from: rawText)
                ?? String(rawText.uppercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber) }.prefix(6))
            for (i, ch) in extracted.prefix(6).enumerated() {
                otpFields[i].text = String(ch)
            }
            if extracted.count >= 6 {
                view.endEditing(true)
            } else {
                otpFields[min(extracted.count, 5)].becomeFirstResponder()
            }
            return
        }

        let clean = rawText.uppercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber) }
        sender.text = String(clean.prefix(1))
        if clean.count == 1 && idx < 5 {
            otpFields[idx + 1].becomeFirstResponder()
        } else if clean.isEmpty && idx > 0 {
            otpFields[idx - 1].becomeFirstResponder()
        }
    }

    @objc private func otpNextTapped() {
        view.endEditing(true)
        activatingCode = otpFields.compactMap { $0.text }.joined()
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
        guard activatingCode.count == 6 else {
            present(Helper.standardAlert(ServiceAppI18n.tr("reg_code_invalid")), animated: true)
            return
        }

        // 1:1 Android 1.4.50 PhoneActivateView: call GET api/Account/GetUserDataByPhone?phoneNumber=&smsCode=
        // to validate code AND pre-populate account if pre-created by a Property Manager.
        guard let lookupUrl = IZURL.getUserDataByPhoneEndpoint else {
            verifyCodeFallback()
            return
        }
        LoadingView.cover()
        let queryParams: Parameters = [
            "phoneNumber": wholePhoneNumber,
            "smsCode": activatingCode
        ]
        AlamofireSessionManager.sharedInstance
            .request(lookupUrl, method: .get, parameters: queryParams, encoding: URLEncoding.queryString)
            .responseJSON { [weak self] response in
                guard let self = self else { return }
                let status = response.response?.statusCode ?? 0
                if status == 404 || status == 405 {
                    self.verifyCodeFallback()
                    return
                }
                LoadingView.hide()
                guard response.result.isSuccess else {
                    if status == 204 {
                        self.createdByPropertyManager = false
                        self.preRegisteredAccessToken = nil
                        self.showStep(.userData)
                        return
                    }
                    self.present(Helper.standardAlert(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage), animated: true)
                    return
                }
                if status == 200 || status == 204 {
                    self.applyPreRegisteredProfileIfPresent(response.result.value.map { JSON($0) })
                    self.showStep(.userData)
                } else {
                    let msg = (response.result.value.flatMap { JSON($0)["message"].string }) ?? Constants.defaultErrorMessage
                    self.present(Helper.standardAlert(msg), animated: true)
                }
            }
    }

    private func verifyCodeFallback() {
        guard let url = IZURL.checkVerificationCodeEndpoint else {
            LoadingView.hide()
            return
        }
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: ["code": activatingCode], encoding: JSONEncoding.default, headers: ["Content-Type": ContentType.json])
            .responseJSON { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }
                guard response.result.isSuccess else {
                    self.present(Helper.standardAlert(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage), animated: true)
                    return
                }
                let code = response.response?.statusCode ?? 0
                if code == 200 || code == 204 {
                    self.createdByPropertyManager = false
                    self.preRegisteredAccessToken = nil
                    self.showStep(.userData)
                } else {
                    let msg = (response.result.value.flatMap { JSON($0)["message"].string }) ?? Constants.defaultErrorMessage
                    self.present(Helper.standardAlert(msg), animated: true)
                }
            }
    }

    private func applyPreRegisteredProfileIfPresent(_ json: JSON?) {
        createdByPropertyManager = false
        preRegisteredAccessToken = nil
        firstNameField.isEnabled = true
        surnameField.isEnabled = true
        emailField.isEnabled = true
        userLoginField.isEnabled = true

        guard let data = json, data != .null else { return }
        let token = data["access_token"].string ?? data["accessToken"].string ?? ""
        let login = data["login"].string ?? data["userName"].string ?? ""
        guard !token.isEmpty || !login.isEmpty else { return }

        createdByPropertyManager = !token.isEmpty
        preRegisteredAccessToken = token.isEmpty ? nil : token

        if let name = data["name"].string, !name.isEmpty { firstNameField.text = name }
        if let surname = data["lastname"].string ?? data["surname"].string, !surname.isEmpty { surnameField.text = surname }
        if let mail = data["email"].string, !mail.isEmpty { emailField.text = mail }
        if !login.isEmpty { userLoginField.text = login }

        let accRaw = data["accountType"].stringValue
        if let acc = AccountType(rawValue: accRaw) {
            selectedAccountType = acc
            if let match = accountTypes.first(where: { $0.id == acc.rawValue }) {
                accountTypeButton.setTitle(match.name, for: .normal)
                accountTypeButton.setTitleColor(ServiceTheme.androidText1, for: .normal)
            }
        }

        if createdByPropertyManager {
            firstNameField.isEnabled = false
            surnameField.isEnabled = false
            emailField.isEnabled = false
            userLoginField.isEnabled = false
        }
    }

    // MARK: - Step 2: register_user_data.xml

    private func buildUserDataPage() {
        let stack = makeScrollStack(in: userScroll)
        addHeader(
            to: stack,
            title: ServiceAppI18n.tr("reg_form_title"),
            subtitle: ServiceAppI18n.tr("reg_form_subtitle")
        )

        stack.addArrangedSubview(makeOutlinedDropdown(
            accountTypeButton,
            placeholder: ServiceAppI18n.tr("reg_account_type"),
            action: #selector(accountTypeDropdownTapped)
        ))
        accountTypeDropDown.anchorView = accountTypeButton
        accountTypeDropDown.selectionAction = { [weak self] index, _ in
            guard let self = self, index < self.accountTypes.count else { return }
            let item = self.accountTypes[index]
            self.accountTypeButton.setTitle(item.name, for: .normal)
            self.accountTypeButton.setTitleColor(ServiceTheme.androidText1, for: .normal)
            self.selectedAccountType = AccountType(rawValue: item.id)
        }

        stack.addArrangedSubview(makeOutlinedField(firstNameField, placeholder: ServiceAppI18n.tr("reg_first_name")))
        stack.addArrangedSubview(makeOutlinedField(surnameField, placeholder: ServiceAppI18n.tr("reg_surname")))
        emailField.autocapitalizationType = .none
        stack.addArrangedSubview(makeOutlinedField(emailField, placeholder: "E-mail", keyboard: .emailAddress))
        userLoginField.autocapitalizationType = .none
        stack.addArrangedSubview(makeOutlinedField(userLoginField, placeholder: "Login"))

        let eyeCfg = UIImage.SymbolConfiguration(pointSize: 16, weight: .medium)
        userPasswordEye.setImage(UIImage(systemName: "eye.slash", withConfiguration: eyeCfg), for: .normal)
        userPasswordEye.tintColor = ServiceTheme.androidSky
        userPasswordEye.addTarget(self, action: #selector(toggleUserPassword), for: .touchUpInside)
        stack.addArrangedSubview(makeOutlinedField(userPasswordField, placeholder: ServiceAppI18n.tr("password_hint"), isSecure: true, trailingView: userPasswordEye))

        // Friend notification checkboxes (exact register_user_data.xml)
        let friendTitle = UILabel()
        friendTitle.text = ServiceAppI18n.tr("reg_inform_friend")
        friendTitle.font = ServiceTheme.regularFont(14)
        friendTitle.textColor = ServiceTheme.androidText1
        friendTitle.textAlignment = .center
        stack.addArrangedSubview(friendTitle)

        styleCheckbox(cbSmsButton, checked: false, title: ServiceAppI18n.tr("reg_by_sms"))
        cbSmsButton.addTarget(self, action: #selector(toggleInformSms), for: .touchUpInside)
        styleCheckbox(cbEmailButton, checked: false, title: ServiceAppI18n.tr("reg_by_email"))
        cbEmailButton.addTarget(self, action: #selector(toggleInformEmail), for: .touchUpInside)

        let cbRow = UIStackView(arrangedSubviews: [cbSmsButton, cbEmailButton])
        cbRow.axis = .horizontal
        cbRow.distribution = .fillEqually
        cbRow.spacing = 12
        stack.addArrangedSubview(cbRow)

        let nextBtn = ServiceTheme.makeAndroidSolidBlueButton(
            title: ServiceAppI18n.tr("reg_next"),
            target: self,
            action: #selector(userDataNextTapped)
        )
        stack.addArrangedSubview(nextBtn)
    }

    @objc private func accountTypeDropdownTapped() {
        if accountTypes.isEmpty { loadAccountTypes() }
        accountTypeDropDown.show()
    }

    @objc private func toggleUserPassword() {
        userPasswordField.isSecureTextEntry.toggle()
        let name = userPasswordField.isSecureTextEntry ? "eye.slash" : "eye"
        let cfg = UIImage.SymbolConfiguration(pointSize: 16, weight: .medium)
        userPasswordEye.setImage(UIImage(systemName: name, withConfiguration: cfg), for: .normal)
    }

    @objc private func toggleInformSms() {
        informBySms.toggle()
        if informBySms {
            informByEmail = false
            styleCheckbox(cbEmailButton, checked: false, title: ServiceAppI18n.tr("reg_by_email"))
        }
        styleCheckbox(cbSmsButton, checked: informBySms, title: ServiceAppI18n.tr("reg_by_sms"))
    }

    @objc private func toggleInformEmail() {
        informByEmail.toggle()
        if informByEmail {
            informBySms = false
            styleCheckbox(cbSmsButton, checked: false, title: ServiceAppI18n.tr("reg_by_sms"))
        }
        styleCheckbox(cbEmailButton, checked: informByEmail, title: ServiceAppI18n.tr("reg_by_email"))
    }

    @objc private func userDataNextTapped() {
        view.endEditing(true)
        guard let accType = selectedAccountType else {
            present(Helper.standardAlert(NSLocalizedString("Wybierz typ konta.", comment: "")), animated: true)
            return
        }
        let first = Helper.trim(firstNameField.text)
        let last = Helper.trim(surnameField.text)
        let mail = Helper.trim(emailField.text)
        let login = Helper.trim(userLoginField.text)
        let pass = userPasswordField.text ?? ""

        if first.isEmpty || last.isEmpty {
            present(Helper.standardAlert(NSLocalizedString("Podaj imię i nazwisko.", comment: "")), animated: true)
            return
        }
        if !mail.contains("@") || !mail.contains(".") {
            present(Helper.standardAlert(NSLocalizedString("Podaj poprawny adres e-mail.", comment: "")), animated: true)
            return
        }
        if login.count < Constants.MinLoginLength || login.count > Constants.MaxLoginLength {
            present(Helper.standardAlert(String(format: ServiceAppI18n.tr("reg_login_length"), Constants.MinLoginLength, Constants.MaxLoginLength)), animated: true)
            return
        }
        if pass.count < 6 {
            present(Helper.standardAlert(NSLocalizedString("Hasło powinno mieć minimum 6 znaków.", comment: "")), animated: true)
            return
        }

        // 1:1 Android UserDataView: if pre-created by PropertyManager, update password with pre-issued token
        if createdByPropertyManager, let preToken = preRegisteredAccessToken, let pwdUrl = IZURL.changePasswordEndPoint {
            LoadingView.cover()
            let headers: HTTPHeaders = [
                "Content-Type": ContentType.json,
                "Authorization": "\(Constants.TokenPrefix) \(preToken)"
            ]
            AlamofireSessionManager.sharedInstance
                .request(pwdUrl, method: .post, parameters: ["oldPassword": "", "newPassword": pass], encoding: JSONEncoding.default, headers: headers)
                .responseJSON { [weak self] response in
                    LoadingView.hide()
                    guard let self = self else { return }
                    let status = response.response?.statusCode ?? 0
                    guard response.result.isSuccess, (status == 200 || status == 204) else {
                        let msg = (response.result.value.flatMap { JSON($0)["message"].string }) ?? Constants.defaultErrorMessage
                        self.present(Helper.standardAlert(msg), animated: true)
                        return
                    }
                    if accType == .ServiceProvider {
                        self.showStep(.companyData)
                    } else {
                        Helper.saveToken(preToken)
                        Helper.saveAccountTypeId(accType.rawValue)
                        AppDelegate.getAppDelegate().syncPushTokenWithBackendIfLoggedIn()
                        WhatsAppInviteCampaign.shared.onSessionStart()
                        self.proceedAfterSuccessfulRegistration()
                    }
                }
            return
        }

        // Validate unique login first (1:1 Register/GetLoginExists)
        guard let checkUrl = IZURL.loginExistsEndpoint else { return }
        LoadingView.cover()
        AlamofireSessionManager.sharedInstance
            .request(checkUrl, method: .post, parameters: ["login": login, "email": mail], encoding: JSONEncoding.default, headers: ["Content-Type": ContentType.json])
            .responseJSON { [weak self] response in
                guard let self = self else { return }
                let code = response.response?.statusCode ?? 0
                guard response.result.isSuccess, (code == 200 || code == 204) else {
                    LoadingView.hide()
                    let msg = (response.result.value.flatMap { JSON($0)["message"].string }) ?? Constants.defaultErrorMessage
                    self.present(Helper.standardAlert(msg), animated: true)
                    return
                }

                if accType == .ServiceProvider {
                    LoadingView.hide()
                    self.showStep(.companyData)
                } else {
                    self.registerCustomer(first: first, last: last, mail: mail, login: login, pass: pass)
                }
            }
    }

    private func registerCustomer(first: String, last: String, mail: String, login: String, pass: String) {
        guard let url = IZURL.registerCustomerEndpoint else {
            LoadingView.hide()
            return
        }
        var params: Parameters = [
            "phone": wholePhoneNumber,
            "password": pass,
            "code": activatingCode,
            "login": login,
            "name": first,
            "surname": last,
            "street": "",
            "number": "",
            "postalCode": "",
            "city": "",
            "email": mail,
            "accountType": AccountType.Customer.rawValue
        ]
        if let loc = currentLocation {
            params["lat"] = loc.coordinate.latitude
            params["lng"] = loc.coordinate.longitude
        }

        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: params, encoding: JSONEncoding.default, headers: ["Content-Type": ContentType.json])
            .responseJSON { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }
                let code = response.response?.statusCode ?? 0
                if response.result.isSuccess && (code == 200 || code == 204) {
                    if let raw = response.result.value {
                        let token = JSON(raw)["access_token"].stringValue
                        if !token.isEmpty { Helper.saveToken(token) }
                    }
                    Helper.saveAccountTypeId(AccountType.Customer.rawValue)
                    AppDelegate.getAppDelegate().syncPushTokenWithBackendIfLoggedIn()
                    WhatsAppInviteCampaign.shared.onSessionStart()
                    self.proceedAfterSuccessfulRegistration()
                } else {
                    let msg = (response.result.value.flatMap { JSON($0)["message"].string }) ?? Constants.defaultErrorMessage
                    self.present(Helper.standardAlert(msg), animated: true)
                }
            }
    }

    // MARK: - Step 3: register_company_data.xml

    private func buildCompanyDataPage() {
        let stack = makeScrollStack(in: companyScroll)
        addHeader(
            to: stack,
            title: ServiceAppI18n.tr("reg_provider_title"),
            subtitle: ServiceAppI18n.tr("reg_form_subtitle")
        )

        stack.addArrangedSubview(makeOutlinedField(companyNameField, placeholder: ServiceAppI18n.tr("reg_company_name")))

        // Row: Street + Flat
        let row1 = UIStackView(arrangedSubviews: [
            makeOutlinedField(streetField, placeholder: ServiceAppI18n.tr("reg_street")),
            makeOutlinedField(flatField, placeholder: ServiceAppI18n.tr("reg_flat"))
        ])
        row1.axis = .horizontal
        row1.distribution = .fillEqually
        row1.spacing = 8
        stack.addArrangedSubview(row1)

        // Row: Postal + City
        let row2 = UIStackView(arrangedSubviews: [
            makeOutlinedField(postalField, placeholder: ServiceAppI18n.tr("reg_postal")),
            makeOutlinedField(cityField, placeholder: ServiceAppI18n.tr("reg_city"))
        ])
        row2.axis = .horizontal
        row2.distribution = .fillEqually
        row2.spacing = 8
        stack.addArrangedSubview(row2)

        stack.addArrangedSubview(makeOutlinedField(nipField, placeholder: ServiceAppI18n.tr("reg_nip")))
        companyEmailField.autocapitalizationType = .none
        stack.addArrangedSubview(makeOutlinedField(companyEmailField, placeholder: ServiceAppI18n.tr("reg_company_email"), keyboard: .emailAddress))

        // Service Area Dropdown
        stack.addArrangedSubview(makeOutlinedDropdown(
            rangeButton,
            placeholder: ServiceAppI18n.tr("reg_service_area"),
            action: #selector(rangeDropdownTapped)
        ))
        rangeDropDown.anchorView = rangeButton
        rangeDropDown.selectionAction = { [weak self] index, _ in
            guard let self = self, index < self.distances.count else { return }
            let d = self.distances[index]
            self.selectedDistance = d
            self.rangeButton.setTitle(d.name, for: .normal)
            self.rangeButton.setTitleColor(ServiceTheme.androidText1, for: .normal)
        }

        // Choose Services button (matches tlCompanyServices + bg_sms_code)
        servicesSelectButton.backgroundColor = ServiceTheme.androidInputBg
        servicesSelectButton.layer.cornerRadius = 10
        servicesSelectButton.layer.borderWidth = 1.2
        servicesSelectButton.layer.borderColor = ServiceTheme.androidMain.withAlphaComponent(0.45).cgColor
        servicesSelectButton.setTitle(ServiceAppI18n.tr("reg_choose_services"), for: .normal)
        servicesSelectButton.setTitleColor(ServiceTheme.androidText1, for: .normal)
        servicesSelectButton.titleLabel?.font = ServiceTheme.mediumFont(15)
        servicesSelectButton.contentHorizontalAlignment = .left
        servicesSelectButton.contentEdgeInsets = UIEdgeInsets(top: 15, left: 16, bottom: 15, right: 36)
        servicesSelectButton.addTarget(self, action: #selector(openServicesPicker), for: .touchUpInside)
        servicesSelectButton.heightAnchor.constraint(equalToConstant: 52).isActive = true

        let chevron = UIImageView(image: UIImage(systemName: "chevron.right"))
        chevron.tintColor = ServiceTheme.androidMain
        chevron.isUserInteractionEnabled = false
        chevron.translatesAutoresizingMaskIntoConstraints = false
        servicesSelectButton.addSubview(chevron)
        NSLayoutConstraint.activate([
            chevron.trailingAnchor.constraint(equalTo: servicesSelectButton.trailingAnchor, constant: -14),
            chevron.centerYAnchor.constraint(equalTo: servicesSelectButton.centerYAnchor),
            chevron.widthAnchor.constraint(equalToConstant: 14),
            chevron.heightAnchor.constraint(equalToConstant: 14)
        ])
        stack.addArrangedSubview(servicesSelectButton)

        selectedServicesLabel.font = ServiceTheme.mediumFont(13)
        selectedServicesLabel.textColor = ServiceTheme.androidMain
        selectedServicesLabel.numberOfLines = 0
        selectedServicesLabel.isHidden = true
        stack.addArrangedSubview(selectedServicesLabel)

        // Company description text view
        let descCaption = UILabel()
        descCaption.text = ServiceAppI18n.tr("reg_company_desc")
        descCaption.font = ServiceTheme.mediumFont(12)
        descCaption.textColor = ServiceTheme.androidGrey1
        stack.addArrangedSubview(descCaption)

        companyDescTextView.backgroundColor = ServiceTheme.androidInputBg
        companyDescTextView.layer.cornerRadius = 10
        companyDescTextView.layer.borderWidth = 1
        companyDescTextView.layer.borderColor = ServiceTheme.androidStroke.cgColor
        companyDescTextView.font = ServiceTheme.regularFont(15)
        companyDescTextView.textColor = ServiceTheme.androidText1
        companyDescTextView.textContainerInset = UIEdgeInsets(top: 12, left: 10, bottom: 12, right: 10)
        companyDescTextView.heightAnchor.constraint(equalToConstant: 96).isActive = true
        stack.addArrangedSubview(companyDescTextView)

        let nextBtn = ServiceTheme.makeAndroidSolidBlueButton(
            title: ServiceAppI18n.tr("reg_next"),
            target: self,
            action: #selector(registerProviderTapped)
        )
        stack.addArrangedSubview(nextBtn)
    }

    @objc private func rangeDropdownTapped() {
        if distances.isEmpty { loadDistances() }
        rangeDropDown.show()
    }

    @objc private func openServicesPicker() {
        let picker = AndroidServicesSelectionViewController(allServices: allServices, selected: selectedServices) { [weak self] picked in
            guard let self = self else { return }
            self.selectedServices = picked
            if picked.isEmpty {
                self.selectedServicesLabel.isHidden = true
            } else {
                self.selectedServicesLabel.isHidden = false
                self.selectedServicesLabel.text = picked.map { "• \($0.name)" }.joined(separator: "   ")
            }
        }
        picker.modalPresentationStyle = .fullScreen
        present(picker, animated: true)
    }

    @objc private func registerProviderTapped() {
        view.endEditing(true)
        let cName = Helper.trim(companyNameField.text)
        let street = Helper.trim(streetField.text)
        let flat = Helper.trim(flatField.text)
        let postal = Helper.trim(postalField.text)
        let city = Helper.trim(cityField.text)
        let nip = Helper.trim(nipField.text)
        let cEmail = Helper.trim(companyEmailField.text)
        let desc = Helper.trim(companyDescTextView.text)

        guard !cName.isEmpty, !street.isEmpty, !city.isEmpty else {
            present(Helper.standardAlert(NSLocalizedString("Uzupełnij nazwę firmy oraz adres.", comment: "")), animated: true)
            return
        }
        guard let area = selectedDistance else {
            present(Helper.standardAlert(NSLocalizedString("Wybierz obszar działania.", comment: "")), animated: true)
            return
        }
        guard !selectedServices.isEmpty else {
            present(Helper.standardAlert(NSLocalizedString("Wybierz co najmniej jeden rodzaj usługi.", comment: "")), animated: true)
            return
        }
        guard let url = IZURL.registerServiceProviderEndpoint else { return }

        LoadingView.cover()
        let servicesIds = selectedServices.map { ["serviceId": $0.id] }
        let params: [String: Any] = [
            "Phone": wholePhoneNumber,
            "password": userPasswordField.text ?? "",
            "code": activatingCode,
            "login": Helper.trim(userLoginField.text),
            "name": Helper.trim(firstNameField.text),
            "surname": Helper.trim(surnameField.text),
            "street": street,
            "number": flat,
            "postalCode": postal,
            "city": city,
            "accountType": AccountType.ServiceProvider.rawValue,
            "companyName": cName,
            "companyNIP": nip,
            "email": cEmail.isEmpty ? Helper.trim(emailField.text) : cEmail,
            "companyDesc": desc,
            "companyBusinessArea": area.id,
            "providedServices": servicesIds
        ]
        let headers: HTTPHeaders = ["Content-Type": ContentType.json, "countryCode": Helper.countryCode]

        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: params, encoding: JSONEncoding.default, headers: headers)
            .responseJSON { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }
                let code = response.response?.statusCode ?? 0
                if response.result.isSuccess && (code == 200 || code == 204) {
                    if let raw = response.result.value {
                        let token = JSON(raw)["access_token"].stringValue
                        if !token.isEmpty { Helper.saveToken(token) }
                    }
                    Helper.saveAccountTypeId(AccountType.ServiceProvider.rawValue)
                    AppDelegate.getAppDelegate().syncPushTokenWithBackendIfLoggedIn()
                    WhatsAppInviteCampaign.shared.onSessionStart()
                    self.proceedAfterSuccessfulRegistration()
                } else {
                    let msg = (response.result.value.flatMap { JSON($0)["message"].string }) ?? Constants.defaultErrorMessage
                    self.present(Helper.standardAlert(msg), animated: true)
                }
            }
    }

    private func proceedAfterSuccessfulRegistration() {
        // 1:1 Android UserDataView + RegisterActivity: if user selected SMS or Email invite checkbox,
        // open the WebService contact picker directly (POST /api/Register/RequestContacts).
        if informBySms {
            presentInviteContacts(channel: .sms) { [weak self] in
                self?.finishRegistrationAndEnterApp()
            }
        } else if informByEmail {
            presentInviteContacts(channel: .email) { [weak self] in
                self?.finishRegistrationAndEnterApp()
            }
        } else {
            showStep(.friends)
        }
    }

    private func presentInviteContacts(channel: AndroidInviteFriendsViewController.Channel, onFinish: @escaping () -> Void) {
        let vc = AndroidInviteFriendsViewController(channel: channel, onFinish: onFinish)
        let nav = UINavigationController(rootViewController: vc)
        nav.modalPresentationStyle = .fullScreen
        present(nav, animated: true)
    }

    // MARK: - Step 4: register_friends.xml (WebService SMS/Email + WhatsApp Invite)

    private func buildFriendsPage() {
        friendsView.backgroundColor = .white
        let stack = UIStackView()
        stack.axis = .vertical
        stack.alignment = .fill
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        friendsView.addSubview(stack)

        let titleLbl = UILabel()
        titleLbl.text = ServiceAppI18n.tr("reg_friends_title")
        titleLbl.font = ServiceTheme.boldFont(22)
        titleLbl.textColor = ServiceTheme.androidText1
        titleLbl.textAlignment = .center
        titleLbl.numberOfLines = 0
        stack.addArrangedSubview(titleLbl)

        let sp = UIView()
        sp.heightAnchor.constraint(equalToConstant: 12).isActive = true
        stack.addArrangedSubview(sp)

        stack.addArrangedSubview(ServiceTheme.makeAndroidSolidBlueButton(
            title: ServiceAppI18n.tr("reg_friends_sms"),
            target: self,
            action: #selector(inviteFriendSmsTapped)
        ))
        stack.addArrangedSubview(ServiceTheme.makeAndroidSolidBlueButton(
            title: ServiceAppI18n.tr("reg_friends_email"),
            target: self,
            action: #selector(inviteFriendEmailTapped)
        ))
        let waBtn = ServiceTheme.makeAndroidWhatsAppButton(
            title: ServiceAppI18n.tr("whatsapp_invite_action"),
            height: 50
        )
        waBtn.addTarget(self, action: #selector(inviteFriendWhatsAppTapped), for: .touchUpInside)
        stack.addArrangedSubview(waBtn)

        stack.addArrangedSubview(ServiceTheme.makeAndroidOutlinedButton(
            title: ServiceAppI18n.tr("reg_friends_skip"),
            target: self,
            action: #selector(finishRegistrationAndEnterApp)
        ))

        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: friendsView.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: friendsView.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: friendsView.trailingAnchor, constant: -24)
        ])
    }

    @objc private func inviteFriendSmsTapped() {
        presentInviteContacts(channel: .sms) { [weak self] in
            self?.finishRegistrationAndEnterApp()
        }
    }

    @objc private func inviteFriendEmailTapped() {
        presentInviteContacts(channel: .email) { [weak self] in
            self?.finishRegistrationAndEnterApp()
        }
    }

    @objc private func inviteFriendWhatsAppTapped() {
        WhatsAppInviteCampaign.shared.shareViaWhatsApp(from: self) { [weak self] in
            self?.finishRegistrationAndEnterApp()
        }
    }

    @objc private func finishRegistrationAndEnterApp() {
        // Transition directly into main app reveal/tabBar controller
        let sb = UIStoryboard(name: "Main", bundle: nil)
        if let reveal = sb.instantiateViewController(withIdentifier: "SWRevealViewController") as? UIViewController {
            reveal.modalPresentationStyle = .fullScreen
            present(reveal, animated: true)
            return
        }
        dismiss(animated: true)
    }

    // MARK: - Dictionaries & Location

    private func loadCountries() {
        guard let url = IZURL.getCountriesEndpoint else { return }
        AlamofireSessionManager.sharedInstance.request(url, method: .get).responseJSON { [weak self] response in
            guard let self = self, response.result.isSuccess, let raw = response.result.value, let arr = JSON(raw).array else { return }
            self.countries = arr.map { item in
                let id = item["id"].stringValue
                let name = item["name"].stringValue
                let areaCode = item["areaCode"].stringValue
                let rawIso = item["isoCode"].string
                    ?? item["countryCode"].string
                    ?? item["iso"].string
                    ?? item["code"].string
                    ?? item["alpha2"].string
                let resolvedIso = CountryFlagHelper.isoCode(explicitIso: rawIso, name: name, areaCode: areaCode) ?? ""
                return (id: id, name: name, areaCode: areaCode, isoCode: resolvedIso)
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

            self.countryDropDown.dataSource = self.countries.map {
                CountryFlagHelper.displayTitle(name: $0.name, areaCode: $0.areaCode, explicitIso: $0.isoCode)
            }

            // Auto-select device region (falls back to Poland or first country)
            let region = Locale.current.regionCode?.uppercased() ?? "PL"
            let match = self.countries.first { !$0.isoCode.isEmpty && $0.isoCode.uppercased() == region }
                ?? self.countries.first { $0.areaCode == "+48" || $0.isoCode.uppercased() == "PL" }
                ?? self.countries.first
            if let m = match {
                self.selectedCountry = m
                self.countryButton.setTitle(
                    CountryFlagHelper.displayTitle(name: m.name, areaCode: m.areaCode, explicitIso: m.isoCode),
                    for: .normal
                )
                self.countryButton.setTitleColor(ServiceTheme.androidText1, for: .normal)
                self.prefixLabel.text = m.areaCode
            }
        }
    }

    private func loadAccountTypes() {
        guard let url = IZURL.getAccountTypeEndpoint else { return }
        AlamofireSessionManager.sharedInstance.request(url, method: .get).responseJSON { [weak self] response in
            guard let self = self, response.result.isSuccess, let raw = response.result.value, let arr = JSON(raw).array else { return }
            self.accountTypes = arr.map { ($0["id"].stringValue, $0["name"].stringValue) }
            self.accountTypeDropDown.dataSource = self.accountTypes.map { $0.name }
        }
    }

    private func loadDistances() {
        guard let url = IZURL.getDistanceAreaEndpoint else { return }
        AlamofireSessionManager.sharedInstance.request(url, method: .get).responseJSON { [weak self] response in
            guard let self = self, response.result.isSuccess, let raw = response.result.value, let arr = JSON(raw).array else { return }
            self.distances = arr.map { ($0["id"].stringValue, $0["name"].stringValue) }
            self.rangeDropDown.dataSource = self.distances.map { $0.name }
        }
    }

    private func loadServices() {
        guard let url = IZURL.getServicesEndpoint else { return }
        AlamofireSessionManager.sharedInstance.request(url, method: .get).responseJSON { [weak self] response in
            guard let self = self, response.result.isSuccess, let raw = response.result.value, let arr = JSON(raw).array else { return }
            self.allServices = arr.map { Service(id: $0["id"].stringValue, name: $0["name"].stringValue, groupName: $0["groupName"].stringValue) }
        }
    }

    private func startLocationIfAuthorized() {
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        let status = locationManager.authorizationStatus
        if status == .authorizedWhenInUse || status == .authorizedAlways {
            locationManager.requestLocation()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        currentLocation = loc
        geocoder.reverseGeocodeLocation(loc) { [weak self] placemarks, _ in
            guard let self = self, let pm = placemarks?.first else { return }
            DispatchQueue.main.async {
                if (self.streetField.text ?? "").isEmpty { self.streetField.text = pm.thoroughfare }
                if (self.flatField.text ?? "").isEmpty { self.flatField.text = pm.subThoroughfare }
                if (self.postalField.text ?? "").isEmpty { self.postalField.text = pm.postalCode }
                if (self.cityField.text ?? "").isEmpty { self.cityField.text = pm.locality }
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}

extension RegisterStep1ViewController: UITextFieldDelegate {
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        if textField.tag >= 900 && textField.tag <= 905 {
            if string.isEmpty { return true }
            if string.count > 1 { return true } // Allow pasting full Twilio SMS or .oneTimeCode autofill
            return CharacterSet.alphanumerics.isSuperset(of: CharacterSet(charactersIn: string))
        }
        return true
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
}

// MARK: - 1:1 Android 1.4.50 activity_services_selection.xml (Searchable Multi-Select Services Picker)

final class AndroidServicesSelectionViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate {

    private let allServices: [Service]
    private var filtered: [Service]
    private var selectedIds: Set<String>
    private let onSave: ([Service]) -> Void

    private let searchField = UITextField()
    private let tableView = UITableView(frame: .zero, style: .plain)

    init(allServices: [Service], selected: [Service], onSave: @escaping ([Service]) -> Void) {
        self.allServices = allServices.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        self.filtered = self.allServices
        self.selectedIds = Set(selected.map { $0.id })
        self.onSave = onSave
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white

        let backBtn = UIButton(type: .system)
        let cfg = UIImage.SymbolConfiguration(pointSize: 20, weight: .semibold)
        backBtn.setImage(UIImage(systemName: "chevron.left", withConfiguration: cfg), for: .normal)
        backBtn.tintColor = ServiceTheme.androidText1
        backBtn.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        backBtn.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(backBtn)

        let titleLbl = UILabel()
        titleLbl.text = ServiceAppI18n.tr("reg_choose_services")
        titleLbl.font = ServiceTheme.boldFont(20)
        titleLbl.textColor = ServiceTheme.androidText1
        titleLbl.textAlignment = .center
        titleLbl.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(titleLbl)

        let searchBox = UIView()
        searchBox.backgroundColor = ServiceTheme.androidInputBg
        searchBox.layer.cornerRadius = 10
        searchBox.layer.borderWidth = 1
        searchBox.layer.borderColor = ServiceTheme.androidStroke.cgColor
        searchBox.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(searchBox)

        let mag = UIImageView(image: UIImage(systemName: "magnifyingglass"))
        mag.tintColor = ServiceTheme.androidGrey1
        mag.translatesAutoresizingMaskIntoConstraints = false
        searchBox.addSubview(mag)

        searchField.placeholder = ServiceAppI18n.tr("reg_search")
        searchField.font = ServiceTheme.regularFont(15)
        searchField.textColor = ServiceTheme.androidText1
        searchField.clearButtonMode = .whileEditing
        searchField.addTarget(self, action: #selector(searchChanged), for: .editingChanged)
        searchField.translatesAutoresizingMaskIntoConstraints = false
        searchBox.addSubview(searchField)

        tableView.dataSource = self
        tableView.delegate = self
        tableView.rowHeight = 50
        tableView.keyboardDismissMode = .onDrag
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)

        let saveBtn = ServiceTheme.makeAndroidSolidBlueButton(
            title: ServiceAppI18n.tr("reg_save"),
            target: self,
            action: #selector(saveTapped)
        )
        view.addSubview(saveBtn)

        NSLayoutConstraint.activate([
            backBtn.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            backBtn.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 10),
            backBtn.widthAnchor.constraint(equalToConstant: 40),
            backBtn.heightAnchor.constraint(equalToConstant: 40),

            titleLbl.centerYAnchor.constraint(equalTo: backBtn.centerYAnchor),
            titleLbl.leadingAnchor.constraint(equalTo: backBtn.trailingAnchor, constant: 6),
            titleLbl.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -50),

            searchBox.topAnchor.constraint(equalTo: backBtn.bottomAnchor, constant: 10),
            searchBox.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 14),
            searchBox.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -14),
            searchBox.heightAnchor.constraint(equalToConstant: 48),

            mag.leadingAnchor.constraint(equalTo: searchBox.leadingAnchor, constant: 12),
            mag.centerYAnchor.constraint(equalTo: searchBox.centerYAnchor),
            mag.widthAnchor.constraint(equalToConstant: 18),
            mag.heightAnchor.constraint(equalToConstant: 18),

            searchField.leadingAnchor.constraint(equalTo: mag.trailingAnchor, constant: 10),
            searchField.trailingAnchor.constraint(equalTo: searchBox.trailingAnchor, constant: -10),
            searchField.topAnchor.constraint(equalTo: searchBox.topAnchor),
            searchField.bottomAnchor.constraint(equalTo: searchBox.bottomAnchor),

            saveBtn.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 14),
            saveBtn.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -14),
            saveBtn.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12),

            tableView.topAnchor.constraint(equalTo: searchBox.bottomAnchor, constant: 8),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 14),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -14),
            tableView.bottomAnchor.constraint(equalTo: saveBtn.topAnchor, constant: -10)
        ])
    }

    @objc private func searchChanged() {
        let q = (searchField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if q.isEmpty {
            filtered = allServices
        } else {
            filtered = allServices.filter {
                $0.name.lowercased().contains(q) || $0.groupName.lowercased().contains(q)
            }
        }
        tableView.reloadData()
    }

    @objc private func closeTapped() { dismiss(animated: true) }

    @objc private func saveTapped() {
        let picked = allServices.filter { selectedIds.contains($0.id) }
        dismiss(animated: true) { self.onSave(picked) }
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { filtered.count }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "svcCell") ?? UITableViewCell(style: .subtitle, reuseIdentifier: "svcCell")
        let item = filtered[indexPath.row]
        cell.textLabel?.text = item.name
        cell.textLabel?.font = ServiceTheme.mediumFont(15)
        cell.textLabel?.textColor = ServiceTheme.androidText1
        cell.detailTextLabel?.text = item.groupName
        cell.detailTextLabel?.font = ServiceTheme.regularFont(12)
        cell.detailTextLabel?.textColor = ServiceTheme.androidGrey1
        cell.accessoryType = selectedIds.contains(item.id) ? .checkmark : .none
        cell.tintColor = ServiceTheme.androidMain
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let id = filtered[indexPath.row].id
        if selectedIds.contains(id) {
            selectedIds.remove(id)
        } else {
            selectedIds.insert(id)
        }
        tableView.reloadRows(at: [indexPath], with: .automatic)
    }
}
