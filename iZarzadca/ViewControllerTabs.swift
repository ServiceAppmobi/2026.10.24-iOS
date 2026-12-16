//
//  ViewControllerTabs.swift
//  ServiceApp (iOS 15+, Swift 5 — redesigned bottom navigation)
//
//  - The system UITabBar is hidden; ServiceAppBottomBar draws the tabs (active tab = blue→cyan gradient pill)
//  - NO Profile tab in bottom bar (Profile lives ONLY in the Side Drawer Menu!)
//  - Unwraps legacy BannerViewController wrappers so every tab fills 100% edge-to-edge full screen
//  - Tab 0: Nowe zlecenie / Request (OrderServiceStep1ViewController)
//  - Tab 1: Moje zlecenia / My orders (MyOrdersViewController)
//  - Tab 2: Zapytania / Enquiry (MyServicesViewController — Service Providers only)
//  - Tab 3: Recepcjonistka (ReceptionistViewController)
//

import UIKit
import KeychainSwift
import Alamofire
import SwiftyJSON

/// Bottom navigation of the redesign: equal-width tabs, the active one filled with the brand gradient.
final class ServiceAppBottomBar: UIView {

    struct Item {
        let title: String
        let symbolName: String
    }

    /// Height of the bar above the bottom safe area.
    static let contentHeight: CGFloat = 64

    var onSelect: ((Int) -> Void)?

    private let stack = UIStackView()
    private var tabs: [TabControl] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .white

        let topLine = UIView()
        topLine.backgroundColor = DK.tile
        topLine.translatesAutoresizingMaskIntoConstraints = false
        addSubview(topLine)

        stack.axis = .horizontal
        stack.distribution = .fillEqually
        stack.spacing = 4
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            topLine.topAnchor.constraint(equalTo: topAnchor),
            topLine.leadingAnchor.constraint(equalTo: leadingAnchor),
            topLine.trailingAnchor.constraint(equalTo: trailingAnchor),
            topLine.heightAnchor.constraint(equalToConstant: 1),

            stack.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            stack.leadingAnchor.constraint(equalTo: safeAreaLayoutGuide.leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: safeAreaLayoutGuide.trailingAnchor, constant: -8),
            stack.heightAnchor.constraint(equalToConstant: Self.contentHeight - 14)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setItems(_ items: [Item], selectedIndex: Int) {
        tabs.forEach { $0.removeFromSuperview() }
        tabs = items.enumerated().map { index, item in
            let tab = TabControl(item: item)
            tab.tag = index
            tab.addTarget(self, action: #selector(tabTapped(_:)), for: .touchUpInside)
            stack.addArrangedSubview(tab)
            return tab
        }
        setSelectedIndex(selectedIndex)
    }

    func setSelectedIndex(_ index: Int) {
        for (i, tab) in tabs.enumerated() {
            tab.isSelected = (i == index)
        }
    }

    @objc private func tabTapped(_ sender: UIControl) {
        onSelect?(sender.tag)
    }

    private final class TabControl: UIControl {

        private let gradient = DK.gradientLayer()
        private let iconView = UIImageView()
        private let titleLabel = UILabel()

        init(item: Item) {
            super.init(frame: .zero)
            isAccessibilityElement = true
            accessibilityLabel = item.title

            gradient.cornerRadius = 16
            gradient.isHidden = true
            layer.insertSublayer(gradient, at: 0)
            layer.shadowColor = DK.blue.withAlphaComponent(0.32).cgColor
            layer.shadowOffset = CGSize(width: 0, height: 4)
            layer.shadowRadius = 6

            iconView.image = UIImage(systemName: item.symbolName, withConfiguration: UIImage.SymbolConfiguration(pointSize: 17, weight: .semibold))
            iconView.contentMode = .center

            titleLabel.text = item.title
            titleLabel.font = ServiceTheme.boldFont(10)
            titleLabel.textAlignment = .center
            titleLabel.adjustsFontSizeToFitWidth = true
            titleLabel.minimumScaleFactor = 0.75

            let content = UIStackView(arrangedSubviews: [iconView, titleLabel])
            content.axis = .vertical
            content.alignment = .center
            content.spacing = 2
            content.isUserInteractionEnabled = false
            content.translatesAutoresizingMaskIntoConstraints = false
            addSubview(content)
            NSLayoutConstraint.activate([
                content.centerYAnchor.constraint(equalTo: centerYAnchor),
                content.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 4),
                content.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -4),
                titleLabel.widthAnchor.constraint(equalTo: content.widthAnchor)
            ])
            applySelection()
        }

        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            gradient.frame = bounds
            layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: 16).cgPath
        }

        override var isSelected: Bool {
            didSet { applySelection() }
        }

        private func applySelection() {
            gradient.isHidden = !isSelected
            layer.shadowOpacity = isSelected ? 1 : 0
            let color: UIColor = isSelected ? .white : DK.muted
            iconView.tintColor = color
            titleLabel.textColor = color
            accessibilityTraits = isSelected ? [.button, .selected] : .button
        }
    }
}

class ViewControllerTabs: UITabBarController {

    static weak var activeTabBar: ViewControllerTabs?
    static var cachedProfileNav: UINavigationController?

    var tabSwitch: Int?

    /// Bottom tabs in runtime order. The storyboard holds
    /// [Profile, Request, My orders, Enquiry]; viewDidLoad extracts
    /// Profile to the side drawer and appends Receptionist last, so the
    /// visible order is Request / My orders / Enquiry (providers only) /
    /// Receptionist (country-gated). Route by tab identity, never by a
    /// hardcoded index: Enquiry/Receptionist presence shifts indices.
    enum Tab {
        case request, myOrders, enquiry, receptionist
    }

    @discardableResult
    func selectTab(_ tab: Tab) -> Bool {
        let index = (viewControllers ?? []).firstIndex { vc in
            let root = (vc as? UINavigationController)?.viewControllers.first ?? vc
            switch tab {
            case .request: return root is OrderServiceStep1ViewController
            case .myOrders: return root is MyOrdersViewController
            case .enquiry: return root is MyServicesViewController
            case .receptionist: return root is ReceptionistViewController
            }
        }
        guard let index else { return false }
        selectedIndex = index
        return true
    }
    private let bottomBar = ServiceAppBottomBar()
    private var providerServicesNav: UINavigationController?
    private var receptionistNav: UINavigationController?

    /// Unwraps a storyboard tab item that may be wrapped inside a legacy BannerViewController
    static func unwrapEmbeddedNavigationController(from controller: UIViewController) -> UINavigationController? {
        if let nav = controller as? UINavigationController {
            return nav
        }
        // Trigger storyboard embed segue so children.first is instantiated
        controller.loadViewIfNeeded()
        if let nav = controller.children.first as? UINavigationController {
            nav.willMove(toParent: nil)
            nav.view.removeFromSuperview()
            nav.removeFromParent()
            return nav
        }
        return nil
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        ViewControllerTabs.activeTabBar = self
        Helper.installDesignKitHost()
        edgesForExtendedLayout = .all
        extendedLayoutIncludesOpaqueBars = true
        installBottomBar()

        // Storyboard tabBarController holds 4 BannerViewControllers wrapping:
        // [0] ProfileViewController -> extract to Side Drawer ONLY (NEVER on bottom bar!)
        // [1] OrderServiceStep1ViewController -> Bottom Tab 0 (Nowe zlecenie)
        // [2] MyOrdersViewController -> Bottom Tab 1 (Moje zlecenia)
        // [3] MyServicesViewController -> Bottom Tab 2 (Zapytania — Service Providers only)
        let rawTabs = self.viewControllers ?? []
        var cleanTabs: [UIViewController] = []

        for tabVC in rawTabs {
            if let nav = Self.unwrapEmbeddedNavigationController(from: tabVC) {
                let root = nav.viewControllers.first
                if root is ProfileViewController {
                    ViewControllerTabs.cachedProfileNav = nav
                    continue
                }
                if root is MyServicesViewController {
                    providerServicesNav = nav
                }
                cleanTabs.append(nav)
            } else {
                cleanTabs.append(tabVC)
            }
        }

        // Remove Enquiry tab for Customer accounts
        if AccountType(rawValue: Helper.accountTypeId) == .Customer,
           let servicesNav = providerServicesNav,
           let idx = cleanTabs.firstIndex(of: servicesNav) {
            cleanTabs.remove(at: idx)
        }

        // Rightmost bottom tab: "Receptionist" — shown ONLY when the user's
        // country has AI Receptionist = Yes in Dynamics (Country/new_panstwo,
        // field new_aireceptionist), reported by Account/GetUserData as
        // aiReceptionist. Hidden by default for every country until confirmed.
        let recNav = UINavigationController(rootViewController: ReceptionistViewController())
        self.receptionistNav = recNav

        self.setViewControllers(cleanTabs, animated: false)
        rebuildBottomBar()

        if let tabSwitch = self.tabSwitch, tabSwitch >= 0, tabSwitch < (self.viewControllers?.count ?? 0) {
            self.selectedIndex = tabSwitch
        } else {
            self.selectedIndex = 0
        }

        // Since Profile is no longer Tab 0, fetch user profile & community membership here on startup
        refreshUserContext()
        NotificationCenter.default.addObserver(self, selector: #selector(handleLanguageChanged), name: ServiceAppI18n.languageDidChangeNotification, object: nil)
    }

    @objc private func handleLanguageChanged() {
        rebuildBottomBar()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if let reveal = revealViewController() {
            SideDrawer.shared.attach(to: reveal)
        }
        Helper.refreshGeofenceOverflowMenus(in: self)
        ServiceAppNotificationManager.shared.flushPendingTapIfNeeded(tabs: self)
        ServiceAppNotificationManager.shared.presentPrePermissionPromptIfNeeded(from: self)
    }

    override var selectedIndex: Int {
        didSet { bottomBar.setSelectedIndex(selectedIndex) }
    }

    override var selectedViewController: UIViewController? {
        didSet { bottomBar.setSelectedIndex(selectedIndex) }
    }

    private func installBottomBar() {
        tabBar.isHidden = true
        if #available(iOS 18.0, *) {
            setTabBarHidden(true, animated: false)
        }

        bottomBar.onSelect = { [weak self] index in
            guard let self = self else { return }
            if index == self.selectedIndex {
                (self.selectedViewController as? UINavigationController)?.popToRootViewController(animated: true)
            } else {
                self.selectedIndex = index
            }
        }
        bottomBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(bottomBar)
        NSLayoutConstraint.activate([
            bottomBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bottomBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bottomBar.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            bottomBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -ServiceAppBottomBar.contentHeight)
        ])
    }

    private func rebuildBottomBar() {
        var items: [ServiceAppBottomBar.Item] = []
        for vc in viewControllers ?? [] {
            // The system tab bar is hidden, so each tab reserves room for the custom bar itself.
            vc.additionalSafeAreaInsets = UIEdgeInsets(top: 0, left: 0, bottom: ServiceAppBottomBar.contentHeight, right: 0)

            let root = (vc as? UINavigationController)?.viewControllers.first ?? vc
            if root is OrderServiceStep1ViewController {
                items.append(.init(title: ServiceAppI18n.tr("tab_request"), symbolName: "doc.text"))
            } else if root is MyOrdersViewController {
                items.append(.init(title: ServiceAppI18n.tr("tab_my_orders"), symbolName: "list.bullet"))
            } else if root is MyServicesViewController {
                items.append(.init(title: ServiceAppI18n.tr("tab_enquiry"), symbolName: "mappin.and.ellipse"))
            } else if root is ReceptionistViewController {
                items.append(.init(title: DK.tr("Recepcjonistka", "Receptionist"), symbolName: "headphones"))
            } else {
                items.append(.init(title: vc.title ?? "", symbolName: "circle"))
            }
        }
        bottomBar.setItems(items, selectedIndex: selectedIndex)
        view.bringSubviewToFront(bottomBar)
    }

    private func updateProviderTabVisibility() {
        guard let servicesNav = providerServicesNav else { return }
        var vcs = self.viewControllers ?? []
        let isCustomer = (AccountType(rawValue: Helper.accountTypeId) == .Customer)
        let hasServicesTab = vcs.contains(servicesNav)

        if isCustomer && hasServicesTab {
            vcs.removeAll { $0 === servicesNav }
            setViewControllers(vcs, animated: false)
            rebuildBottomBar()
        } else if !isCustomer && !hasServicesTab {
            // Insert Enquiry before rightmost Recepcjonistka tab
            if let recNav = receptionistNav, let recIdx = vcs.firstIndex(of: recNav) {
                vcs.insert(servicesNav, at: recIdx)
            } else {
                vcs.append(servicesNav)
            }
            setViewControllers(vcs, animated: false)
            rebuildBottomBar()
        }

        Helper.refreshGeofenceOverflowMenus(in: self)
    }

    private func updateReceptionistTabVisibility(enabled: Bool) {
        guard let recNav = receptionistNav else { return }
        var vcs = self.viewControllers ?? []
        if enabled && !vcs.contains(recNav) {
            vcs.append(recNav)
            setViewControllers(vcs, animated: false)
            rebuildBottomBar()
        } else if !enabled && vcs.contains(recNav) {
            if selectedViewController === recNav { selectedIndex = 0 }
            vcs.removeAll { $0 === recNav }
            setViewControllers(vcs, animated: false)
            rebuildBottomBar()
        }
    }

    private func refreshUserContext() {
        guard let token = Helper.getToken() else { return }
        let headers: HTTPHeaders = ["Authorization": token]

        if let userURL = IZURL.getUserDataEndpoint {
            AlamofireSessionManager.sharedInstance
                .request(userURL, method: .get, headers: headers)
                .responseJSON { [weak self] response in
                    guard response.result.isSuccess,
                          response.response?.statusCode == 200,
                          let data = response.result.value else { return }
                    let user = User(JSON(data))
                    let aiReceptionistEnabled = JSON(data)["aiReceptionist"].boolValue
                        || JSON(data)["AiReceptionist"].boolValue
                    if !user.accountType.isEmpty {
                        Helper.saveAccountTypeId(user.accountType)
                    }
                    if let archived = try? NSKeyedArchiver.archivedData(withRootObject: user, requiringSecureCoding: false) {
                        Helper.saveUserData(archived)
                    }
                    DispatchQueue.main.async {
                        guard let self = self else { return }
                        self.updateProviderTabVisibility()
                        self.updateReceptionistTabVisibility(enabled: aiReceptionistEnabled)
                        if AccountType(rawValue: Helper.accountTypeId) == .ServiceProvider {
                            ArrivalTrackingManager.shared.startPeriodicReconciliation()
                            ArrivalTrackingManager.shared.presentConsentIfNeeded(from: self)
                        }
                    }
                }
        }

        if let communityURL = IZURL.checkIfCommunityMemberEndPoint {
            AlamofireSessionManager.sharedInstance
                .request(communityURL, method: .get, headers: headers)
                .responseString { [weak self] response in
                    if response.result.isSuccess,
                       response.response?.statusCode == 200,
                       let val = response.result.value {
                        Helper.saveIsCommunityMember(val)
                    }
                }
        }

        AppDelegate.getAppDelegate().syncPushTokenWithBackendIfLoggedIn()
    }
}
