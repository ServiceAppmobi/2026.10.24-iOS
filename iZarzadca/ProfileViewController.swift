//
//  ProfileViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android Material 3 ProfileScreen.kt Parity)
//

import UIKit
import KeychainSwift
import Alamofire
import SwiftyJSON
import Contacts

class ProfileViewController: UIViewController, UIImagePickerControllerDelegate, UINavigationControllerDelegate {

    @IBOutlet private weak var rightMenuButton: UIBarButtonItem!

    var userData: User?

    private let scrollView = UIScrollView()
    private let refreshControl = UIRefreshControl()
    private let contentStack = UIStackView()
    private var paymentFeeLabel: UILabel?
    private weak var avatarImageView: UIImageView?
    private weak var avatarInitialsLabel: UILabel?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = DK.surface
        title = NSLocalizedString("Profil", comment: "")

        NotificationCenter.default.addObserver(self, selector: #selector(loadUserData), name: UIApplication.willEnterForegroundNotification, object: nil)
        Helper.AssignRevealMenuButton(self, menuButton: rightMenuButton, buttonBlueColor: true, leadingSlotTaken: true)

        setupScrollContainer()
        registerOrUpdateDevice()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        if tabBarController == nil {
            navigationItem.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: self, action: #selector(backToServicesTabs))
        }
    }

    @objc private func backToServicesTabs() {
        if let reveal = revealViewController(), let tabs = ViewControllerTabs.activeTabBar {
            reveal.pushFrontViewController(tabs, animated: true)
        } else if let reveal = revealViewController(),
                  let tabs = storyboard?.instantiateViewController(withIdentifier: "tabBarController") {
            reveal.pushFrontViewController(tabs, animated: true)
        } else {
            dismiss(animated: true)
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        checkIfCommunityMember()
        loadUserData()
    }

    private func setupScrollContainer() {
        scrollView.backgroundColor = DK.surface
        scrollView.alwaysBounceVertical = true
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        refreshControl.tintColor = DK.blue
        refreshControl.addTarget(self, action: #selector(loadUserData), for: .valueChanged)
        scrollView.refreshControl = refreshControl

        contentStack.axis = .vertical
        contentStack.alignment = .fill
        contentStack.spacing = 16
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 16),
            contentStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            contentStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -24)
        ])
    }

    // MARK: - Networking

    private func registerOrUpdateDevice() {
        guard let token = Helper.getToken(),
              let deviceToken = KeychainSwift().get(Keychain.deviceToken.rawValue),
              let url = IZURL.registerOrUpdateDeviceEndPoint else { return }

        let parameters: Parameters = [
            "handle": deviceToken,
            "deviceId": UUID().uuidString,
            "platform": "iOS"
        ]
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: parameters, encoding: JSONEncoding.default, headers: ["Authorization": token])
            .responseJSON { _ in }
    }

    func checkIfCommunityMember() {
        guard let token = Helper.getToken(),
              let url = IZURL.checkIfCommunityMemberEndPoint else { return }

        AlamofireSessionManager.sharedInstance
            .request(url, method: .get, headers: ["Authorization": token])
            .responseString { response in
                guard response.result.isSuccess,
                      let statusCode = response.response?.statusCode,
                      let httpCode = HTTPStatusCode(rawValue: statusCode),
                      httpCode == .ok,
                      let data = response.result.value else { return }
                Helper.saveIsCommunityMember(data)
            }
    }

    @objc func loadUserData() {
        guard let token = Helper.getToken(),
              let url = IZURL.getUserDataEndpoint else {
            refreshControl.endRefreshing()
            renderErrorState(message: NSLocalizedString("Sesja wygasła. Zaloguj się ponownie.", comment: ""))
            return
        }

        LoadingView.cover()
        let headers = ["Authorization": token]

        AlamofireSessionManager.sharedInstance
            .request(url, method: .get, headers: headers)
            .responseJSON { [weak self] response in
                guard let self = self else { return }
                LoadingView.hide()
                self.refreshControl.endRefreshing()

                guard response.result.isSuccess else {
                    let msg = response.result.error?.localizedDescription ?? Constants.defaultErrorMessage
                    self.renderErrorState(message: msg)
                    return
                }

                guard let statusCode = response.response?.statusCode,
                      let httpCode = HTTPStatusCode(rawValue: statusCode) else {
                    self.renderErrorState(message: Constants.defaultErrorMessage)
                    return
                }

                switch httpCode {
                case .ok:
                    if let data = response.result.value {
                        let jsonResponse = JSON(data)
                        let user = User(jsonResponse)
                        self.userData = user
                        ServiceAppNewRelicLogger.setUserId(user.userId)
                        if !user.accountType.isEmpty {
                            Helper.saveAccountTypeId(user.accountType)
                        }
                        if let archived = try? NSKeyedArchiver.archivedData(withRootObject: user, requiringSecureCoding: false) {
                            KeychainSwift().delete(Keychain.userData.rawValue)
                            KeychainSwift().set(archived, forKey: Keychain.userData.rawValue)
                            UserDefaults.standard.set(archived, forKey: "sa_fallback_\(Keychain.userData.rawValue)")
                        }
                        self.renderProfileUI(for: user)
                    }
                case .badRequest:
                    let msg = (response.result.value.flatMap { JSON($0)["message"].string }) ?? Constants.defaultErrorMessage
                    self.renderErrorState(message: msg)
                case .unAuthorized:
                    let errorMessage = WSErrorDict[HTTPStatusCode.unAuthorized.rawValue] ?? NSLocalizedString("Sesja wygasła.", comment: "")
                    let alert = Helper.standardAlert(errorMessage) { [weak self] in
                        Helper.removeTokenInfo()
                        self?.presentingViewController?.dismiss(animated: true, completion: nil)
                    }
                    self.present(alert, animated: true, completion: nil)
                default:
                    self.renderErrorState(message: "\(Constants.defaultErrorMessage) (HTTP \(statusCode))")
                }
            }
    }

    func getOrderAcceptCost(completionHandler: @escaping (_ orderCost: Cost?) -> Void) {
        guard let token = Helper.getToken(),
              let url = IZURL.getOrderAcceptCost else {
            completionHandler(nil)
            return
        }

        AlamofireSessionManager.sharedInstance
            .request(url, method: .get, headers: ["Authorization": token])
            .responseJSON { response in
                if response.result.isSuccess,
                   let statusCode = response.response?.statusCode,
                   let httpCode = HTTPStatusCode(rawValue: statusCode),
                   httpCode == .ok,
                   let data = response.result.value {
                    completionHandler(Cost(JSON(data)))
                    return
                }
                completionHandler(nil)
            }
    }

    // MARK: - Android Material 3 ProfileScreen UI

    private func clearContent() {
        contentStack.arrangedSubviews.forEach {
            contentStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
    }

    private func renderErrorState(message: String) {
        clearContent()
        let card = ServiceTheme.makeMaterialCard(cornerRadius: 20)
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 12
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -24)
        ])

        let icon = UIImageView(image: UIImage(systemName: "exclamationmark.triangle.fill"))
        icon.tintColor = ServiceTheme.m3Error
        icon.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: 36),
            icon.heightAnchor.constraint(equalToConstant: 36)
        ])

        let lbl = UILabel()
        lbl.text = message
        lbl.font = ServiceTheme.mediumFont(15)
        lbl.textColor = ServiceTheme.m3OnSurface
        lbl.textAlignment = .center
        lbl.numberOfLines = 0

        let retryBtn = UIButton(type: .system)
        retryBtn.setTitle(NSLocalizedString("Spróbuj ponownie", comment: ""), for: .normal)
        retryBtn.setTitleColor(.white, for: .normal)
        retryBtn.titleLabel?.font = ServiceTheme.boldFont(15)
        retryBtn.backgroundColor = DK.blue
        retryBtn.layer.cornerRadius = 12
        retryBtn.contentEdgeInsets = UIEdgeInsets(top: 12, left: 24, bottom: 12, right: 24)
        retryBtn.addTarget(self, action: #selector(loadUserData), for: .touchUpInside)

        stack.addArrangedSubview(icon)
        stack.addArrangedSubview(lbl)
        stack.addArrangedSubview(retryBtn)
        contentStack.addArrangedSubview(card)
    }

    private func renderProfileUI(for user: User) {
        clearContent()
        let isProvider = (user.accountType == AccountType.ServiceProvider.rawValue)

        // 1. Identity Header Card (matches ProfileHeader in ProfileScreen.kt)
        contentStack.addArrangedSubview(buildHeaderCard(user: user, isProvider: isProvider))

        // 2. Full-width primary Edit Profile Button (brand gradient, 12dp radius)
        let editBtn = UIButton(type: .system)
        let editCfg = UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)
        editBtn.setImage(UIImage(systemName: "pencil", withConfiguration: editCfg), for: .normal)
        editBtn.setTitle("  " + NSLocalizedString("Edytuj profil", comment: ""), for: .normal)
        editBtn.tintColor = .white
        editBtn.setTitleColor(.white, for: .normal)
        editBtn.titleLabel?.font = ServiceTheme.boldFont(15)
        editBtn.backgroundColor = DK.blue
        editBtn.layer.cornerRadius = 12
        addBrandGradient(to: editBtn, cornerRadius: 12)
        editBtn.heightAnchor.constraint(equalToConstant: 50).isActive = true
        editBtn.addTarget(self, action: #selector(editProfileButtonTapped), for: .touchUpInside)
        contentStack.addArrangedSubview(editBtn)

        // 3. Personal / Business Details Card
        contentStack.addArrangedSubview(buildPersonalDetailsCard(user: user, isProvider: isProvider))

        // 4. Services Offered & Provider Promotion Card (for Service Providers)
        if isProvider {
            contentStack.addArrangedSubview(buildServicesCard(user: user))
        }

        // 5. Invite Friends Gradient Card (brand gradient)
        contentStack.addArrangedSubview(buildInviteCard())

        // 6. Account Settings Card (Change Password, Logout)
        contentStack.addArrangedSubview(buildAccountSettingsCard())
    }

    /// Brand gradient of the redesigned screens (#2F80FF → #00C6FF) behind a button, card or avatar.
    private func addBrandGradient(to view: UIView, cornerRadius: CGFloat) {
        let gradient = DKGradientView(cornerRadius: cornerRadius)
        gradient.isUserInteractionEnabled = false
        gradient.translatesAutoresizingMaskIntoConstraints = false
        view.insertSubview(gradient, at: 0)
        NSLayoutConstraint.activate([
            gradient.topAnchor.constraint(equalTo: view.topAnchor),
            gradient.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            gradient.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            gradient.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        if let button = view as? UIButton {
            // A button's icon exists before the gradient is inserted and would end up underneath it.
            [button.imageView, button.titleLabel].compactMap { $0 }.forEach { button.bringSubviewToFront($0) }
        }
    }

    private func buildHeaderCard(user: User, isProvider: Bool) -> UIView {
        let card = ServiceTheme.makeMaterialCard(cornerRadius: 20)
        let stack = UIStackView()
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -24)
        ])

        // 92pt circular royal-blue avatar with Base64 photo or initials fallback + camera badge
        let avatarWrapper = UIView()
        avatarWrapper.isUserInteractionEnabled = true
        avatarWrapper.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            avatarWrapper.widthAnchor.constraint(equalToConstant: 96),
            avatarWrapper.heightAnchor.constraint(equalToConstant: 96)
        ])
        avatarWrapper.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(avatarTapped)))

        let avatar = UIView()
        avatar.backgroundColor = DK.blue
        addBrandGradient(to: avatar, cornerRadius: 0)
        avatar.layer.cornerRadius = 46
        avatar.layer.borderWidth = 4
        avatar.layer.borderColor = DK.blueSoft.cgColor
        avatar.clipsToBounds = true
        avatar.translatesAutoresizingMaskIntoConstraints = false
        avatarWrapper.addSubview(avatar)
        NSLayoutConstraint.activate([
            avatar.centerXAnchor.constraint(equalTo: avatarWrapper.centerXAnchor),
            avatar.centerYAnchor.constraint(equalTo: avatarWrapper.centerYAnchor),
            avatar.widthAnchor.constraint(equalToConstant: 92),
            avatar.heightAnchor.constraint(equalToConstant: 92)
        ])

        let initials = ([user.name, user.lastname]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .compactMap { $0.first.map { String($0).uppercased() } }
            .joined())
        let initialsLbl = UILabel()
        initialsLbl.text = initials.isEmpty ? "S" : initials
        initialsLbl.textColor = .white
        initialsLbl.font = ServiceTheme.boldFont(30)
        initialsLbl.translatesAutoresizingMaskIntoConstraints = false
        avatar.addSubview(initialsLbl)
        NSLayoutConstraint.activate([
            initialsLbl.centerXAnchor.constraint(equalTo: avatar.centerXAnchor),
            initialsLbl.centerYAnchor.constraint(equalTo: avatar.centerYAnchor)
        ])
        self.avatarInitialsLabel = initialsLbl

        let photoImgView = UIImageView()
        photoImgView.contentMode = .scaleAspectFill
        photoImgView.clipsToBounds = true
        photoImgView.translatesAutoresizingMaskIntoConstraints = false
        avatar.addSubview(photoImgView)
        NSLayoutConstraint.activate([
            photoImgView.topAnchor.constraint(equalTo: avatar.topAnchor),
            photoImgView.leadingAnchor.constraint(equalTo: avatar.leadingAnchor),
            photoImgView.trailingAnchor.constraint(equalTo: avatar.trailingAnchor),
            photoImgView.bottomAnchor.constraint(equalTo: avatar.bottomAnchor)
        ])
        self.avatarImageView = photoImgView

        if let photo = decodeBase64Image(user.image) {
            photoImgView.image = photo
            photoImgView.isHidden = false
            initialsLbl.isHidden = true
        } else {
            photoImgView.isHidden = true
            initialsLbl.isHidden = false
        }

        let badge = UIView()
        badge.backgroundColor = DK.blue
        badge.layer.cornerRadius = 14
        addBrandGradient(to: badge, cornerRadius: 14)
        badge.layer.borderWidth = 2
        badge.layer.borderColor = UIColor.white.cgColor
        badge.translatesAutoresizingMaskIntoConstraints = false
        avatarWrapper.addSubview(badge)
        NSLayoutConstraint.activate([
            badge.widthAnchor.constraint(equalToConstant: 28),
            badge.heightAnchor.constraint(equalToConstant: 28),
            badge.trailingAnchor.constraint(equalTo: avatarWrapper.trailingAnchor, constant: -2),
            badge.bottomAnchor.constraint(equalTo: avatarWrapper.bottomAnchor, constant: -2)
        ])
        let camCfg = UIImage.SymbolConfiguration(pointSize: 12, weight: .semibold)
        let camIcon = UIImageView(image: UIImage(systemName: "camera.fill", withConfiguration: camCfg))
        camIcon.tintColor = .white
        camIcon.translatesAutoresizingMaskIntoConstraints = false
        badge.addSubview(camIcon)
        NSLayoutConstraint.activate([
            camIcon.centerXAnchor.constraint(equalTo: badge.centerXAnchor),
            camIcon.centerYAnchor.constraint(equalTo: badge.centerYAnchor)
        ])

        let fullName = "\(user.name) \(user.lastname)".trimmingCharacters(in: .whitespacesAndNewlines)
        let nameLbl = UILabel()
        nameLbl.text = fullName.isEmpty ? "ServiceApp" : fullName
        nameLbl.font = ServiceTheme.boldFont(22)
        nameLbl.textColor = ServiceTheme.m3OnSurface
        nameLbl.textAlignment = .center
        nameLbl.numberOfLines = 0

        let rolePill = UILabel()
        rolePill.text = isProvider
            ? "  " + NSLocalizedString("Wykonawca usług", comment: "") + "  "
            : "  " + NSLocalizedString("Konto klienta", comment: "") + "  "
        rolePill.font = ServiceTheme.mediumFont(13)
        rolePill.textColor = DK.blue
        rolePill.backgroundColor = DK.blueSoft
        rolePill.layer.cornerRadius = 12
        rolePill.clipsToBounds = true
        rolePill.heightAnchor.constraint(equalToConstant: 26).isActive = true

        stack.addArrangedSubview(avatarWrapper)
        stack.addArrangedSubview(nameLbl)
        stack.addArrangedSubview(rolePill)

        return card
    }

    private func buildCardHeader(title: String, iconName: String) -> UIView {
        let row = UIStackView()
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 10

        let badge = UIView()
        badge.backgroundColor = DK.blueSoft
        badge.layer.cornerRadius = 10
        badge.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            badge.widthAnchor.constraint(equalToConstant: 36),
            badge.heightAnchor.constraint(equalToConstant: 36)
        ])

        let cfg = UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)
        let icon = UIImageView(image: UIImage(systemName: iconName, withConfiguration: cfg))
        icon.tintColor = DK.blue
        icon.translatesAutoresizingMaskIntoConstraints = false
        badge.addSubview(icon)
        NSLayoutConstraint.activate([
            icon.centerXAnchor.constraint(equalTo: badge.centerXAnchor),
            icon.centerYAnchor.constraint(equalTo: badge.centerYAnchor)
        ])

        let lbl = UILabel()
        lbl.text = title
        lbl.font = ServiceTheme.boldFont(16)
        lbl.textColor = ServiceTheme.m3OnSurface

        row.addArrangedSubview(badge)
        row.addArrangedSubview(lbl)
        return row
    }

    private func buildDetailRow(iconName: String, label: String, value: String) -> UIView {
        let box = UIView()
        box.backgroundColor = ServiceTheme.m3SurfaceVariant
        box.layer.cornerRadius = 10
        box.translatesAutoresizingMaskIntoConstraints = false

        let hStack = UIStackView()
        hStack.axis = .horizontal
        hStack.alignment = .top
        hStack.spacing = 10
        hStack.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(hStack)

        NSLayoutConstraint.activate([
            hStack.topAnchor.constraint(equalTo: box.topAnchor, constant: 12),
            hStack.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 12),
            hStack.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -12),
            hStack.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -12)
        ])

        let cfg = UIImage.SymbolConfiguration(pointSize: 15, weight: .medium)
        let icon = UIImageView(image: UIImage(systemName: iconName, withConfiguration: cfg))
        icon.tintColor = ServiceTheme.m3Secondary
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: 18),
            icon.heightAnchor.constraint(equalToConstant: 18)
        ])

        let lbl = UILabel()
        lbl.text = label
        lbl.font = ServiceTheme.regularFont(13)
        lbl.textColor = ServiceTheme.m3OnSurfaceVariant
        lbl.setContentHuggingPriority(.required, for: .horizontal)
        lbl.setContentCompressionResistancePriority(.required, for: .horizontal)

        let val = UILabel()
        val.text = value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "—" : value
        val.font = ServiceTheme.boldFont(13)
        val.textColor = ServiceTheme.m3OnSurface
        val.textAlignment = .right
        val.numberOfLines = 0

        hStack.addArrangedSubview(icon)
        hStack.addArrangedSubview(lbl)
        hStack.addArrangedSubview(val)
        return box
    }

    private func buildPersonalDetailsCard(user: User, isProvider: Bool) -> UIView {
        let card = ServiceTheme.makeMaterialCard(cornerRadius: 20)
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 18),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 18),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -18),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -18)
        ])

        let headerTitle = isProvider
            ? NSLocalizedString("Dane osobowe i firmowe", comment: "")
            : NSLocalizedString("Dane osobowe", comment: "")
        stack.addArrangedSubview(buildCardHeader(title: headerTitle, iconName: "person.text.rectangle"))

        let addressParts = [
            "\(user.street) \(user.number)".trimmingCharacters(in: .whitespaces),
            "\(user.postalCode) \(user.city)".trimmingCharacters(in: .whitespaces)
        ].filter { !$0.isEmpty }.joined(separator: ", ")

        stack.addArrangedSubview(buildDetailRow(iconName: "globe", label: NSLocalizedString("Państwo", comment: ""), value: user.country))
        stack.addArrangedSubview(buildDetailRow(iconName: "phone", label: NSLocalizedString("Tel", comment: ""), value: user.phone))
        stack.addArrangedSubview(buildDetailRow(iconName: "envelope", label: NSLocalizedString("E-mail", comment: ""), value: user.email))
        stack.addArrangedSubview(buildDetailRow(iconName: "mappin.and.ellipse", label: NSLocalizedString("Adres", comment: ""), value: addressParts))

        if isProvider {
            stack.addArrangedSubview(buildDetailRow(iconName: "building.2", label: NSLocalizedString("Firma", comment: ""), value: user.companyName))
            stack.addArrangedSubview(buildDetailRow(iconName: "number", label: NSLocalizedString("NIP", comment: ""), value: user.nip))

            let feeLbl = UILabel()
            feeLbl.font = ServiceTheme.mediumFont(13)
            feeLbl.textColor = DK.blue
            feeLbl.textAlignment = .center
            feeLbl.numberOfLines = 0
            feeLbl.isHidden = true
            self.paymentFeeLabel = feeLbl
            stack.addArrangedSubview(feeLbl)

            getOrderAcceptCost { [weak feeLbl] cost in
                DispatchQueue.main.async {
                    if let priceCost = cost, let price = priceCost.price, let currency = priceCost.currency {
                        feeLbl?.text = NSLocalizedString("Opłata za akceptację zlecenia: ", comment: "") + "\(price) \(currency)"
                        feeLbl?.isHidden = false
                    }
                }
            }
        }

        return card
    }

    private func buildServicesCard(user: User) -> UIView {
        let card = ServiceTheme.makeMaterialCard(cornerRadius: 20)
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 18),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 18),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -18),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -18)
        ])

        stack.addArrangedSubview(buildCardHeader(title: NSLocalizedString("Świadczone usługi", comment: ""), iconName: "briefcase"))

        let servicesText = user.providedServices.map { $0.name }.filter { !$0.isEmpty }.joined(separator: "  •  ")
        let servicesBox = UIView()
        servicesBox.backgroundColor = DK.blueSoft
        servicesBox.layer.cornerRadius = 12
        let servicesLbl = UILabel()
        servicesLbl.text = servicesText.isEmpty ? NSLocalizedString("Brak wybranych usług", comment: "") : servicesText
        servicesLbl.font = ServiceTheme.mediumFont(13)
        servicesLbl.textColor = DK.blue
        servicesLbl.numberOfLines = 0
        servicesLbl.translatesAutoresizingMaskIntoConstraints = false
        servicesBox.addSubview(servicesLbl)
        NSLayoutConstraint.activate([
            servicesLbl.topAnchor.constraint(equalTo: servicesBox.topAnchor, constant: 12),
            servicesLbl.leadingAnchor.constraint(equalTo: servicesBox.leadingAnchor, constant: 12),
            servicesLbl.trailingAnchor.constraint(equalTo: servicesBox.trailingAnchor, constant: -12),
            servicesLbl.bottomAnchor.constraint(equalTo: servicesBox.bottomAnchor, constant: -12)
        ])
        stack.addArrangedSubview(servicesBox)

        // Promote My Service & Open Requests Map quick action buttons
        let promoteBtn = UIButton(type: .system)
        promoteBtn.setTitle("  " + ServiceAppI18n.tr("promote_title"), for: .normal)
        promoteBtn.setImage(UIImage(systemName: "megaphone.fill"), for: .normal)
        promoteBtn.tintColor = .white
        promoteBtn.setTitleColor(.white, for: .normal)
        promoteBtn.titleLabel?.font = ServiceTheme.boldFont(14)
        promoteBtn.backgroundColor = DK.blue
        promoteBtn.layer.cornerRadius = 12
        addBrandGradient(to: promoteBtn, cornerRadius: 12)
        promoteBtn.heightAnchor.constraint(equalToConstant: 46).isActive = true
        promoteBtn.addTarget(self, action: #selector(openPromoteFlow), for: .touchUpInside)
        stack.addArrangedSubview(promoteBtn)

        let mapBtn = UIButton(type: .system)
        mapBtn.setTitle("  " + ServiceAppI18n.tr("open_requests_map"), for: .normal)
        mapBtn.setImage(UIImage(systemName: "map.fill"), for: .normal)
        mapBtn.tintColor = DK.blue
        mapBtn.setTitleColor(DK.blue, for: .normal)
        mapBtn.titleLabel?.font = ServiceTheme.boldFont(14)
        mapBtn.backgroundColor = DK.blueSoft
        mapBtn.layer.cornerRadius = 12
        mapBtn.heightAnchor.constraint(equalToConstant: 46).isActive = true
        mapBtn.addTarget(self, action: #selector(openRequestsMap), for: .touchUpInside)
        stack.addArrangedSubview(mapBtn)

        return card
    }

    private func buildInviteCard() -> UIView {
        let card = UIView()
        card.backgroundColor = DK.blue
        card.layer.cornerRadius = 20
        addBrandGradient(to: card, cornerRadius: 20)
        card.layer.shadowColor = DK.blue.cgColor
        card.layer.shadowOpacity = 0.25
        card.layer.shadowRadius = 10
        card.layer.shadowOffset = CGSize(width: 0, height: 4)
        card.translatesAutoresizingMaskIntoConstraints = false

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 20),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -20)
        ])

        let titleLbl = UILabel()
        titleLbl.text = NSLocalizedString("Poleć ServiceApp znajomym", comment: "")
        titleLbl.font = ServiceTheme.boldFont(16)
        titleLbl.textColor = .white

        let descLbl = UILabel()
        descLbl.text = NSLocalizedString("Chcę poinformować znajomych o systemie:", comment: "")
        descLbl.font = ServiceTheme.regularFont(13)
        descLbl.textColor = UIColor.white.withAlphaComponent(0.9)
        descLbl.numberOfLines = 0

        let btnRow = UIStackView()
        btnRow.axis = .horizontal
        btnRow.distribution = .fillEqually
        btnRow.spacing = 12

        let smsBtn = UIButton(type: .system)
        smsBtn.setTitle("  " + NSLocalizedString("PRZEZ SMS", comment: ""), for: .normal)
        smsBtn.setImage(UIImage(systemName: "message.fill"), for: .normal)
        smsBtn.tintColor = DK.blue
        smsBtn.setTitleColor(DK.blue, for: .normal)
        smsBtn.titleLabel?.font = ServiceTheme.boldFont(13)
        smsBtn.backgroundColor = .white
        smsBtn.layer.cornerRadius = 12
        smsBtn.heightAnchor.constraint(equalToConstant: 44).isActive = true
        smsBtn.addTarget(self, action: #selector(sendViaSMS), for: .touchUpInside)

        let emailBtn = UIButton(type: .system)
        emailBtn.setTitle("  " + NSLocalizedString("PRZEZ E-MAIL", comment: ""), for: .normal)
        emailBtn.setImage(UIImage(systemName: "envelope.fill"), for: .normal)
        emailBtn.tintColor = .white
        emailBtn.setTitleColor(.white, for: .normal)
        emailBtn.titleLabel?.font = ServiceTheme.boldFont(13)
        emailBtn.backgroundColor = UIColor.white.withAlphaComponent(0.22)
        emailBtn.layer.cornerRadius = 12
        emailBtn.heightAnchor.constraint(equalToConstant: 44).isActive = true
        emailBtn.addTarget(self, action: #selector(sendViaEmail), for: .touchUpInside)

        btnRow.addArrangedSubview(smsBtn)
        btnRow.addArrangedSubview(emailBtn)

        let waBtn = ServiceTheme.makeAndroidWhatsAppButton(
            title: ServiceAppI18n.tr("whatsapp_invite_action"),
            height: 44
        )
        waBtn.addTarget(self, action: #selector(sendViaWhatsApp), for: .touchUpInside)

        stack.addArrangedSubview(titleLbl)
        stack.addArrangedSubview(descLbl)
        stack.addArrangedSubview(btnRow)
        stack.addArrangedSubview(waBtn)
        return card
    }

    private func buildAccountSettingsCard() -> UIView {
        let card = ServiceTheme.makeMaterialCard(cornerRadius: 20)
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 18),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 18),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -18),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -14)
        ])

        stack.addArrangedSubview(buildCardHeader(title: ServiceAppI18n.localizedBundleString(forKey: "Ustawienia konta", fallback: "Account settings"), iconName: "gearshape"))

        stack.addArrangedSubview(makeAccountActionRow(
            title: "\(ServiceAppI18n.tr("notif_lang_section")) (\(ServiceAppI18n.currentLanguage.nativeName))",
            iconName: "globe",
            tintColor: DK.blue,
            action: #selector(openNotificationLanguageSettings)
        ))

        stack.addArrangedSubview(makeAccountActionRow(
            title: ServiceAppI18n.localizedBundleString(forKey: "Zmień hasło", fallback: "Change password"),
            iconName: "lock.rotation",
            tintColor: DK.blue,
            action: #selector(changePassword)
        ))

        stack.addArrangedSubview(makeAccountActionRow(
            title: ServiceAppI18n.localizedBundleString(forKey: "Wyloguj się", fallback: "Log out"),
            iconName: "rectangle.portrait.and.arrow.right",
            tintColor: ServiceTheme.m3Error,
            action: #selector(logout)
        ))

        stack.addArrangedSubview(makeAccountActionRow(
            title: ServiceAppI18n.localizedBundleString(forKey: "Usuń konto", fallback: "Delete account"),
            iconName: "person.crop.circle.badge.minus",
            tintColor: ServiceTheme.m3Error,
            action: #selector(deleteAccount)
        ))

        return card
    }

    @objc private func openNotificationLanguageSettings() {
        let vc = AppLanguageSettingsViewController()
        vc.onLanguageSelected = { [weak self] _ in
            guard let self = self, let user = self.userData else { return }
            self.renderProfileUI(for: user)
        }
        if let nav = navigationController {
            nav.pushViewController(vc, animated: true)
        } else {
            let nav = UINavigationController(rootViewController: vc)
            present(nav, animated: true)
        }
    }

    private func makeAccountActionRow(title: String, iconName: String, tintColor: UIColor, action: Selector) -> UIButton {
        let btn = UIButton(type: .system)
        let cfg = UIImage.SymbolConfiguration(pointSize: 16, weight: .medium)
        btn.setImage(UIImage(systemName: iconName, withConfiguration: cfg), for: .normal)
        btn.setTitle("   " + title, for: .normal)
        btn.tintColor = tintColor
        btn.setTitleColor(tintColor, for: .normal)
        btn.titleLabel?.font = ServiceTheme.boldFont(15)
        btn.contentHorizontalAlignment = .leading
        btn.heightAnchor.constraint(equalToConstant: 46).isActive = true
        btn.addTarget(self, action: action, for: .touchUpInside)
        return btn
    }

    // MARK: - Profile Photo Helpers

    private func decodeBase64Image(_ raw: String?) -> UIImage? {
        guard var s = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !s.isEmpty else {
            return nil
        }
        if let range = s.range(of: "base64,") {
            s = String(s[range.upperBound...])
        }
        guard let data = Data(base64Encoded: s, options: .ignoreUnknownCharacters) else {
            return nil
        }
        return UIImage(data: data)
    }

    private func persistCurrentUserCache() {
        guard let user = userData,
              let archived = try? NSKeyedArchiver.archivedData(withRootObject: user, requiringSecureCoding: false) else {
            return
        }
        KeychainSwift().delete(Keychain.userData.rawValue)
        KeychainSwift().set(archived, forKey: Keychain.userData.rawValue)
        UserDefaults.standard.set(archived, forKey: "sa_fallback_\(Keychain.userData.rawValue)")
    }

    @objc private func avatarTapped() {
        let sheet = UIAlertController(
            title: NSLocalizedString("Zdjęcie profilowe", comment: ""),
            message: nil,
            preferredStyle: .actionSheet
        )
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            sheet.addAction(UIAlertAction(title: NSLocalizedString("Zrób zdjęcie", comment: ""), style: .default) { [weak self] _ in
                self?.presentImagePicker(source: .camera)
            })
        }
        if UIImagePickerController.isSourceTypeAvailable(.photoLibrary) {
            sheet.addAction(UIAlertAction(title: NSLocalizedString("Wybierz z galerii", comment: ""), style: .default) { [weak self] _ in
                self?.presentImagePicker(source: .photoLibrary)
            })
        }
        if let currentImg = userData?.image, !currentImg.isEmpty {
            sheet.addAction(UIAlertAction(title: NSLocalizedString("Usuń zdjęcie", comment: ""), style: .destructive) { [weak self] _ in
                self?.deleteProfilePhoto()
            })
        }
        sheet.addAction(UIAlertAction(title: ServiceAppI18n.tr("cancel"), style: .cancel))
        if let pop = sheet.popoverPresentationController {
            pop.sourceView = avatarImageView ?? view
            pop.sourceRect = (avatarImageView ?? view).bounds
        }
        present(sheet, animated: true)
    }

    private func presentImagePicker(source: UIImagePickerController.SourceType) {
        let picker = UIImagePickerController()
        picker.delegate = self
        picker.sourceType = source
        picker.allowsEditing = true
        present(picker, animated: true)
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }

    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
        picker.dismiss(animated: true)
        guard let picked = (info[.editedImage] as? UIImage) ?? (info[.originalImage] as? UIImage) else { return }
        let resized = resizeImageIfNeeded(picked, maxDimension: 640)
        guard let jpeg = resized.jpegData(compressionQuality: 0.78) else { return }
        let base64 = jpeg.base64EncodedString()
        uploadProfilePhoto(base64: base64, previewImage: resized)
    }

    private func resizeImageIfNeeded(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        guard max(size.width, size.height) > maxDimension, size.width > 0, size.height > 0 else {
            return image
        }
        let scale = maxDimension / max(size.width, size.height)
        let targetSize = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        let renderer = UIGraphicsImageRenderer(size: targetSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
    }

    private func uploadProfilePhoto(base64: String, previewImage: UIImage) {
        guard let token = Helper.getToken(),
              let url = IZURL.uploadUserImageEndpoint else { return }
        LoadingView.cover()
        let headers: HTTPHeaders = ["Authorization": token, "Content-Type": ContentType.json]
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: ["imageString": base64], encoding: JSONEncoding.default, headers: headers)
            .responseData { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }
                let code = response.response?.statusCode ?? 0
                if (200...299).contains(code) {
                    self.userData?.image = base64
                    self.persistCurrentUserCache()
                    self.avatarImageView?.image = previewImage
                    self.avatarImageView?.isHidden = false
                    self.avatarInitialsLabel?.isHidden = true
                } else {
                    let msg = (response.data.flatMap { try? JSON(data: $0)["message"].string })
                        ?? Constants.defaultErrorMessage
                    self.present(Helper.standardAlert(msg), animated: true)
                }
            }
    }

    private func deleteProfilePhoto() {
        guard let token = Helper.getToken(),
              let url = IZURL.deleteUserImageEndpoint else { return }
        LoadingView.cover()
        AlamofireSessionManager.sharedInstance
            .request(url, method: .delete, headers: ["Authorization": token])
            .responseData { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }
                let code = response.response?.statusCode ?? 0
                if (200...299).contains(code) {
                    self.userData?.image = ""
                    self.persistCurrentUserCache()
                    self.avatarImageView?.image = nil
                    self.avatarImageView?.isHidden = true
                    self.avatarInitialsLabel?.isHidden = false
                } else {
                    let msg = (response.data.flatMap { try? JSON(data: $0)["message"].string })
                        ?? Constants.defaultErrorMessage
                    self.present(Helper.standardAlert(msg), animated: true)
                }
            }
    }

    // MARK: - Actions

    @objc private func openPromoteFlow() {
        PromoteCoordinator.launchPromoteFlow(from: self)
    }

    @objc private func openRequestsMap() {
        let mapVC = DynamicMapViewController()
        let nav = UINavigationController(rootViewController: mapVC)
        nav.modalPresentationStyle = .fullScreen
        present(nav, animated: true)
    }

    @objc private func sendViaSMS() {
        let vc = AndroidInviteFriendsViewController(channel: .sms)
        let nav = UINavigationController(rootViewController: vc)
        nav.modalPresentationStyle = .fullScreen
        present(nav, animated: true)
    }

    @objc private func sendViaEmail() {
        let vc = AndroidInviteFriendsViewController(channel: .email)
        let nav = UINavigationController(rootViewController: vc)
        nav.modalPresentationStyle = .fullScreen
        present(nav, animated: true)
    }

    @objc private func sendViaWhatsApp() {
        WhatsAppInviteCampaign.shared.shareViaWhatsApp(from: self)
    }

    @objc private func changePassword() {
        performSegue(withIdentifier: SegueIdentifier.ChangePassword.rawValue, sender: self)
    }

    @objc private func editProfileButtonTapped() {
        guard let user = userData else { return }
        ProfileFormViewController(mode: .edit(user)).show(from: self)
    }

    @objc func editProfile(_ sender: UITapGestureRecognizer) {
        editProfileButtonTapped()
    }

    @objc func addCreditCard(_ sender: UIButton) {
        performSegue(withIdentifier: SegueIdentifier.AddCreditCard.rawValue, sender: self)
    }

    @objc func showCreditCardDetails(_ sender: UIButton) {
        performSegue(withIdentifier: SegueIdentifier.ShowCreditCardDetails.rawValue, sender: self)
    }

    @objc func logout() {
        Helper.removeTokenInfo()
        dismiss(animated: true)
    }

    @objc private func deleteAccount() {
        let alert = UIAlertController(
            title: ServiceAppI18n.localizedBundleString(forKey: "Usuń konto", fallback: "Delete account"),
            message: ServiceAppI18n.localizedBundleString(forKey: "Czy na pewno chcesz usunąć konto? Tej operacji nie można cofnąć.", fallback: "Are you sure you want to delete your account? This cannot be undone."),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: ServiceAppI18n.tr("cancel"), style: .cancel))
        alert.addAction(UIAlertAction(
            title: ServiceAppI18n.localizedBundleString(forKey: "Usuń konto", fallback: "Delete account"),
            style: .destructive
        ) { [weak self] _ in
            self?.performDeleteAccount()
        })
        present(alert, animated: true)
    }

    private func performDeleteAccount() {
        guard let token = Helper.getToken(),
              let url = IZURL.deleteAccountEndpoint else { return }
        LoadingView.cover()
        AlamofireSessionManager.sharedInstance
            .request(url, method: .delete, headers: ["Authorization": token])
            .responseData { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }
                let code = response.response?.statusCode ?? 0
                if (200...299).contains(code) {
                    Helper.removeTokenInfo()
                    self.dismiss(animated: true)
                } else {
                    let msg = (response.data.flatMap { try? JSON(data: $0)["message"].string })
                        ?? Constants.defaultErrorMessage
                    self.present(Helper.standardAlert(msg), animated: true)
                }
            }
    }

    func notifyContacts(_ contacts: [NotificationContact], _ notificationType: Int) {
        guard let token = Helper.getToken(),
              let url = IZURL.requestContactsEndpoint,
              !contacts.isEmpty else {
            LoadingView.hide()
            return
        }

        let notificationContacts = JSON(contacts.map {
            JSON(["name": $0.name, "surname": $0.surname, "phone": $0.phone, "email": $0.email, "notificationType": $0.notificationType])
        })

        let headers: HTTPHeaders = ["Content-Type": ContentType.json, "Authorization": token]
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: ["contacts": notificationContacts.object], encoding: JSONEncoding.default, headers: headers)
            .responseJSON { [weak self] response in
                guard let self = self else { return }
                LoadingView.hide()
                guard response.result.isSuccess else {
                    let alert = Helper.standardAlert(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage)
                    self.present(alert, animated: true, completion: nil)
                    return
                }
                if let statusCode = response.response?.statusCode,
                   let httpCode = HTTPStatusCode(rawValue: statusCode) {
                    switch httpCode {
                    case .noContent, .ok:
                        let alert = Helper.standardAlert(NSLocalizedString("Powiadomienia zostały wysłane", comment: ""))
                        self.present(alert, animated: true, completion: nil)
                    case .badRequest:
                        if let data = response.result.value, let errorMessage = JSON(data)["message"].string {
                            let alert = Helper.standardAlert(errorMessage)
                            self.present(alert, animated: true, completion: nil)
                        }
                    case .unAuthorized:
                        let errorMessage = WSErrorDict[HTTPStatusCode.unAuthorized.rawValue] ?? ""
                        let alert = Helper.standardAlert(errorMessage) { [weak self] in
                            Helper.removeTokenInfo()
                            self?.presentingViewController?.dismiss(animated: true, completion: nil)
                        }
                        self.present(alert, animated: true, completion: nil)
                    default:
                        break
                    }
                }
            }
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let identifier = segue.identifier {
            switch identifier {
            case SegueIdentifier.ShowCreditCardDetails.rawValue:
                if let ecpvc = segue.destination as? CreditCardDetailsViewController {
                    ecpvc.creditCard = userData?.creditCard
                }
            default:
                break
            }
        }
    }
}
