//
//  DrawerMenuTableViewController.swift
//  ServiceApp — left side drawer of the redesigned navigation
//
//  Everyone:
//  - Usługi (returns to the bottom-tab workspace)
//  - Profil, Polityka prywatności (https://serviceapp.mobi/privacy)
//  Service providers only:
//  - Presupuesto (sample data)
//  Members of a managed community only:
//  - Modules backed by the web service: Wspólnota, Finanse, Informacje, Korespondencja
//  - Modules of the redesign that run on sample data: Liczniki, Basen, Siłownia, Czaty, Głosowania, Pliki,
//    Goście QR + Paczki
//  - Wyloguj pinned at the bottom
//  Note: "Geofence — powiadomienia o przyjeździe" lives in the top-right ⋮ toolbar menu, not in the drawer.
//

import UIKit

enum DrawerMenuItem {
    case communicationCenter
    case services
    case community
    case finances
    case meters
    case info
    case contact
    case pool
    case gym
    case evCharger
    case spaSauna
    case courtsFields
    case guestParking
    case communityHall
    case grillGarden
    case coworking
    case workRoom
    case chats
    case voting
    case files
    case profile
    case appSettings
    case guests
    case presupuesto
    case privacyPolicy

    var title: String {
        switch self {
        case .communicationCenter: return DK.tr("Centrum komunikacji", "Communication Center")
        case .services: return ServiceAppI18n.localizedBundleString(forKey: "Usługi", fallback: "Services")
        case .community: return ServiceAppI18n.localizedBundleString(forKey: "Wspólnota", fallback: "Community")
        case .finances: return ServiceAppI18n.localizedBundleString(forKey: "Finanse", fallback: "Finances")
        case .meters: return DK.tr("Liczniki", "Meters")
        case .info: return ServiceAppI18n.localizedBundleString(forKey: "Informacje", fallback: "Information")
        case .contact: return ServiceAppI18n.localizedBundleString(forKey: "Korespondencja", fallback: "Messages")
        case .pool: return DK.tr("Basen", "Pool")
        case .gym: return DK.tr("Siłownia", "Gym")
        case .evCharger: return DK.tr("Ładowarka EV", "EV Charger")
        case .spaSauna: return DK.tr("Spa i sauna", "Spa & Sauna")
        case .courtsFields: return DK.tr("Boiska i korty", "Courts & Fields")
        case .guestParking: return DK.tr("Parking dla gości", "Guest Parking")
        case .communityHall: return DK.tr("Sala wspólna", "Community Hall")
        case .grillGarden: return DK.tr("Grill i ogród", "Grill & Garden")
        case .coworking: return DK.tr("Przestrzeń coworkingowa", "Coworking")
        case .workRoom: return DK.tr("Pokój do pracy", "Work Room")
        case .chats: return DK.tr("Czaty", "Chats")
        case .voting: return DK.tr("Głosowania", "Voting")
        case .files: return DK.tr("Pliki", "File Manager")
        case .profile: return ServiceAppI18n.localizedBundleString(forKey: "Profil", fallback: "Profile")
        case .appSettings: return ServiceAppI18n.tr("app_settings_title")
        case .guests: return DK.tr("Goście QR + Paczki", "Guests QR + Parcels")
        case .presupuesto: return ServiceAppI18n.tr("quotes_title")
        case .privacyPolicy: return ServiceAppI18n.localizedBundleString(forKey: "Polityka prywatności", fallback: "Privacy Policy")
        }
    }

    var subtitle: String {
        switch self {
        case .communicationCenter: return DK.tr("Ogłoszenia · Wiadomości · Dokumenty", "Announcements · Messages · Documents")
        case .services: return ServiceAppI18n.tr("drawer_sub_services")
        case .community: return ServiceAppI18n.tr("drawer_sub_community")
        case .finances: return ServiceAppI18n.tr("drawer_sub_finances")
        case .meters: return DK.tr("Woda · Prąd · Gaz", "Water · Electricity · Gas")
        case .info: return ServiceAppI18n.tr("drawer_sub_info")
        case .contact: return ServiceAppI18n.tr("drawer_sub_messages")
        case .pool: return DK.tr("Rezerwacje basenu", "Pool bookings")
        case .gym: return DK.tr("Rezerwacje siłowni", "Gym bookings")
        case .evCharger: return DK.tr("Rezerwacja ładowarki", "Charging reservations")
        case .spaSauna: return DK.tr("Rezerwacje spa i sauny", "Spa and sauna bookings")
        case .courtsFields: return DK.tr("Rezerwacje boisk i kortów", "Court and field bookings")
        case .guestParking: return DK.tr("Rezerwacje parkingu gości", "Guest parking bookings")
        case .communityHall: return DK.tr("Rezerwacje sali wspólnej", "Community hall bookings")
        case .grillGarden: return DK.tr("Rezerwacje grilla i ogrodu", "Grill and garden bookings")
        case .coworking: return DK.tr("Rezerwacje coworkingu", "Coworking bookings")
        case .workRoom: return DK.tr("Rezerwacje pokoju do pracy", "Work room bookings")
        case .chats: return DK.tr("Rozmowy", "Conversations")
        case .voting: return DK.tr("Ankiety wspólnoty", "Community polls")
        case .files: return DK.tr("Pliki wspólnoty", "Community documents")
        case .profile: return ServiceAppI18n.tr("drawer_sub_profile")
        case .appSettings: return "\(ServiceAppI18n.tr("notif_lang_section")) • \(ServiceAppI18n.currentLanguage.nativeName)"
        case .guests: return DK.tr("QR gości i paczki", "Guest passes and parcels")
        case .presupuesto: return DK.tr("Wycena · Gwarancja · Instrukcja", "Quote · Warranty · Manual")
        case .privacyPolicy: return "serviceapp.mobi"
        }
    }

    var iconName: String {
        switch self {
        case .communicationCenter: return "bubble.left.and.bubble.right.fill"
        case .services: return "wrench.and.screwdriver"
        case .community: return "building.2"
        case .finances: return "creditcard"
        case .meters: return "gauge"
        case .info: return "info.circle"
        case .contact: return "envelope"
        case .pool: return "figure.pool.swim"
        case .gym: return "dumbbell"
        case .evCharger: return "ev.charger"
        case .spaSauna: return "humidity"
        case .courtsFields: return "sportscourt"
        case .guestParking: return "parkingsign.circle"
        case .communityHall: return "person.3"
        case .grillGarden: return "flame"
        case .coworking: return "laptopcomputer"
        case .workRoom: return "door.left.hand.open"
        case .chats: return "bubble.left.and.bubble.right"
        case .voting: return "checkmark.square"
        case .files: return "folder"
        case .profile: return "person"
        case .appSettings: return "globe"
        case .guests: return "qrcode"
        case .presupuesto: return "doc.text"
        case .privacyPolicy: return "hand.raised"
        }
    }

    /// Root screen of a module that runs on sample data; nil for items handled by storyboard screens.
    func makeSampleModule() -> UIViewController? {
        switch self {
        case .communicationCenter: return BasicCommunicationCenterViewController()
        case .meters: return MetersViewController()
        case .pool: return BookingViewController(kind: .pool)
        case .gym: return BookingViewController(kind: .gym)
        case .evCharger: return BookingViewController(kind: .evCharger)
        case .spaSauna: return BookingViewController(kind: .spaSauna)
        case .courtsFields: return BookingViewController(kind: .courtsFields)
        case .guestParking: return BookingViewController(kind: .guestParking)
        case .communityHall: return BookingViewController(kind: .communityHall)
        case .grillGarden: return BookingViewController(kind: .grillGarden)
        case .coworking: return BookingViewController(kind: .coworking)
        case .workRoom: return BookingViewController(kind: .workRoom)
        case .chats: return ChatsViewController()
        case .voting: return VotingViewController()
        case .files: return FileManagerViewController()
        case .appSettings: return AppLanguageSettingsViewController()
        case .guests: return GuestsViewController()
        case .presupuesto: return PresupuestoViewController()
        default: return nil
        }
    }

    /// Order follows the redesign's drawer. Users who are not attached to a managed community
    /// only get Usługi, Profil, Settings and Polityka prywatności; Presupuesto is for service providers only.
    static func items(showCommunity: Bool, isServiceProvider: Bool) -> [DrawerMenuItem] {
        let withoutCommunity: Set<DrawerMenuItem> = [.services, .profile, .appSettings, .privacyPolicy]
        let all: [DrawerMenuItem] = [
            .services, .communicationCenter, .community, .finances, .meters, .info, .contact, .pool, .gym,
            .evCharger, .spaSauna, .courtsFields, .guestParking, .communityHall, .grillGarden, .coworking, .workRoom,
            .chats, .voting, .files, .profile, .appSettings, .guests, .presupuesto, .privacyPolicy
        ]
        return all.filter { item in
            if item == .presupuesto { return isServiceProvider }
            return showCommunity || withoutCommunity.contains(item)
        }
    }
}

// MARK: - Drawer behaviour

/// Turns SWRevealViewController into a left drawer: 86% width (max 320), opened by the ☰ button
/// or a swipe from the left edge, closed by tapping the dimmed content or swiping back.
final class SideDrawer: NSObject, SWRevealViewControllerDelegate {

    static let shared = SideDrawer()

    private static let edgeSwipeWidth: CGFloat = 24
    private weak var reveal: SWRevealViewController?
    private let dimView = UIControl()

    private override init() {
        super.init()
        dimView.backgroundColor = UIColor.black.withAlphaComponent(0.45)
        dimView.alpha = 0
        dimView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        dimView.addTarget(self, action: #selector(close), for: .touchUpInside)
    }

    func attach(to reveal: SWRevealViewController) {
        let width = reveal.view.bounds.width > 0 ? reveal.view.bounds.width : UIScreen.main.bounds.width
        reveal.rearViewRevealWidth = min(width * 0.86, 320)

        guard self.reveal !== reveal else { return }
        self.reveal = reveal
        reveal.delegate = self
        reveal.rearViewRevealOverdraw = 0
        reveal.rearViewRevealDisplacement = 0
        reveal.toggleAnimationType = .easeOut
        reveal.toggleAnimationDuration = 0.3
        reveal.draggableBorderWidth = Self.edgeSwipeWidth
        // One recognizer on the container serves every screen (it can only be attached to a single view).
        reveal.view.addGestureRecognizer(reveal.panGestureRecognizer())
    }

    @objc func close() {
        reveal?.setFrontViewPosition(.left, animated: true)
    }

    private func showDim(in revealController: SWRevealViewController) {
        guard let front = revealController.frontViewController?.view, dimView.superview !== front else { return }
        dimView.frame = front.bounds
        front.addSubview(dimView)
    }

    private func visibleNavigationDepth(in revealController: SWRevealViewController) -> Int {
        var front = revealController.frontViewController
        if let tabs = front as? UITabBarController {
            front = tabs.selectedViewController
        }
        let nav = (front as? UINavigationController)
            ?? front?.children.compactMap { $0 as? UINavigationController }.first
        return nav?.viewControllers.count ?? 1
    }

    // MARK: SWRevealViewControllerDelegate

    func revealController(_ revealController: SWRevealViewController!, willMoveTo position: FrontViewPosition) {
        if position == .right {
            showDim(in: revealController)
        }
    }

    func revealController(_ revealController: SWRevealViewController!, animateTo position: FrontViewPosition) {
        dimView.alpha = (position == .right) ? 1 : 0
    }

    func revealController(_ revealController: SWRevealViewController!, didMoveTo position: FrontViewPosition) {
        let isOpen = (position == .right)
        if !isOpen {
            dimView.removeFromSuperview()
        }
        // While open the whole screen can be dragged to close; while closed only the left edge opens.
        revealController.draggableBorderWidth = isOpen ? 0 : Self.edgeSwipeWidth
    }

    func revealControllerPanGestureShouldBegin(_ revealController: SWRevealViewController!) -> Bool {
        if revealController.frontViewPosition != .left { return true }
        // On pushed screens the left edge belongs to the system back swipe.
        return visibleNavigationDepth(in: revealController) <= 1
    }

    func revealController(_ revealController: SWRevealViewController!, panGestureBeganFromLocation location: CGFloat, progress: CGFloat, overProgress: CGFloat) {
        showDim(in: revealController)
    }

    func revealController(_ revealController: SWRevealViewController!, panGestureMovedToLocation location: CGFloat, progress: CGFloat, overProgress: CGFloat) {
        dimView.alpha = min(max(progress, 0), 1)
    }
}

// MARK: - Row

/// Icon tile + title + subtitle + chevron, shared by menu rows, the profile header row and "Wyloguj".
final class DrawerRowView: UIControl {

    enum Style {
        case normal
        case active
        case danger
    }

    private let tile = UIView()
    private let tileGradient = DK.gradientLayer()
    private let iconView = UIImageView()
    private let initialsLabel = UILabel()
    private let photoImageView = UIImageView()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let chevron = UIImageView()
    private var tileSizeConstraint: NSLayoutConstraint!
    private var restingBackground: UIColor = .clear

    override init(frame: CGRect) {
        super.init(frame: frame)
        layer.cornerRadius = 16
        isAccessibilityElement = true
        accessibilityTraits = .button

        tile.isUserInteractionEnabled = false
        tile.clipsToBounds = true
        tile.layer.insertSublayer(tileGradient, at: 0)
        tile.translatesAutoresizingMaskIntoConstraints = false
        addSubview(tile)

        iconView.contentMode = .center
        initialsLabel.font = ServiceTheme.boldFont(15)
        initialsLabel.textColor = .white
        initialsLabel.textAlignment = .center
        photoImageView.contentMode = .scaleAspectFill
        photoImageView.clipsToBounds = true
        photoImageView.isHidden = true
        photoImageView.translatesAutoresizingMaskIntoConstraints = false
        tile.addSubview(photoImageView)
        NSLayoutConstraint.activate([
            photoImageView.topAnchor.constraint(equalTo: tile.topAnchor),
            photoImageView.leadingAnchor.constraint(equalTo: tile.leadingAnchor),
            photoImageView.trailingAnchor.constraint(equalTo: tile.trailingAnchor),
            photoImageView.bottomAnchor.constraint(equalTo: tile.bottomAnchor)
        ])
        for inner in [iconView, initialsLabel] {
            inner.translatesAutoresizingMaskIntoConstraints = false
            tile.addSubview(inner)
            NSLayoutConstraint.activate([
                inner.centerXAnchor.constraint(equalTo: tile.centerXAnchor),
                inner.centerYAnchor.constraint(equalTo: tile.centerYAnchor)
            ])
        }

        titleLabel.font = ServiceTheme.boldFont(14)
        subtitleLabel.font = ServiceTheme.regularFont(11)
        subtitleLabel.textColor = DK.muted
        let labels = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        labels.axis = .vertical
        labels.spacing = 1
        labels.isUserInteractionEnabled = false
        labels.translatesAutoresizingMaskIntoConstraints = false
        addSubview(labels)

        chevron.image = UIImage(systemName: "chevron.right", withConfiguration: UIImage.SymbolConfiguration(pointSize: 12, weight: .semibold))
        chevron.tintColor = DK.chevron
        chevron.setContentHuggingPriority(.required, for: .horizontal)
        chevron.setContentCompressionResistancePriority(.required, for: .horizontal)
        chevron.translatesAutoresizingMaskIntoConstraints = false
        addSubview(chevron)

        tileSizeConstraint = tile.widthAnchor.constraint(equalToConstant: 40)
        NSLayoutConstraint.activate([
            tileSizeConstraint,
            tile.heightAnchor.constraint(equalTo: tile.widthAnchor),
            tile.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            tile.centerYAnchor.constraint(equalTo: centerYAnchor),

            labels.leadingAnchor.constraint(equalTo: tile.trailingAnchor, constant: 12),
            labels.centerYAnchor.constraint(equalTo: centerYAnchor),
            labels.trailingAnchor.constraint(lessThanOrEqualTo: chevron.leadingAnchor, constant: -8),

            chevron.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            chevron.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        tileGradient.frame = tile.bounds
    }

    override var isHighlighted: Bool {
        didSet {
            backgroundColor = isHighlighted ? DK.tile : restingBackground
        }
    }

    func configure(symbolName: String, title: String, subtitle: String?, style: Style) {
        photoImageView.isHidden = true
        photoImageView.image = nil
        initialsLabel.isHidden = true
        iconView.isHidden = false
        iconView.image = UIImage(systemName: symbolName, withConfiguration: UIImage.SymbolConfiguration(pointSize: 17, weight: .medium))
        tileSizeConstraint.constant = 40
        tile.layer.cornerRadius = 14

        switch style {
        case .normal:
            tileGradient.isHidden = true
            tile.backgroundColor = DK.tile
            iconView.tintColor = DK.blue
            titleLabel.textColor = DK.ink
            restingBackground = .clear
        case .active:
            tileGradient.isHidden = false
            iconView.tintColor = .white
            titleLabel.textColor = DK.blue
            restingBackground = DK.blueSoft
        case .danger:
            tileGradient.isHidden = true
            tile.backgroundColor = DK.redSoft
            iconView.tintColor = DK.red
            titleLabel.textColor = DK.red
            restingBackground = .clear
        }
        apply(title: title, subtitle: subtitle)
        accessibilityTraits = (style == .active) ? [.button, .selected] : .button
    }

    func configureAvatar(initials: String, title: String, subtitle: String, photo: UIImage? = nil) {
        iconView.isHidden = true
        initialsLabel.text = initials
        // Profile photo (circular, same 44pt tile) when available;
        // initials on the gradient remain the fallback.
        if let photo {
            photoImageView.image = photo
            photoImageView.isHidden = false
            initialsLabel.isHidden = true
        } else {
            photoImageView.image = nil
            photoImageView.isHidden = true
            initialsLabel.isHidden = false
        }
        tileSizeConstraint.constant = 44
        tile.layer.cornerRadius = 22
        tileGradient.isHidden = false
        titleLabel.textColor = DK.ink
        chevron.tintColor = DK.muted
        restingBackground = .clear
        apply(title: title, subtitle: subtitle)
    }

    private func apply(title: String, subtitle: String?) {
        titleLabel.text = title
        subtitleLabel.text = subtitle
        subtitleLabel.isHidden = (subtitle ?? "").isEmpty
        backgroundColor = restingBackground
        accessibilityLabel = [title, subtitle ?? ""].filter { !$0.isEmpty }.joined(separator: ", ")
    }
}

private final class DrawerMenuCell: UITableViewCell {

    static let reuseIdentifier = "drawerMenuCell"
    let row = DrawerRowView()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        selectionStyle = .none
        // The table view owns selection; the row only renders.
        row.isUserInteractionEnabled = false
        row.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: contentView.topAnchor),
            row.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            row.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            row.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func setHighlighted(_ highlighted: Bool, animated: Bool) {
        super.setHighlighted(highlighted, animated: animated)
        row.isHighlighted = highlighted
    }
}

// MARK: - Controller

class DrawerMenuTableViewController: UITableViewController {

    private var menuItems: [DrawerMenuItem] = DrawerMenuItem.items(showCommunity: false, isServiceProvider: false)
    private var activeItem: DrawerMenuItem?
    /// Sample-data modules keep their state for the whole session, so each one is created once.
    private var sampleModules: [DrawerMenuItem: UINavigationController] = [:]

    private let headerView = UIView()
    private let profileRow = DrawerRowView()
    private let footerView = UIView()
    private let logoutRow = DrawerRowView()

    override func viewDidLoad() {
        super.viewDidLoad()

        tableView.backgroundView = nil
        tableView.backgroundColor = .white
        tableView.separatorStyle = .none
        tableView.rowHeight = 64
        tableView.showsVerticalScrollIndicator = false
        // Header and footer are pinned to the frame, so the insets are managed by hand.
        tableView.contentInsetAdjustmentBehavior = .never
        tableView.register(DrawerMenuCell.self, forCellReuseIdentifier: DrawerMenuCell.reuseIdentifier)
        Helper.installDesignKitHost()

        setupHeader()
        setupFooter()
    }

    private func makeSeparator() -> UIView {
        let line = UIView()
        line.backgroundColor = DK.tile
        line.translatesAutoresizingMaskIntoConstraints = false
        line.heightAnchor.constraint(equalToConstant: 1).isActive = true
        return line
    }

    private func setupHeader() {
        headerView.backgroundColor = .white
        headerView.translatesAutoresizingMaskIntoConstraints = false
        tableView.addSubview(headerView)

        let brandLabel = UILabel()
        brandLabel.text = "ServiceApp"
        brandLabel.font = ServiceTheme.boldFont(16)
        brandLabel.textColor = DK.ink

        let closeButton = UIButton(type: .system)
        closeButton.setImage(UIImage(systemName: "xmark", withConfiguration: UIImage.SymbolConfiguration(pointSize: 13, weight: .bold)), for: .normal)
        closeButton.tintColor = DK.ink
        closeButton.backgroundColor = DK.tile
        closeButton.layer.cornerRadius = 17
        closeButton.accessibilityLabel = ServiceAppI18n.tr("drawer_close")
        closeButton.addTarget(SideDrawer.shared, action: #selector(SideDrawer.close), for: .touchUpInside)

        let brandRow = UIView()
        for sub in [brandLabel, closeButton] {
            sub.translatesAutoresizingMaskIntoConstraints = false
            brandRow.addSubview(sub)
        }
        NSLayoutConstraint.activate([
            brandRow.heightAnchor.constraint(equalToConstant: 56),
            brandLabel.leadingAnchor.constraint(equalTo: brandRow.leadingAnchor, constant: 16),
            brandLabel.centerYAnchor.constraint(equalTo: brandRow.centerYAnchor),
            closeButton.trailingAnchor.constraint(equalTo: brandRow.trailingAnchor, constant: -16),
            closeButton.centerYAnchor.constraint(equalTo: brandRow.centerYAnchor),
            closeButton.widthAnchor.constraint(equalToConstant: 34),
            closeButton.heightAnchor.constraint(equalToConstant: 34)
        ])

        profileRow.addTarget(self, action: #selector(profileTapped), for: .touchUpInside)
        let profileWrap = UIView()
        profileRow.translatesAutoresizingMaskIntoConstraints = false
        profileWrap.addSubview(profileRow)
        NSLayoutConstraint.activate([
            profileWrap.heightAnchor.constraint(equalToConstant: 72),
            profileRow.topAnchor.constraint(equalTo: profileWrap.topAnchor, constant: 4),
            profileRow.bottomAnchor.constraint(equalTo: profileWrap.bottomAnchor, constant: -4),
            profileRow.leadingAnchor.constraint(equalTo: profileWrap.leadingAnchor, constant: 4),
            profileRow.trailingAnchor.constraint(equalTo: profileWrap.trailingAnchor, constant: -4)
        ])

        let sectionLabel = UILabel()
        sectionLabel.attributedText = NSAttributedString(
            string: ServiceAppI18n.tr("drawer_menu_header").uppercased(),
            attributes: [.kern: 1.4, .font: ServiceTheme.boldFont(10), .foregroundColor: DK.muted.withAlphaComponent(0.75)]
        )
        let sectionWrap = UIView()
        sectionLabel.translatesAutoresizingMaskIntoConstraints = false
        sectionWrap.addSubview(sectionLabel)
        NSLayoutConstraint.activate([
            sectionWrap.heightAnchor.constraint(equalToConstant: 28),
            sectionLabel.leadingAnchor.constraint(equalTo: sectionWrap.leadingAnchor, constant: 20),
            sectionLabel.bottomAnchor.constraint(equalTo: sectionWrap.bottomAnchor, constant: -4)
        ])

        let stack = UIStackView(arrangedSubviews: [brandRow, makeSeparator(), profileWrap, sectionWrap])
        stack.axis = .vertical
        stack.translatesAutoresizingMaskIntoConstraints = false
        headerView.addSubview(stack)

        NSLayoutConstraint.activate([
            headerView.topAnchor.constraint(equalTo: tableView.frameLayoutGuide.topAnchor),
            headerView.leadingAnchor.constraint(equalTo: tableView.frameLayoutGuide.leadingAnchor),
            headerView.trailingAnchor.constraint(equalTo: tableView.frameLayoutGuide.trailingAnchor),

            stack.topAnchor.constraint(equalTo: headerView.safeAreaLayoutGuide.topAnchor),
            stack.leadingAnchor.constraint(equalTo: headerView.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: headerView.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: headerView.bottomAnchor)
        ])
    }

    private func setupFooter() {
        footerView.backgroundColor = .white
        footerView.translatesAutoresizingMaskIntoConstraints = false
        tableView.addSubview(footerView)

        let separator = makeSeparator()
        footerView.addSubview(separator)

        logoutRow.configure(
            symbolName: "rectangle.portrait.and.arrow.right",
            title: NSLocalizedString("Wyloguj", comment: ""),
            subtitle: nil,
            style: .danger
        )
        logoutRow.addTarget(self, action: #selector(logoutTapped), for: .touchUpInside)
        logoutRow.translatesAutoresizingMaskIntoConstraints = false
        footerView.addSubview(logoutRow)

        NSLayoutConstraint.activate([
            footerView.bottomAnchor.constraint(equalTo: tableView.frameLayoutGuide.bottomAnchor),
            footerView.leadingAnchor.constraint(equalTo: tableView.frameLayoutGuide.leadingAnchor),
            footerView.trailingAnchor.constraint(equalTo: tableView.frameLayoutGuide.trailingAnchor),

            separator.topAnchor.constraint(equalTo: footerView.topAnchor),
            separator.leadingAnchor.constraint(equalTo: footerView.leadingAnchor),
            separator.trailingAnchor.constraint(equalTo: footerView.trailingAnchor),

            logoutRow.topAnchor.constraint(equalTo: separator.bottomAnchor, constant: 10),
            logoutRow.leadingAnchor.constraint(equalTo: footerView.leadingAnchor, constant: 12),
            logoutRow.trailingAnchor.constraint(equalTo: footerView.trailingAnchor, constant: -12),
            logoutRow.heightAnchor.constraint(equalToConstant: 60),
            logoutRow.bottomAnchor.constraint(equalTo: footerView.safeAreaLayoutGuide.bottomAnchor, constant: -10)
        ])
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        menuItems = DrawerMenuItem.items(
            showCommunity: Helper.isCommunityMember,
            isServiceProvider: AccountType(rawValue: Helper.accountTypeId) == .ServiceProvider
        )
        activeItem = currentFrontItem()
        refreshProfileRow()
        tableView.reloadData()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let top = headerView.bounds.height
        let bottom = footerView.bounds.height
        if tableView.contentInset.top != top || tableView.contentInset.bottom != bottom {
            let wasAtTop = tableView.contentOffset.y <= -tableView.contentInset.top + 0.5
            tableView.contentInset = UIEdgeInsets(top: top, left: 0, bottom: bottom, right: 0)
            if wasAtTop {
                tableView.contentOffset = CGPoint(x: 0, y: -top)
            }
        }
        tableView.bringSubviewToFront(headerView)
        tableView.bringSubviewToFront(footerView)
    }

    /// Same Base64 profile photo the Profile screen shows (`user.image`,
    /// optionally a data: URI). Nil/empty/undecodable -> initials fallback.
    private static func decodeProfilePhoto(_ raw: String?) -> UIImage? {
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

    private func refreshProfileRow() {
        let user = Helper.getUserData().flatMap { (try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData($0)) as? User }
        let fullName = [user?.name, user?.lastname]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        let initials = fullName.split(separator: " ").prefix(2).compactMap { $0.first }.map { String($0).uppercased() }.joined()
        let role = AccountType(rawValue: Helper.accountTypeId) == .ServiceProvider
            ? ServiceAppI18n.tr("drawer_role_provider")
            : ServiceAppI18n.tr("customer_label")
        profileRow.configureAvatar(
            initials: initials.isEmpty ? "•" : initials,
            title: fullName.isEmpty ? NSLocalizedString("Profil", comment: "") : fullName,
            subtitle: role,
            photo: Self.decodeProfilePhoto(user?.image)
        )
    }

    private func currentFrontItem() -> DrawerMenuItem? {
        guard let front = revealViewController()?.frontViewController else { return nil }
        if front is ViewControllerTabs { return .services }
        if let module = sampleModules.first(where: { $0.value === front }) { return module.key }
        let nav = (front as? UINavigationController)
            ?? front.children.compactMap { $0 as? UINavigationController }.first
        switch nav?.viewControllers.first {
        case is ProfileViewController: return .profile
        case is CommunityInfoViewController: return .community
        case is FinanceViewController: return .finances
        case is InformationViewController: return .info
        case is MessagesViewController: return .contact
        default: return nil
        }
    }

    @objc private func logoutTapped() {
        performSegue(withIdentifier: SegueIdentifier.Welcome.rawValue, sender: self)
    }

    @objc private func profileTapped() {
        openProfileScreen()
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return menuItems.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: DrawerMenuCell.reuseIdentifier, for: indexPath)
        let item = menuItems[indexPath.row]
        (cell as? DrawerMenuCell)?.row.configure(
            symbolName: item.iconName,
            title: item.title,
            subtitle: item.subtitle,
            style: item == activeItem ? .active : .normal
        )
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        switch menuItems[indexPath.row] {
        case .profile:
            openProfileScreen()
        case .services:
            if let existingTabs = ViewControllerTabs.activeTabBar, let reveal = revealViewController() {
                existingTabs.selectTab(.request)
                reveal.pushFrontViewController(existingTabs, animated: true)
            } else {
                performSegue(withIdentifier: SegueIdentifier.ServiceMarket.rawValue, sender: self)
            }
        case .finances:
            performSegue(withIdentifier: SegueIdentifier.Banner3.rawValue, sender: self)
        case .community:
            performSegue(withIdentifier: SegueIdentifier.Banner2.rawValue, sender: self)
        case .info:
            performSegue(withIdentifier: SegueIdentifier.Banner4.rawValue, sender: self)
        case .contact:
            performSegue(withIdentifier: SegueIdentifier.Banner1.rawValue, sender: self)
        case .privacyPolicy:
            SideDrawer.shared.close()
            if let url = URL(string: "https://serviceapp.mobi/privacy") {
                UIApplication.shared.open(url)
            }
        case .communicationCenter, .meters, .pool, .gym, .evCharger, .spaSauna, .courtsFields, .guestParking, .communityHall, .grillGarden, .coworking, .workRoom, .chats, .voting, .files, .appSettings, .guests, .presupuesto:
            openSampleModule(menuItems[indexPath.row])
        }
    }

    private func openSampleModule(_ item: DrawerMenuItem) {
        guard let reveal = revealViewController() else { return }
        if sampleModules[item] == nil, let root = item.makeSampleModule() {
            sampleModules[item] = UINavigationController(rootViewController: root)
        }
        if let module = sampleModules[item] {
            module.popToRootViewController(animated: false)
            reveal.pushFrontViewController(module, animated: true)
        }
    }

    private func openProfileScreen() {
        guard let reveal = revealViewController() else { return }
        if let profileNav = ViewControllerTabs.cachedProfileNav {
            profileNav.popToRootViewController(animated: false)
            reveal.pushFrontViewController(profileNav, animated: true)
            return
        }
        // Fallback: instantiate tabBarController and unwrap its first BannerViewController -> Profile UINavigationController
        if let tabs = storyboard?.instantiateViewController(withIdentifier: "tabBarController") as? UITabBarController,
           let first = tabs.viewControllers?.first,
           let profileNav = ViewControllerTabs.unwrapEmbeddedNavigationController(from: first) {
            ViewControllerTabs.cachedProfileNav = profileNav
            reveal.pushFrontViewController(profileNav, animated: true)
        }
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        segue.destination.modalPresentationStyle = .fullScreen
        segue.destination.modalPresentationCapturesStatusBarAppearance = true
        if let identifier = segue.identifier {
            switch identifier {
            case SegueIdentifier.Welcome.rawValue:
                ArrivalTrackingManager.shared.handleLogout()
                Helper.removeTokenInfo()
                ViewControllerTabs.cachedProfileNav = nil
                sampleModules.removeAll()
            case SegueIdentifier.ServiceMarket.rawValue:
                if let tabBar = segue.destination as? ViewControllerTabs {
                    tabBar.tabSwitch = 0
                }
            default:
                break
            }
        }
    }
}
