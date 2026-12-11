//
//  LogInViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 activity_login.xml + Native Sign in with Apple)
//

import UIKit
import AuthenticationServices
import Alamofire
import SwiftyJSON

class LogInViewController: UIViewController {

    var user: User?

    // Keep legacy storyboard IBOutlets connected (hidden while rendering Android 1.4.50 UI)
    @IBOutlet private weak var navigationBar: UINavigationBar!
    @IBOutlet private weak var loginField: UITextField!
    @IBOutlet private weak var passwordField: UITextField!
    @IBOutlet private weak var logInButton: UIButton!

    private var legacyForgotButton: UIButton?
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private let modernLoginField = UITextField()
    private let modernPasswordField = UITextField()
    private let modernLoginButton = UIButton(type: .system)
    private let loginGradient = CAGradientLayer()
    private let appleSignInButton = ASAuthorizationAppleIDButton(authorizationButtonType: .signIn, authorizationButtonStyle: .black)
    private lazy var appleSignIn = AppleIDSignInCoordinator(presenter: self)
    private let appleDividerRow = UIStackView()
    private let passwordToggleButton = UIButton(type: .system)

    private var lastMetrics: ResponsiveMetrics?
    private var stackLeadingConstraint: NSLayoutConstraint?
    private var stackTrailingConstraint: NSLayoutConstraint?
    private var stackWidthConstraint: NSLayoutConstraint?
    private var loginButtonHeightConstraint: NSLayoutConstraint?
    private var appleButtonHeightConstraint: NSLayoutConstraint?
    private var inputHeightConstraints: [NSLayoutConstraint] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        hideKeyboardWhenTappedAround()

        for sub in view.subviews {
            if let btn = sub as? UIButton, btn !== logInButton {
                legacyForgotButton = btn
            }
            sub.isHidden = true
        }

        setupAndroidLoginUI()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        modernPasswordField.text = ""
        passwordField?.text = ""

        // Sign in with Apple is offered only after an account was created or opened with Apple ID on this device.
        appleDividerRow.isHidden = !AppleIDAccount.isLinked
        appleSignInButton.isHidden = !AppleIDAccount.isLinked
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let m = ResponsiveMetrics.forView(view)
        if m != lastMetrics {
            lastMetrics = m
            stackLeadingConstraint?.constant = m.wideHorizontalMargin
            stackTrailingConstraint?.constant = -m.wideHorizontalMargin
            stackWidthConstraint?.constant = -2 * m.wideHorizontalMargin
            loginButtonHeightConstraint?.constant = m.primaryButtonHeight
            appleButtonHeightConstraint?.constant = m.primaryButtonHeight
            modernLoginButton.layer.cornerRadius = m.buttonCornerRadius
            appleSignInButton.cornerRadius = m.buttonCornerRadius
            modernLoginButton.titleLabel?.font = ServiceTheme.boldFont(m.fontSize(16))
            for hc in inputHeightConstraints {
                hc.constant = m.inputHeight
            }
        }
        loginGradient.frame = modernLoginButton.bounds
    }

    private func setupAndroidLoginUI() {
        let m = ResponsiveMetrics.forView(view)
        view.backgroundColor = ServiceTheme.m3Surface

        let backBtn = UIButton(type: .system)
        let backConfig = UIImage.SymbolConfiguration(pointSize: 20, weight: .semibold)
        backBtn.setImage(UIImage(systemName: "chevron.left", withConfiguration: backConfig), for: .normal)
        backBtn.tintColor = ServiceTheme.androidText1
        backBtn.addTarget(self, action: #selector(handleBack), for: .touchUpInside)
        backBtn.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(backBtn)

        scrollView.alwaysBounceVertical = true
        scrollView.keyboardDismissMode = .interactive
        scrollView.delaysContentTouches = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        contentStack.axis = .vertical
        contentStack.alignment = .fill
        contentStack.spacing = m.itemSpacing + 2
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)

        let sLead = contentStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: m.wideHorizontalMargin)
        let sTrail = contentStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -m.wideHorizontalMargin)
        let sWidth = contentStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -2 * m.wideHorizontalMargin)
        stackLeadingConstraint = sLead
        stackTrailingConstraint = sTrail
        stackWidthConstraint = sWidth

        NSLayoutConstraint.activate([
            backBtn.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            backBtn.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            backBtn.widthAnchor.constraint(equalToConstant: 44),
            backBtn.heightAnchor.constraint(equalToConstant: 44),

            scrollView.topAnchor.constraint(equalTo: backBtn.bottomAnchor, constant: 4),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 8),
            sLead,
            sTrail,
            sWidth,
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24)
        ])

        // Centered Hexagon "S" logo (@drawable/hexagon)
        let logoWrap = UIView()
        let logoView = ServiceAppLogoBadgeView()
        logoView.translatesAutoresizingMaskIntoConstraints = false
        logoWrap.addSubview(logoView)
        NSLayoutConstraint.activate([
            logoView.topAnchor.constraint(equalTo: logoWrap.topAnchor, constant: 8),
            logoView.bottomAnchor.constraint(equalTo: logoWrap.bottomAnchor, constant: -8),
            logoView.centerXAnchor.constraint(equalTo: logoWrap.centerXAnchor),
            logoView.widthAnchor.constraint(equalToConstant: 80),
            logoView.heightAnchor.constraint(equalToConstant: 80)
        ])
        contentStack.addArrangedSubview(logoWrap)

        // Exact activity_login.xml Title (24sp bold) + Subtitle (14sp)
        let titleLbl = UILabel()
        titleLbl.text = ServiceAppI18n.tr("login_header")
        titleLbl.font = ServiceTheme.boldFont(24)
        titleLbl.textColor = ServiceTheme.androidText1
        titleLbl.textAlignment = .center
        contentStack.addArrangedSubview(titleLbl)

        let subtitleLbl = UILabel()
        subtitleLbl.text = ServiceAppI18n.tr("login_subtitle")
        subtitleLbl.font = ServiceTheme.regularFont(14)
        subtitleLbl.textColor = ServiceTheme.androidGrey1
        subtitleLbl.textAlignment = .center
        subtitleLbl.numberOfLines = 0
        contentStack.addArrangedSubview(subtitleLbl)

        let spacer = UIView()
        spacer.heightAnchor.constraint(equalToConstant: 14).isActive = true
        contentStack.addArrangedSubview(spacer)

        let loginBox = makeAndroidInputRow(
            iconName: "person.fill",
            placeholder: ServiceAppI18n.tr("login_hint"),
            textField: modernLoginField,
            isSecure: false
        )
        modernLoginField.autocapitalizationType = .none
        modernLoginField.autocorrectionType = .no
        modernLoginField.returnKeyType = .next
        modernLoginField.delegate = self
        contentStack.addArrangedSubview(loginBox)

        let passwordBox = makeAndroidInputRow(
            iconName: "lock.fill",
            placeholder: ServiceAppI18n.tr("password_hint"),
            textField: modernPasswordField,
            isSecure: true
        )
        modernPasswordField.returnKeyType = .done
        modernPasswordField.delegate = self
        contentStack.addArrangedSubview(passwordBox)

        // "Nie pamiętasz hasła?" (#3F9CFF)
        let forgotBtn = UIButton(type: .system)
        forgotBtn.setTitle(ServiceAppI18n.tr("forgot_password_q"), for: .normal)
        forgotBtn.setTitleColor(ServiceTheme.androidMain, for: .normal)
        forgotBtn.titleLabel?.font = ServiceTheme.mediumFont(14)
        forgotBtn.addTarget(self, action: #selector(handleForgotPassword), for: .touchUpInside)
        contentStack.addArrangedSubview(forgotBtn)

        // Primary full-width Login button (gradient #027FEE -> #2CC6F2)
        modernLoginButton.setTitle(ServiceAppI18n.tr("login_header"), for: .normal)
        modernLoginButton.setTitleColor(.white, for: .normal)
        modernLoginButton.titleLabel?.font = ServiceTheme.boldFont(16)
        modernLoginButton.layer.cornerRadius = m.buttonCornerRadius
        modernLoginButton.clipsToBounds = true
        loginGradient.colors = [ServiceTheme.androidLoginStart.cgColor, ServiceTheme.androidLoginEnd.cgColor]
        loginGradient.startPoint = CGPoint(x: 0, y: 0.5)
        loginGradient.endPoint = CGPoint(x: 1, y: 0.5)
        modernLoginButton.layer.insertSublayer(loginGradient, at: 0)
        let btnH = modernLoginButton.heightAnchor.constraint(equalToConstant: m.primaryButtonHeight)
        btnH.isActive = true
        loginButtonHeightConstraint = btnH
        modernLoginButton.addTarget(self, action: #selector(logIn(_:)), for: .touchUpInside)
        contentStack.addArrangedSubview(modernLoginButton)

        // Divider ("lub" / "or")
        appleDividerRow.axis = .horizontal
        appleDividerRow.alignment = .center
        appleDividerRow.spacing = 12
        let leftLine = UIView()
        leftLine.backgroundColor = ServiceTheme.androidLineColor
        leftLine.heightAnchor.constraint(equalToConstant: 1).isActive = true
        let rightLine = UIView()
        rightLine.backgroundColor = ServiceTheme.androidLineColor
        rightLine.heightAnchor.constraint(equalToConstant: 1).isActive = true
        let orLbl = UILabel()
        orLbl.text = ServiceAppI18n.tr("or_label")
        orLbl.font = ServiceTheme.mediumFont(13)
        orLbl.textColor = ServiceTheme.androidGrey1
        orLbl.setContentHuggingPriority(.required, for: .horizontal)
        appleDividerRow.addArrangedSubview(leftLine)
        appleDividerRow.addArrangedSubview(orLbl)
        appleDividerRow.addArrangedSubview(rightLine)
        leftLine.widthAnchor.constraint(equalTo: rightLine.widthAnchor).isActive = true
        contentStack.addArrangedSubview(appleDividerRow)

        // Official Apple Sign-In Button (ASAuthorizationAppleIDButton)
        appleSignInButton.cornerRadius = m.buttonCornerRadius
        appleSignInButton.translatesAutoresizingMaskIntoConstraints = false
        let appleH = appleSignInButton.heightAnchor.constraint(equalToConstant: m.primaryButtonHeight)
        appleH.isActive = true
        appleButtonHeightConstraint = appleH
        appleSignInButton.addTarget(self, action: #selector(handleAppleSignInTapped), for: .touchUpInside)
        contentStack.addArrangedSubview(appleSignInButton)

        // Bottom "Nie masz konta? Zarejestruj się"
        let footerSpacer = UIView()
        footerSpacer.heightAnchor.constraint(equalToConstant: 10).isActive = true
        contentStack.addArrangedSubview(footerSpacer)

        let signUpRow = UIStackView()
        signUpRow.axis = .horizontal
        signUpRow.alignment = .center
        signUpRow.distribution = .fill
        signUpRow.spacing = 6

        let dontHaveLbl = UILabel()
        dontHaveLbl.text = ServiceAppI18n.tr("dont_have_account")
        dontHaveLbl.font = ServiceTheme.regularFont(14)
        dontHaveLbl.textColor = ServiceTheme.androidGrey1

        let signUpBtn = UIButton(type: .system)
        signUpBtn.setTitle(ServiceAppI18n.tr("sign_up"), for: .normal)
        signUpBtn.setTitleColor(ServiceTheme.androidMain, for: .normal)
        signUpBtn.titleLabel?.font = ServiceTheme.boldFont(14)
        signUpBtn.addTarget(self, action: #selector(openRegisterFlow), for: .touchUpInside)

        let centerWrap = UIView()
        signUpRow.addArrangedSubview(dontHaveLbl)
        signUpRow.addArrangedSubview(signUpBtn)
        signUpRow.translatesAutoresizingMaskIntoConstraints = false
        centerWrap.addSubview(signUpRow)
        NSLayoutConstraint.activate([
            signUpRow.topAnchor.constraint(equalTo: centerWrap.topAnchor, constant: 6),
            signUpRow.bottomAnchor.constraint(equalTo: centerWrap.bottomAnchor, constant: -6),
            signUpRow.centerXAnchor.constraint(equalTo: centerWrap.centerXAnchor)
        ])
        contentStack.addArrangedSubview(centerWrap)
    }

    private func makeAndroidInputRow(iconName: String,
                                     placeholder: String,
                                     textField: UITextField,
                                     isSecure: Bool) -> UIView {
        let box = UIView()
        box.tag = 8801
        box.isUserInteractionEnabled = true
        box.backgroundColor = ServiceTheme.androidInputBg
        box.layer.cornerRadius = 10
        box.layer.borderWidth = 1
        box.layer.borderColor = ServiceTheme.androidStroke.cgColor
        let m = ResponsiveMetrics.forView(view)
        box.translatesAutoresizingMaskIntoConstraints = false
        let hc = box.heightAnchor.constraint(equalToConstant: m.inputHeight)
        hc.isActive = true
        inputHeightConstraints.append(hc)

        let tapAction = isSecure ? #selector(focusPasswordField) : #selector(focusLoginField)
        let boxTap = UITapGestureRecognizer(target: self, action: tapAction)
        boxTap.cancelsTouchesInView = false
        box.addGestureRecognizer(boxTap)

        let iconConfig = UIImage.SymbolConfiguration(pointSize: 17, weight: .medium)
        let iconView = UIImageView(image: UIImage(systemName: iconName, withConfiguration: iconConfig))
        iconView.tintColor = ServiceTheme.androidSky
        iconView.contentMode = .scaleAspectFit
        iconView.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(iconView)

        textField.placeholder = placeholder
        textField.font = ServiceTheme.regularFont(15)
        textField.textColor = ServiceTheme.m3OnSurface
        textField.isSecureTextEntry = isSecure
        textField.isUserInteractionEnabled = true
        textField.borderStyle = .none
        textField.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(textField)

        NSLayoutConstraint.activate([
            iconView.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 16),
            iconView.centerYAnchor.constraint(equalTo: box.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 22),
            iconView.heightAnchor.constraint(equalToConstant: 22),

            textField.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 12),
            textField.topAnchor.constraint(equalTo: box.topAnchor),
            textField.bottomAnchor.constraint(equalTo: box.bottomAnchor)
        ])

        if isSecure {
            let eyeConfig = UIImage.SymbolConfiguration(pointSize: 16, weight: .medium)
            passwordToggleButton.setImage(UIImage(systemName: "eye.slash", withConfiguration: eyeConfig), for: .normal)
            passwordToggleButton.tintColor = ServiceTheme.androidSky
            passwordToggleButton.addTarget(self, action: #selector(togglePasswordVisibility), for: .touchUpInside)
            passwordToggleButton.translatesAutoresizingMaskIntoConstraints = false
            box.addSubview(passwordToggleButton)

            NSLayoutConstraint.activate([
                passwordToggleButton.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -10),
                passwordToggleButton.centerYAnchor.constraint(equalTo: box.centerYAnchor),
                passwordToggleButton.widthAnchor.constraint(equalToConstant: 36),
                passwordToggleButton.heightAnchor.constraint(equalToConstant: 36),
                textField.trailingAnchor.constraint(equalTo: passwordToggleButton.leadingAnchor, constant: -6)
            ])
        } else {
            textField.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -16).isActive = true
        }

        return box
    }

    @objc private func focusLoginField() {
        modernLoginField.becomeFirstResponder()
    }

    @objc private func focusPasswordField() {
        modernPasswordField.becomeFirstResponder()
    }

    @objc private func togglePasswordVisibility() {
        modernPasswordField.isSecureTextEntry.toggle()
        let name = modernPasswordField.isSecureTextEntry ? "eye.slash" : "eye"
        let cfg = UIImage.SymbolConfiguration(pointSize: 16, weight: .medium)
        passwordToggleButton.setImage(UIImage(systemName: name, withConfiguration: cfg), for: .normal)
    }

    @objc private func handleBack() {
        if let nav = navigationController, nav.viewControllers.count > 1 {
            nav.popViewController(animated: true)
        } else {
            dismiss(animated: true)
        }
    }

    @objc private func handleForgotPassword() {
        legacyForgotButton?.sendActions(for: .touchUpInside)
    }

    @objc private func openRegisterFlow() {
        let regVC = RegisterStep1ViewController()
        let nav = UINavigationController(rootViewController: regVC)
        nav.modalPresentationStyle = .fullScreen
        present(nav, animated: true)
    }

    // MARK: - Sign in with Apple

    @objc private func handleAppleSignInTapped() {
        appleSignIn.start { [weak self] outcome in
            guard let self = self else { return }
            switch outcome {
            case .loggedIn:
                self.performSegue(withIdentifier: SegueIdentifier.Profile.rawValue, sender: self)
            case .registrationRequired(let profile):
                // No ServiceApp account for this Apple ID (any more): create one.
                ProfileFormViewController.presentAppleSignUp(profile, termsAccepted: false, from: self)
            case .failed(let message):
                self.present(Helper.standardAlert(message), animated: true)
            }
        }
    }

    // MARK: - Classic Login

    @IBAction func logIn(_ sender: AnyObject) {
        view.endEditing(true)
        let login = modernLoginField.text ?? loginField?.text ?? ""
        let password = modernPasswordField.text ?? passwordField?.text ?? ""
        guard let tokenUrl = IZURL.tokenEndpoint else { return }

        if Helper.trim(login).isEmpty || password.isEmpty {
            let alert = Helper.standardAlert(NSLocalizedString("Login lub hasło nie mogą być puste.", comment: ""))
            present(alert, animated: true, completion: nil)
            return
        }

        LoadingView.cover()

        let tokenParameters: Parameters = ["username": Helper.trim(login), "password": password]
        let tokenHeaders: HTTPHeaders = ["Content-Type": ContentType.json]

        AlamofireSessionManager.sharedInstance
            .request(tokenUrl, method: .post, parameters: tokenParameters, encoding: JSONEncoding.default, headers: tokenHeaders)
            .responseJSON { [weak self] response in
                guard let self = self else { return }

                if let statusCode = response.response?.statusCode,
                   let httpCode = HTTPStatusCode(rawValue: statusCode) {
                    switch httpCode {
                    case .ok:
                        if let data = response.result.value {
                            let jsonResponse = JSON(data)
                            if let access_token = jsonResponse["access_token"].string {
                                let accountTypeId = jsonResponse[Keychain.accountTypeId.rawValue].stringValue
                                Helper.saveToken(access_token)
                                Helper.saveAccountTypeId(accountTypeId)
                                AppDelegate.getAppDelegate().syncPushTokenWithBackendIfLoggedIn()
                                LoadingView.hide()
                                self.performSegue(withIdentifier: SegueIdentifier.Profile.rawValue, sender: self)
                                return
                            }
                        }
                        LoadingView.hide()
                    case .badRequest:
                        LoadingView.hide()
                        if let data = response.result.value {
                            let jsonResponse = JSON(data)
                            let errorMessage = jsonResponse["message"].string
                                ?? jsonResponse["error_description"].string
                                ?? Constants.defaultErrorMessage
                            let alert = Helper.standardAlert(errorMessage)
                            self.present(alert, animated: true, completion: nil)
                        }
                    default:
                        LoadingView.hide()
                        let alert = Helper.standardAlert(Constants.defaultErrorMessage)
                        self.present(alert, animated: true, completion: nil)
                    }
                } else {
                    LoadingView.hide()
                    let alert = Helper.standardAlert(response.result.error?.localizedDescription ?? TableViewMessage.NoInternetConnection)
                    self.present(alert, animated: true, completion: nil)
                }
            }
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        // Force edge-to-edge fullScreen on iOS 13+ (prevents floating .pageSheet card gap at top!)
        segue.destination.modalPresentationStyle = .fullScreen
        segue.destination.modalPresentationCapturesStatusBarAppearance = true
    }
}

extension LogInViewController: UITextFieldDelegate {
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        return range.location <= Constants.MaxLoginLength
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField === modernLoginField {
            modernPasswordField.becomeFirstResponder()
        } else {
            textField.resignFirstResponder()
            logIn(textField)
        }
        return true
    }
}
