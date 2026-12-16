//
//  WelcomeViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 activity_login_register.xml + LoginOrRegisterActivity)
//

import UIKit
import CoreLocation
import KeychainSwift
import Alamofire
import SwiftyJSON

class WelcomeViewController: UIViewController, CLLocationManagerDelegate {

    private let backgroundImageView = UIImageView()
    private let overlayView = UIView()
    private let logoView = WelcomeLogoView()
    private let logoTitleLabel = UILabel()
    private let scrollView = UIScrollView()
    private let contentView = UIView()

    // Exact Android 1.4.50 activity_login_register.xml views
    private let yourCityLabel = UILabel()
    private let allServicesLabel = UILabel()
    private let nearbyProvidersLabel = UILabel()
    private let locationStatusLabel = UILabel()
    private let loginButton = UIButton(type: .system)
    private let registerButton = UIButton(type: .system)
    private let loginGradient = CAGradientLayer()
    private let registerGradient = CAGradientLayer()

    private let locationManager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private var didResolveCity = false

    // Responsive layout constraints
    private var lastMetrics: ResponsiveMetrics?
    private var loginHeightConstraint: NSLayoutConstraint?
    private var registerMinHeightConstraint: NSLayoutConstraint?
    private var actionsLeadingConstraint: NSLayoutConstraint?
    private var actionsTrailingConstraint: NSLayoutConstraint?
    private var actionsBottomConstraint: NSLayoutConstraint?
    private var headingsLeadingConstraint: NSLayoutConstraint?
    private var headingsTrailingConstraint: NSLayoutConstraint?

    // Keep storyboard IBOutlets connected & hidden
    @IBOutlet private weak var logOnButton: UIButton! {
        didSet { logOnButton?.isHidden = true }
    }
    @IBOutlet private weak var registerButtonOld: UIButton! {
        didSet { registerButtonOld?.isHidden = true }
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.subviews.forEach { $0.isHidden = true }
        setupAndroid1450WelcomeDesign()
        setupLocationForNearbyCity()

        if let token = Helper.getToken(), !token.isEmpty {
            performLogin(token, false)
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        if !didResolveCity {
            requestNearbyCity(userInitiated: false)
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        navigationController?.setNavigationBarHidden(false, animated: animated)
        super.viewWillDisappear(animated)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let m = ResponsiveMetrics.forView(view)
        if m != lastMetrics {
            lastMetrics = m
            yourCityLabel.font = ServiceTheme.boldFont(m.fontSize(26))
            allServicesLabel.font = ServiceTheme.boldFont(m.fontSize(26))
            nearbyProvidersLabel.font = ServiceTheme.mediumFont(m.fontSize(15))
            locationStatusLabel.font = ServiceTheme.regularFont(m.fontSize(13))
            loginButton.titleLabel?.font = ServiceTheme.boldFont(m.fontSize(16))
            registerButton.titleLabel?.font = ServiceTheme.boldFont(m.fontSize(16))
            loginButton.layer.cornerRadius = m.buttonCornerRadius
            registerButton.layer.cornerRadius = m.buttonCornerRadius
            loginHeightConstraint?.constant = m.primaryButtonHeight
            registerMinHeightConstraint?.constant = m.primaryButtonHeight
            actionsLeadingConstraint?.constant = m.wideHorizontalMargin
            actionsTrailingConstraint?.constant = -m.wideHorizontalMargin
            actionsBottomConstraint?.constant = -(m.sectionSpacing + 14)
            headingsLeadingConstraint?.constant = m.wideHorizontalMargin
            headingsTrailingConstraint?.constant = -m.wideHorizontalMargin
        }
        loginGradient.frame = loginButton.bounds
        registerGradient.frame = registerButton.bounds
    }

    // MARK: - 1:1 Android 1.4.50 activity_login_register.xml Layout (Responsive)

    private func setupAndroid1450WelcomeDesign() {
        let m = ResponsiveMetrics.forView(view)
        view.backgroundColor = UIColor(red: 0/255.0, green: 23/255.0, blue: 54/255.0, alpha: 1.0)

        backgroundImageView.contentMode = .scaleAspectFill
        backgroundImageView.clipsToBounds = true
        backgroundImageView.image = UIImage(named: "start_image")
            ?? UIImage(named: "bgSTART_PAGE")
            ?? WelcomeBackground.image
        backgroundImageView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(backgroundImageView)

        overlayView.backgroundColor = UIColor(red: 0/255.0, green: 23/255.0, blue: 54/255.0, alpha: 0.25)
        overlayView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(overlayView)

        logoView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(logoView)
        logoTitleLabel.text = "ServiceApp"
        logoTitleLabel.font = ServiceTheme.boldFont(28)
        logoTitleLabel.textColor = .white
        logoTitleLabel.textAlignment = .center
        logoTitleLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(logoTitleLabel)
        NSLayoutConstraint.activate([
            logoView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 18),
            logoView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            logoView.widthAnchor.constraint(equalToConstant: 76),
            logoView.heightAnchor.constraint(equalToConstant: 68),
            logoTitleLabel.topAnchor.constraint(equalTo: logoView.bottomAnchor, constant: 10),
            logoTitleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor)
        ])

        scrollView.showsVerticalScrollIndicator = false
        scrollView.alwaysBounceVertical = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        contentView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentView)

        let headingsStack = UIStackView()
        headingsStack.axis = .vertical
        headingsStack.alignment = .fill
        headingsStack.spacing = 6
        headingsStack.translatesAutoresizingMaskIntoConstraints = false

        yourCityLabel.text = ServiceAppI18n.tr("splash_your_city")
        yourCityLabel.font = ServiceTheme.boldFont(m.fontSize(26))
        yourCityLabel.textColor = .white
        yourCityLabel.textAlignment = .center
        yourCityLabel.numberOfLines = 0
        yourCityLabel.layer.shadowColor = UIColor.black.cgColor
        yourCityLabel.layer.shadowOpacity = 0.35
        yourCityLabel.layer.shadowRadius = 4
        yourCityLabel.layer.shadowOffset = CGSize(width: 0, height: 1)

        allServicesLabel.text = ServiceAppI18n.tr("splash_all_services")
        allServicesLabel.font = ServiceTheme.boldFont(m.fontSize(26))
        allServicesLabel.textColor = .white
        allServicesLabel.textAlignment = .center
        allServicesLabel.numberOfLines = 0
        allServicesLabel.layer.shadowColor = UIColor.black.cgColor
        allServicesLabel.layer.shadowOpacity = 0.35
        allServicesLabel.layer.shadowRadius = 4
        allServicesLabel.layer.shadowOffset = CGSize(width: 0, height: 1)

        headingsStack.addArrangedSubview(yourCityLabel)
        headingsStack.addArrangedSubview(allServicesLabel)
        contentView.addSubview(headingsStack)

        let locationStack = UIStackView()
        locationStack.axis = .vertical
        locationStack.alignment = .fill
        locationStack.spacing = 6
        locationStack.translatesAutoresizingMaskIntoConstraints = false

        nearbyProvidersLabel.text = ServiceAppI18n.tr("splash_find_providers")
        nearbyProvidersLabel.font = ServiceTheme.mediumFont(m.fontSize(15))
        nearbyProvidersLabel.textColor = .white
        nearbyProvidersLabel.textAlignment = .center
        nearbyProvidersLabel.numberOfLines = 0
        nearbyProvidersLabel.layer.shadowColor = UIColor.black.cgColor
        nearbyProvidersLabel.layer.shadowOpacity = 0.3
        nearbyProvidersLabel.layer.shadowRadius = 3
        nearbyProvidersLabel.layer.shadowOffset = CGSize(width: 0, height: 1)

        locationStatusLabel.text = ServiceAppI18n.tr("splash_location_loading")
        locationStatusLabel.font = ServiceTheme.regularFont(m.fontSize(13))
        locationStatusLabel.textColor = UIColor.white.withAlphaComponent(0.92)
        locationStatusLabel.textAlignment = .center
        locationStatusLabel.numberOfLines = 0
        locationStatusLabel.isUserInteractionEnabled = true
        locationStatusLabel.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(locationStatusTapped)))

        locationStack.addArrangedSubview(nearbyProvidersLabel)
        locationStack.addArrangedSubview(locationStatusLabel)
        contentView.addSubview(locationStack)

        let actionsStack = UIStackView()
        actionsStack.axis = .vertical
        actionsStack.alignment = .fill
        actionsStack.spacing = m.itemSpacing + 2
        actionsStack.translatesAutoresizingMaskIntoConstraints = false

        loginButton.setTitle(ServiceAppI18n.tr("splash_login_in"), for: .normal)
        loginButton.setTitleColor(.white, for: .normal)
        loginButton.titleLabel?.font = ServiceTheme.boldFont(m.fontSize(16))
        loginButton.layer.cornerRadius = m.buttonCornerRadius
        loginButton.clipsToBounds = true
        loginGradient.colors = [ServiceTheme.androidLoginStart.cgColor, ServiceTheme.androidLoginEnd.cgColor]
        loginGradient.startPoint = CGPoint(x: 0, y: 0.5)
        loginGradient.endPoint = CGPoint(x: 1, y: 0.5)
        loginButton.layer.insertSublayer(loginGradient, at: 0)
        loginButton.addTarget(self, action: #selector(logOnTapped), for: .touchUpInside)
        let loginH = loginButton.heightAnchor.constraint(equalToConstant: m.primaryButtonHeight)
        loginH.isActive = true
        loginHeightConstraint = loginH

        registerButton.setTitle(ServiceAppI18n.tr("splash_register"), for: .normal)
        registerButton.setTitleColor(.white, for: .normal)
        registerButton.titleLabel?.font = ServiceTheme.boldFont(m.fontSize(16))
        registerButton.titleLabel?.numberOfLines = 2
        registerButton.titleLabel?.textAlignment = .center
        registerButton.contentEdgeInsets = UIEdgeInsets(top: 10, left: 12, bottom: 10, right: 12)
        registerButton.layer.cornerRadius = m.buttonCornerRadius
        registerButton.clipsToBounds = true
        registerGradient.colors = [ServiceTheme.androidRegisterStart.cgColor, ServiceTheme.androidRegisterEnd.cgColor]
        registerGradient.startPoint = CGPoint(x: 0, y: 0.5)
        registerGradient.endPoint = CGPoint(x: 1, y: 0.5)
        registerButton.layer.insertSublayer(registerGradient, at: 0)
        registerButton.addTarget(self, action: #selector(registerTapped), for: .touchUpInside)
        let regH = registerButton.heightAnchor.constraint(greaterThanOrEqualToConstant: m.primaryButtonHeight)
        regH.isActive = true
        registerMinHeightConstraint = regH

        actionsStack.addArrangedSubview(loginButton)
        actionsStack.addArrangedSubview(registerButton)
        contentView.addSubview(actionsStack)

        let topSpacer = UILayoutGuide()
        contentView.addLayoutGuide(topSpacer)

        let hLead = headingsStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: m.wideHorizontalMargin)
        let hTrail = headingsStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -m.wideHorizontalMargin)
        let aLead = actionsStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: m.wideHorizontalMargin)
        let aTrail = actionsStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -m.wideHorizontalMargin)
        let aBot = actionsStack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -(m.sectionSpacing + 14))
        headingsLeadingConstraint = hLead
        headingsTrailingConstraint = hTrail
        actionsLeadingConstraint = aLead
        actionsTrailingConstraint = aTrail
        actionsBottomConstraint = aBot

        NSLayoutConstraint.activate([
            backgroundImageView.topAnchor.constraint(equalTo: view.topAnchor),
            backgroundImageView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            backgroundImageView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            backgroundImageView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            overlayView.topAnchor.constraint(equalTo: view.topAnchor),
            overlayView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            overlayView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            overlayView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),

            contentView.topAnchor.constraint(equalTo: scrollView.topAnchor),
            contentView.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            contentView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            contentView.widthAnchor.constraint(equalTo: scrollView.widthAnchor),
            contentView.heightAnchor.constraint(greaterThanOrEqualTo: scrollView.heightAnchor),

            topSpacer.topAnchor.constraint(equalTo: contentView.topAnchor),
            topSpacer.heightAnchor.constraint(equalTo: contentView.heightAnchor, multiplier: 0.34),

            headingsStack.topAnchor.constraint(equalTo: topSpacer.bottomAnchor),
            hLead,
            hTrail,

            locationStack.topAnchor.constraint(equalTo: headingsStack.bottomAnchor, constant: m.sectionSpacing + 10),
            locationStack.leadingAnchor.constraint(equalTo: headingsStack.leadingAnchor),
            locationStack.trailingAnchor.constraint(equalTo: headingsStack.trailingAnchor),

            actionsStack.topAnchor.constraint(greaterThanOrEqualTo: locationStack.bottomAnchor, constant: m.sectionSpacing + 10),
            aLead,
            aTrail,
            aBot
        ])
    }

    // MARK: - Live Nearby City Detection (1:1 LoginOrRegisterActivity.fetchNearbyCity)

    private func setupLocationForNearbyCity() {
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    @objc private func locationStatusTapped() {
        let status = locationManager.authorizationStatus
        if status == .denied || status == .restricted {
            if let settingsUrl = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(settingsUrl)
            }
            return
        }
        requestNearbyCity(userInitiated: true)
    }

    private func requestNearbyCity(userInitiated: Bool) {
        let status = locationManager.authorizationStatus
        switch status {
        case .authorizedWhenInUse, .authorizedAlways:
            locationStatusLabel.isHidden = false
            locationStatusLabel.text = ServiceAppI18n.tr("splash_location_loading")
            locationManager.requestLocation()
        case .notDetermined:
            locationStatusLabel.isHidden = false
            locationStatusLabel.text = ServiceAppI18n.tr("splash_location_loading")
            locationManager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            locationStatusLabel.isHidden = false
            locationStatusLabel.text = ServiceAppI18n.tr("splash_location_permission")
        @unknown default:
            if userInitiated {
                locationStatusLabel.text = ServiceAppI18n.tr("splash_location_unavailable")
            }
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        if status == .authorizedWhenInUse || status == .authorizedAlways {
            manager.requestLocation()
        } else if status == .denied || status == .restricted {
            locationStatusLabel.isHidden = false
            locationStatusLabel.text = ServiceAppI18n.tr("splash_location_permission")
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        geocoder.cancelGeocode()
        geocoder.reverseGeocodeLocation(loc) { [weak self] placemarks, error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                let city = placemarks?.first?.locality
                    ?? placemarks?.first?.subAdministrativeArea
                    ?? placemarks?.first?.administrativeArea
                if let city = city, !city.trimmingCharacters(in: .whitespaces).isEmpty {
                    self.didResolveCity = true
                    self.nearbyProvidersLabel.text = String(format: ServiceAppI18n.tr("splash_find_providers_city"), city)
                    self.locationStatusLabel.isHidden = true
                } else {
                    self.locationStatusLabel.isHidden = false
                    self.locationStatusLabel.text = ServiceAppI18n.tr("splash_location_unavailable")
                }
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        DispatchQueue.main.async {
            if !self.didResolveCity {
                self.locationStatusLabel.isHidden = false
                self.locationStatusLabel.text = ServiceAppI18n.tr("splash_location_unavailable")
            }
        }
    }

    // MARK: - Actions & Auto-Login

    @objc private func logOnTapped() {
        logOn(loginButton)
    }

    @objc private func registerTapped() {
        performSegue(withIdentifier: SegueIdentifier.Register.rawValue, sender: self)
    }

    func performLogin(_ token: String, _ showLogin: Bool = true) {
        guard let url = IZURL.isTokenValidEndpoint else { return }
        LoadingView.cover()

        let headers: HTTPHeaders = ["Authorization": token, "Content-Type": ContentType.json]
        AlamofireSessionManager.sharedInstance.request(url, method: .get, headers: headers).responseJSON { [weak self] response in
            guard let self = self else { return }
            guard response.result.isSuccess else {
                LoadingView.hide()
                if showLogin {
                    self.performSegue(withIdentifier: SegueIdentifier.Login.rawValue, sender: self)
                }
                return
            }

            if let statusCode = response.response?.statusCode,
               let httpCode = HTTPStatusCode(rawValue: statusCode),
               (httpCode == .noContent || httpCode == .ok) {
                LoadingView.hide()
                self.performSegue(withIdentifier: SegueIdentifier.Profile.rawValue, sender: self)
            } else {
                LoadingView.hide()
                if showLogin {
                    self.performSegue(withIdentifier: SegueIdentifier.Login.rawValue, sender: self)
                }
            }
        }
    }

    @IBAction func logOn(_ sender: UIButton) {
        if let token = Helper.getToken(), !token.isEmpty {
            performLogin(token, true)
        } else {
            performSegue(withIdentifier: SegueIdentifier.Login.rawValue, sender: self)
        }
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        // Force edge-to-edge fullScreen on iOS 13+ (prevents floating .pageSheet card gap at top!)
        segue.destination.modalPresentationStyle = .fullScreen
        segue.destination.modalPresentationCapturesStatusBarAppearance = true
    }
}


/// Hexagon logo drawn to match the welcome screenshot (no logo asset in repo).
private final class WelcomeLogoView: UIView {
    override init(frame: CGRect) { super.init(frame: frame); backgroundColor = .clear }
    required init?(coder: NSCoder) { super.init(coder: coder); backgroundColor = .clear }
    override func draw(_ rect: CGRect) {
        let inset = rect.insetBy(dx: 7, dy: 7)
        let path = UIBezierPath()
        for i in 0..<6 {
            let angle = CGFloat(i) * .pi / 3
            let point = CGPoint(x: inset.midX + inset.width / 2 * cos(angle),
                                y: inset.midY + inset.height / 2 * sin(angle))
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.close()
        path.lineWidth = 11
        path.lineJoinStyle = .round
        DK.blue.setStroke()
        path.stroke()
    }
}

/// Clean Ponte Estaiada night background reconstructed from Pawel's screenshot
/// with all UI removed. Stored as a bundle resource (start_image.b64), not in
/// Swift source: 4,130 concatenated base64 chunks made SwiftEmitModule stall
/// for ~1.5h and fail build 173 with no source error. Replace with
/// Assets.xcassets/start_image when a binary upload route is available;
/// UIImage(named: "start_image") above already takes precedence.
private enum WelcomeBackground {
    static let image: UIImage? = {
        guard let url = Bundle.main.url(forResource: "start_image", withExtension: "b64"),
              let encoded = try? String(contentsOf: url, encoding: .utf8),
              let data = Data(base64Encoded: encoded, options: .ignoreUnknownCharacters) else {
            return nil
        }
        return UIImage(data: data)
    }()
}
