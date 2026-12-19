//
//  ServiceThemeRedesign.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 Visual Redesign)
//
//  Implements the exact ServiceApp 1.4.50 visual language:
//  - Glowing dark-blue ServiceApp modal cards (navy gradient + cyan rim glow)
//  - Crisp vector hexagon "S" logo badge
//  - Rotating cyan sweep-arc Loading indicator
//  - Coral-red "!" Message popup with centered royal-blue "OK" pill
//  - Payment / Choice modal popup
//  - Modern Date Picker and 24h Time Picker (HH:mm) modal popups
//

import UIKit
import MapKit
import CoreLocation
import Alamofire
import SwiftyJSON
import KeychainSwift
import EventKit
import EventKitUI

enum ServiceTheme {
    /// Top navigation bar cyan matching Android 1.4.50 (#10C4F7)
    static let navCyan = UIColor(red: 16/255.0, green: 196/255.0, blue: 247/255.0, alpha: 1.0)
    /// Primary royal blue CTA pill / bottom action button (#2152E5)
    static let royalBlue = UIColor(red: 33/255.0, green: 82/255.0, blue: 229/255.0, alpha: 1.0)
    /// Accent cyan for icons & highlights (#00B4EE)
    static let accentCyan = UIColor(red: 0/255.0, green: 180/255.0, blue: 238/255.0, alpha: 1.0)
    /// Glowing card gradient top (#071538)
    static let cardTopNavy = UIColor(red: 7/255.0, green: 21/255.0, blue: 56/255.0, alpha: 1.0)
    /// Glowing card gradient bottom (#0E347C)
    static let cardBottomNavy = UIColor(red: 14/255.0, green: 52/255.0, blue: 124/255.0, alpha: 1.0)
    /// Glowing card rim cyan (#38CFFF)
    static let cardRimCyan = UIColor(red: 56/255.0, green: 207/255.0, blue: 255/255.0, alpha: 0.78)
    /// Coral-red alert badge (#FF6464)
    static let coralAlert = UIColor(red: 255/255.0, green: 100/255.0, blue: 100/255.0, alpha: 1.0)
    /// Soft body text on dark cards (#DCE8FA)
    static let cardBodyText = UIColor(red: 220/255.0, green: 232/255.0, blue: 250/255.0, alpha: 1.0)
    /// Subtitle text on dark cards (#9CB8E6)
    static let cardSubtitleText = UIColor(red: 156/255.0, green: 184/255.0, blue: 230/255.0, alpha: 1.0)
    /// Subtle divider line inside dark cards
    static let cardDivider = UIColor(red: 112/255.0, green: 180/255.0, blue: 255/255.0, alpha: 0.22)
    /// Soft gray label on white screens
    static let fieldLabelGray = UIColor(red: 130/255.0, green: 138/255.0, blue: 150/255.0, alpha: 1.0)
    /// Subtle border gray on white screens
    static let fieldBorderGray = UIColor(red: 214/255.0, green: 220/255.0, blue: 228/255.0, alpha: 1.0)

    // MARK: - Android Material 3 Design Tokens (from AppTheme.kt + colors.xml + bg_*.xml)
    static let m3Primary = UIColor(red: 6/255.0, green: 75/255.0, blue: 238/255.0, alpha: 1.0)          // #064BEE
    static let m3PrimaryContainer = UIColor(red: 228/255.0, green: 234/255.0, blue: 255/255.0, alpha: 1.0) // #E4EAFF
    static let m3OnPrimaryContainer = UIColor(red: 0/255.0, green: 62/255.0, blue: 210/255.0, alpha: 1.0)  // #003ED2
    static let m3Secondary = UIColor(red: 80/255.0, green: 97/255.0, blue: 142/255.0, alpha: 1.0)      // #50618E
    static let m3SecondaryContainer = UIColor(red: 240/255.0, green: 242/255.0, blue: 252/255.0, alpha: 1.0) // #F0F2FC
    static let m3Background = UIColor(red: 248/255.0, green: 248/255.0, blue: 254/255.0, alpha: 1.0)   // #F8F8FE
    static let m3Surface = UIColor.white                                                               // #FFFFFF
    static let m3SurfaceVariant = UIColor(red: 245/255.0, green: 246/255.0, blue: 255/255.0, alpha: 1.0) // #F5F6FF
    static let m3OnSurface = UIColor(red: 13/255.0, green: 28/255.0, blue: 59/255.0, alpha: 1.0)       // #0D1C3B
    static let m3OnSurfaceVariant = UIColor(red: 69/255.0, green: 85/255.0, blue: 123/255.0, alpha: 1.0) // #45557B
    static let m3Outline = UIColor(red: 203/255.0, green: 210/255.0, blue: 231/255.0, alpha: 1.0)      // #CBD2E7
    static let m3Error = UIColor(red: 186/255.0, green: 26/255.0, blue: 26/255.0, alpha: 1.0)          // #BA1A1A

    static let androidMain = UIColor(red: 63/255.0, green: 156/255.0, blue: 255/255.0, alpha: 1.0)     // #3F9CFF
    static let androidMainTr50 = UIColor(red: 63/255.0, green: 156/255.0, blue: 255/255.0, alpha: 0.50) // #803F9CFF
    static let androidSky = UIColor(red: 107/255.0, green: 198/255.0, blue: 254/255.0, alpha: 1.0)     // #6BC6FE
    static let androidGrey1 = UIColor(red: 147/255.0, green: 156/255.0, blue: 176/255.0, alpha: 1.0)   // #939CB0
    static let androidText1 = UIColor(red: 60/255.0, green: 60/255.0, blue: 96/255.0, alpha: 1.0)      // #3C3C60
    static let androidText2 = UIColor(red: 112/255.0, green: 118/255.0, blue: 140/255.0, alpha: 1.0)  // #70768C
    static let androidDarkText = UIColor(red: 51/255.0, green: 50/255.0, blue: 58/255.0, alpha: 1.0)   // #33323A
    static let androidLineColor = UIColor(red: 226/255.0, green: 226/255.0, blue: 226/255.0, alpha: 1.0) // #E2E2E2
    static let androidStroke = UIColor(red: 188/255.0, green: 188/255.0, blue: 188/255.0, alpha: 1.0)  // #BCBCBC
    static let androidBtTextBlue = UIColor(red: 25/255.0, green: 157/255.0, blue: 220/255.0, alpha: 1.0) // #199DDC
    static let androidInputBg = UIColor(red: 248/255.0, green: 248/255.0, blue: 252/255.0, alpha: 1.0) // #F8F8FC
    static let androidBlueBg = UIColor(red: 230/255.0, green: 240/255.0, blue: 254/255.0, alpha: 1.0)  // #E6F0FE
    static let androidRed = UIColor(red: 235/255.0, green: 67/255.0, blue: 53/255.0, alpha: 1.0)       // #EB4335
    static let androidRedBg = UIColor(red: 243/255.0, green: 209/255.0, blue: 207/255.0, alpha: 1.0)   // #F3D1CF

    static let androidLoginStart = UIColor(red: 2/255.0, green: 127/255.0, blue: 238/255.0, alpha: 1.0) // #027FEE
    static let androidLoginEnd = UIColor(red: 44/255.0, green: 198/255.0, blue: 242/255.0, alpha: 1.0)  // #2CC6F2
    static let androidRegisterStart = UIColor(red: 44/255.0, green: 64/255.0, blue: 154/255.0, alpha: 1.0) // #2C409A
    static let androidRegisterEnd = UIColor(red: 35/255.0, green: 49/255.0, blue: 116/255.0, alpha: 1.0)   // #233174

    /// Creates a Material 3 white rounded card matching Android CardView (10dp or 20dp radius, crisp elevation shadow)
    static func makeMaterialCard(cornerRadius: CGFloat = 20) -> UIView {
        let card = UIView()
        card.backgroundColor = m3Surface
        card.layer.cornerRadius = cornerRadius
        card.layer.shadowColor = UIColor(red: 13/255.0, green: 28/255.0, blue: 59/255.0, alpha: 1.0).cgColor
        card.layer.shadowOpacity = 0.08
        card.layer.shadowRadius = 8
        card.layer.shadowOffset = CGSize(width: 0, height: 2)
        card.translatesAutoresizingMaskIntoConstraints = false
        return card
    }

    /// Exact Android 1.4.50 Poppins font family
    static func boldFont(_ size: CGFloat) -> UIFont {
        UIFont(name: "Poppins-Bold", size: size) ?? UIFont.systemFont(ofSize: size, weight: .bold)
    }

    static func semiboldFont(_ size: CGFloat) -> UIFont {
        UIFont(name: "Poppins-SemiBold", size: size) ?? UIFont.systemFont(ofSize: size, weight: .semibold)
    }

    static func semiBoldFont(_ size: CGFloat) -> UIFont {
        semiboldFont(size)
    }

    static func mediumFont(_ size: CGFloat) -> UIFont {
        UIFont(name: "Poppins-Medium", size: size) ?? UIFont.systemFont(ofSize: size, weight: .medium)
    }

    static func regularFont(_ size: CGFloat) -> UIFont {
        UIFont(name: "Poppins-Regular", size: size) ?? UIFont.systemFont(ofSize: size, weight: .regular)
    }

    /// Styles UISegmentedControl to match the bottom menu pill style (Poppins-Bold, r=16, blue glow shadow)
    static func styleAndroidTabControl(_ control: UISegmentedControl) {
        let normalAttrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: DK.muted,
            .font: boldFont(12)
        ]
        let selectedAttrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: UIColor.white,
            .font: boldFont(12)
        ]
        control.setTitleTextAttributes(normalAttrs, for: .normal)
        control.setTitleTextAttributes(selectedAttrs, for: .selected)
        control.setTitleTextAttributes(selectedAttrs, for: .highlighted)
        // White track like the bottom bar. The selected pill itself is drawn by
        // ServiceAppPillSegmentedControl (gradient layer inset inside the segment,
        // exactly like ServiceAppBottomBar tabs) — a stretched background image
        // filled the whole segment with square edges and no shadow.
        control.backgroundColor = .white
        control.selectedSegmentTintColor = .clear
        control.tintColor = .clear
        let clear = UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1)).image { ctx in
            UIColor.clear.setFill(); ctx.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
        }
        for state: UIControl.State in [.normal, .selected, .highlighted, .disabled] {
            control.setBackgroundImage(clear, for: state, barMetrics: .default)
        }
        for left: UIControl.State in [.normal, .selected, .highlighted, .disabled] {
            for right: UIControl.State in [.normal, .selected, .highlighted, .disabled] {
                control.setDividerImage(clear, forLeftSegmentState: left, rightSegmentState: right, barMetrics: .default)
            }
        }
        control.layer.cornerRadius = 0
        control.layer.masksToBounds = false
        control.layer.shadowOpacity = 0
        // Inset from screen edges like the content below (storyboard pins full-width).
        // Storyboard stores the trailing constraint reversed
        // (superview.trailing = control.trailing + constant), so the sign depends
        // on which item is the control; setting -16 unconditionally pushed the
        // control 16pt past the right edge and clipped the last segment.
        if let sv = control.superview {
            for c in sv.constraints where c.firstItem === control || c.secondItem === control {
                if c.firstItem === control && c.firstAttribute == .leading { c.constant = 16 }
                if c.secondItem === control && c.secondAttribute == .leading { c.constant = -16 }
                if c.firstItem === control && c.firstAttribute == .trailing { c.constant = -16 }
                if c.secondItem === control && c.secondAttribute == .trailing { c.constant = 16 }
            }
        }
        (control as? ServiceAppPillSegmentedControl)?.refreshPill(animated: false)
    }

    /// Styles a UIButton to match the unified bottom-bar visual style (#2F80FF -> #00C6FF, r=16, Poppins-Bold, blueGlow shadow)
    static func styleAndroidGradientButton(_ button: UIButton, height: CGFloat? = nil) {
        button.setBackgroundImage(nil, for: .normal)
        button.backgroundColor = .clear
        button.setTitleColor(.white, for: .normal)
        button.titleLabel?.font = boldFont(15)
        button.layer.cornerRadius = 16
        button.clipsToBounds = false
        button.layer.shadowColor = DK.blue.withAlphaComponent(0.32).cgColor
        button.layer.shadowOffset = CGSize(width: 0, height: 4)
        button.layer.shadowRadius = 6
        button.layer.shadowOpacity = 1.0
        if let h = height {
            button.heightAnchor.constraint(equalToConstant: h).isActive = true
        }
        button.layer.sublayers?.removeAll(where: { $0.name == "sa_android_grad" })
        button.subviews
            .filter { $0 is ServiceAppGradientBackgroundView }
            .forEach { $0.removeFromSuperview() }
        // CALayer has no autoresizingMask on iOS (that is macOS AppKit), so a
        // bare gradient sublayer does not follow the button's bounds. Host the
        // gradient in a view pinned to the button's edges instead: Auto Layout
        // resizes it with the button, and its CAGradientLayer backing layer
        // always fills the view.
        let gradView = ServiceAppGradientBackgroundView()
        button.insertSubview(gradView, at: 0)
        NSLayoutConstraint.activate([
            gradView.topAnchor.constraint(equalTo: button.topAnchor),
            gradView.bottomAnchor.constraint(equalTo: button.bottomAnchor),
            gradView.leadingAnchor.constraint(equalTo: button.leadingAnchor),
            gradView.trailingAnchor.constraint(equalTo: button.trailingAnchor)
        ])
    }

    /// Updates gradient corner radius & shadow path on layout pass for buttons styled via styleAndroidGradientButton.
    /// The gradient itself needs no frame update: it is edge-pinned (see above).
    static func refreshAndroidGradientFrame(_ button: UIButton) {
        let r = min(16, button.bounds.height > 0 ? button.bounds.height / 2 : 16)
        button.layer.cornerRadius = r
        if let gradView = button.subviews.first(where: { $0 is ServiceAppGradientBackgroundView }) {
            gradView.layer.cornerRadius = r
        } else if let grad = button.layer.sublayers?.first(where: { $0.name == "sa_android_grad" }),
                  button.bounds.width > 0 && button.bounds.height > 0 {
            grad.frame = button.bounds
            grad.cornerRadius = r
        }
        if button.bounds.width > 0 && button.bounds.height > 0 {
            button.layer.shadowPath = UIBezierPath(roundedRect: button.bounds, cornerRadius: r).cgPath
        }
    }

    /// Creates a self-sizing unified GradientButton (#2F80FF -> #00C6FF, r=16, Poppins-Bold, blueGlow shadow)
    static func makeAndroidGradientButton(title: String, height: CGFloat = 50) -> ServiceAppGradientButton {
        let btn = ServiceAppGradientButton(type: .system)
        btn.setTitle(title, for: .normal)
        btn.translatesAutoresizingMaskIntoConstraints = false
        btn.heightAnchor.constraint(equalToConstant: height).isActive = true
        return btn
    }

    /// Builds a top-navigation-bar button matching the bottom menu's rounded pill shape, Poppins-Bold font, and blue drop shadow on a pure white bar.
    static func makeTopBarPillItem(
        image: UIImage?,
        title: String? = nil,
        filled: Bool = false,
        accessibilityLabel: String? = nil,
        target: Any? = nil,
        action: Selector? = nil,
        menu: UIMenu? = nil
    ) -> UIBarButtonItem {
        let btn = ServiceAppTopBarButton(image: image, title: title, filled: filled)
        if let accessibilityLabel { btn.accessibilityLabel = accessibilityLabel }
        if let target, let action {
            btn.addTarget(target, action: action, for: .touchUpInside)
        }
        if let menu {
            btn.attachMenu(menu)
        }
        let barItem = UIBarButtonItem(customView: btn)
        if #available(iOS 26.0, *) {
            barItem.hidesSharedBackground = true
        }
        return barItem
    }

    /// Creates a top-bar back button matching the bottom menu pill shape, font, and glow shadow.
    static func makeAndroidBackButton(target: Any?, action: Selector) -> UIBarButtonItem {
        let cfg = UIImage.SymbolConfiguration(pointSize: 15, weight: .bold)
        let img = UIImage(systemName: "chevron.left", withConfiguration: cfg)
        return makeTopBarPillItem(
            image: img,
            accessibilityLabel: ServiceAppI18n.tr("demand_consent_back"),
            target: target,
            action: action
        )
    }

    /// Ensures UINavigationBar stays pure #FFFFFF white (never grey) with Poppins-Bold typography.
    static func applyAndroidToolbarStyle(to navController: UINavigationController?) {
        guard let bar = navController?.navigationBar else { return }
        let titleAttrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: DK.ink,
            .font: boldFont(17)
        ]
        let btnAttrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: DK.blue,
            .font: boldFont(13)
        ]
        if #available(iOS 15.0, *) {
            let appearance = UINavigationBarAppearance()
            appearance.configureWithOpaqueBackground()
            appearance.backgroundEffect = nil
            appearance.backgroundColor = .white
            appearance.shadowColor = DK.tile
            appearance.titleTextAttributes = titleAttrs
            appearance.buttonAppearance.normal.titleTextAttributes = btnAttrs
            appearance.buttonAppearance.highlighted.titleTextAttributes = btnAttrs
            appearance.doneButtonAppearance.normal.titleTextAttributes = btnAttrs
            bar.standardAppearance = appearance
            bar.scrollEdgeAppearance = appearance
            bar.compactAppearance = appearance
        }
        bar.backgroundColor = .white
        bar.barTintColor = .white
        bar.tintColor = DK.blue
        bar.titleTextAttributes = titleAttrs
    }

    /// Styles an input field/view as a white rounded card
    static func styleAndroidInputCard(_ view: UIView) {
        view.backgroundColor = m3Surface
        view.layer.cornerRadius = 14
        view.layer.borderWidth = 1
        view.layer.borderColor = DK.line.cgColor
    }

    /// Creates a rounded primary button matching the bottom menu font, 16pt rounding, and blueGlow shadow
    static func makePrimaryPillButton(title: String, height: CGFloat = 46) -> UIButton {
        let btn = UIButton(type: .system)
        btn.setTitle(title, for: .normal)
        btn.setTitleColor(.white, for: .normal)
        btn.titleLabel?.font = boldFont(14)
        btn.backgroundColor = DK.blue
        btn.layer.cornerRadius = min(16, height / 2.0)
        btn.clipsToBounds = false
        btn.layer.shadowColor = DK.blueGlow.cgColor
        btn.layer.shadowOpacity = 1.0
        btn.layer.shadowRadius = 6
        btn.layer.shadowOffset = CGSize(width: 0, height: 4)
        btn.translatesAutoresizingMaskIntoConstraints = false
        btn.heightAnchor.constraint(equalToConstant: height).isActive = true
        return btn
    }

    /// Creates a secondary button matching the bottom menu font, 16pt rounding, and background shadow
    static func makeSecondaryDarkButton(title: String, height: CGFloat = 44) -> UIButton {
        let btn = UIButton(type: .system)
        btn.setTitle(title, for: .normal)
        btn.setTitleColor(cardBodyText, for: .normal)
        btn.titleLabel?.font = boldFont(14)
        btn.backgroundColor = UIColor.white.withAlphaComponent(0.12)
        btn.layer.cornerRadius = min(16, height / 2.0)
        btn.layer.borderWidth = 1
        btn.layer.borderColor = cardRimCyan.withAlphaComponent(0.45).cgColor
        btn.clipsToBounds = false
        btn.layer.shadowColor = UIColor.black.cgColor
        btn.layer.shadowOpacity = 0.22
        btn.layer.shadowRadius = 6
        btn.layer.shadowOffset = CGSize(width: 0, height: 4)
        btn.translatesAutoresizingMaskIntoConstraints = false
        btn.heightAnchor.constraint(equalToConstant: height).isActive = true
        return btn
    }

    /// Resolves the active key window across iOS 15+ scenes and legacy AppDelegate windows
    static var keyWindow: UIWindow? {
        if #available(iOS 15.0, *) {
            for scene in UIApplication.shared.connectedScenes {
                if let windowScene = scene as? UIWindowScene {
                    if let key = windowScene.windows.first(where: { $0.isKeyWindow }) {
                        return key
                    }
                    if let first = windowScene.windows.first {
                        return first
                    }
                }
            }
        }
        return UIApplication.shared.windows.first(where: { $0.isKeyWindow }) ?? AppDelegate.getAppDelegate().window
    }
}

// MARK: - Android 1.4.50 Self-Updating Gradient CTA Button (bg_login_btn)

/// Top-navigation-bar button styled identically to `ServiceAppBottomBar` tabs:
/// explicit `UIImageView` + `UILabel` above the rounded pill layer so icons NEVER get covered,
/// with outer padding so `UINavigationBar` never clips the visible drop shadow.
final class ServiceAppTopBarButton: UIControl {
    private let pillView = UIView()
    private let gradLayer = DK.gradientLayer()
    private let iconView = UIImageView()
    private let textLabel = UILabel()
    private let menuTriggerButton = UIButton(type: .system)
    private let restingFilled: Bool

    init(image: UIImage?, title: String? = nil, filled: Bool = false) {
        self.restingFilled = filled
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = .clear
        clipsToBounds = false
        isAccessibilityElement = true
        accessibilityTraits = .button

        let corner: CGFloat = 12
        pillView.isUserInteractionEnabled = false
        pillView.clipsToBounds = false
        pillView.layer.cornerRadius = corner
        pillView.layer.shadowColor = DK.blue.withAlphaComponent(0.30).cgColor
        pillView.layer.shadowOffset = CGSize(width: 0, height: 3)
        pillView.layer.shadowRadius = 5.5
        pillView.layer.shadowOpacity = 1.0

        gradLayer.cornerRadius = corner
        pillView.layer.insertSublayer(gradLayer, at: 0)
        pillView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(pillView)

        iconView.image = image?.withRenderingMode(.alwaysTemplate)
        iconView.contentMode = .scaleAspectFit
        iconView.isHidden = (image == nil)
        iconView.setContentHuggingPriority(.required, for: .horizontal)

        textLabel.text = title
        textLabel.font = ServiceTheme.boldFont(12)
        textLabel.isHidden = (title ?? "").isEmpty

        let stack = UIStackView(arrangedSubviews: [iconView, textLabel])
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = 5
        stack.isUserInteractionEnabled = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        pillView.addSubview(stack)

        let hasTitle = !(title ?? "").isEmpty
        NSLayoutConstraint.activate([
            pillView.topAnchor.constraint(equalTo: topAnchor, constant: 3),
            pillView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -5),
            pillView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 2),
            pillView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -2),
            pillView.heightAnchor.constraint(equalToConstant: 34)
        ])

        if hasTitle {
            NSLayoutConstraint.activate([
                stack.leadingAnchor.constraint(equalTo: pillView.leadingAnchor, constant: 11),
                stack.trailingAnchor.constraint(equalTo: pillView.trailingAnchor, constant: -11),
                stack.centerYAnchor.constraint(equalTo: pillView.centerYAnchor)
            ])
        } else {
            NSLayoutConstraint.activate([
                pillView.widthAnchor.constraint(equalToConstant: 36),
                stack.centerXAnchor.constraint(equalTo: pillView.centerXAnchor),
                stack.centerYAnchor.constraint(equalTo: pillView.centerYAnchor),
                iconView.widthAnchor.constraint(equalToConstant: 18),
                iconView.heightAnchor.constraint(equalToConstant: 18)
            ])
        }

        applyVisualState(active: restingFilled)
    }

    func attachMenu(_ menu: UIMenu) {
        menuTriggerButton.menu = menu
        menuTriggerButton.showsMenuAsPrimaryAction = true
        menuTriggerButton.backgroundColor = .clear
        menuTriggerButton.translatesAutoresizingMaskIntoConstraints = false
        addSubview(menuTriggerButton)
        NSLayoutConstraint.activate([
            menuTriggerButton.topAnchor.constraint(equalTo: topAnchor),
            menuTriggerButton.bottomAnchor.constraint(equalTo: bottomAnchor),
            menuTriggerButton.leadingAnchor.constraint(equalTo: leadingAnchor),
            menuTriggerButton.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isHighlighted: Bool {
        didSet {
            applyVisualState(active: isHighlighted ? true : restingFilled)
        }
    }

    private func applyVisualState(active: Bool) {
        gradLayer.isHidden = !active
        pillView.backgroundColor = active ? .clear : .white
        pillView.layer.borderWidth = active ? 0 : 1
        pillView.layer.borderColor = DK.tile.cgColor
        let fg: UIColor = active ? .white : DK.blue
        iconView.tintColor = fg
        textLabel.textColor = fg
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        gradLayer.frame = pillView.bounds
        if pillView.bounds.width > 0 && pillView.bounds.height > 0 {
            pillView.layer.shadowPath = UIBezierPath(roundedRect: pillView.bounds, cornerRadius: pillView.layer.cornerRadius).cgPath
        }
        CATransaction.commit()
    }
}


/// Top segmented menu (Enquiry / My orders) drawn exactly like the bottom bar:
/// white track, selected segment is a #2F80FF -> #00C6FF gradient pill inset
/// inside its segment (r=16, blue shadow offset 4 / radius 6), unselected
/// titles muted. Native segment backgrounds are cleared in
/// `ServiceTheme.styleAndroidTabControl`; this class only positions the pill.
final class ServiceAppPillSegmentedControl: UISegmentedControl {
    private let pillView = UIView()
    private let pillGradient = DK.gradientLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    override init(items: [Any]?) {
        super.init(items: items)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    private func commonInit() {
        backgroundColor = .white
        pillView.isUserInteractionEnabled = false
        pillView.backgroundColor = .clear
        pillView.layer.cornerRadius = 16
        pillView.layer.shadowColor = DK.blue.withAlphaComponent(0.32).cgColor
        pillView.layer.shadowOffset = CGSize(width: 0, height: 4)
        pillView.layer.shadowRadius = 6
        pillView.layer.shadowOpacity = 1
        pillGradient.cornerRadius = 16
        pillView.layer.insertSublayer(pillGradient, at: 0)
        insertSubview(pillView, at: 0)
        addTarget(self, action: #selector(selectionChanged), for: .valueChanged)
    }

    @objc private func selectionChanged() {
        refreshPill(animated: true)
    }

    func refreshPill(animated: Bool) {
        guard numberOfSegments > 0, bounds.width > 0, bounds.height > 0,
              selectedSegmentIndex >= 0, selectedSegmentIndex < numberOfSegments else {
            pillView.isHidden = true
            return
        }
        pillView.isHidden = false
        let segmentWidth = bounds.width / CGFloat(numberOfSegments)
        let segmentRect = CGRect(x: segmentWidth * CGFloat(selectedSegmentIndex),
                                 y: 0, width: segmentWidth, height: bounds.height)
        // Same spacing as the bottom bar stack (4pt between pills, pill height
        // fills the track minus a small vertical inset).
        let pillRect = segmentRect.insetBy(dx: 2, dy: 3)
        let apply = {
            self.pillView.frame = pillRect
            self.pillGradient.frame = self.pillView.bounds
            self.pillView.layer.shadowPath =
                UIBezierPath(roundedRect: self.pillView.bounds, cornerRadius: 16).cgPath
        }
        if animated {
            UIView.animate(withDuration: 0.2, animations: apply)
        } else {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            apply()
            CATransaction.commit()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        // Keep the pill behind the segment titles (native backgrounds are clear).
        sendSubviewToBack(pillView)
        refreshPill(animated: false)
    }
}

/// Gradient background for plain (e.g. storyboard) UIButtons styled via
/// `ServiceTheme.styleAndroidGradientButton`. The view's backing layer is the
/// gradient, so pinning the view to the button's edges keeps the gradient
/// exactly button-sized at all times — the iOS-correct replacement for the
/// macOS-only `CALayer.autoresizingMask`.
final class ServiceAppGradientBackgroundView: UIView {
    override class var layerClass: AnyClass { CAGradientLayer.self }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = .clear
        let template = DK.gradientLayer()
        guard let gradient = layer as? CAGradientLayer else { return }
        gradient.name = "sa_android_grad"
        gradient.colors = template.colors
        gradient.locations = template.locations
        gradient.startPoint = template.startPoint
        gradient.endPoint = template.endPoint
        gradient.type = template.type
        gradient.cornerRadius = 16
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

final class ServiceAppGradientButton: UIButton {
    private let gradLayer = DK.gradientLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    private func commonInit() {
        setTitleColor(.white, for: .normal)
        titleLabel?.font = ServiceTheme.boldFont(15)
        layer.cornerRadius = 16
        gradLayer.cornerRadius = 16
        clipsToBounds = false
        layer.shadowColor = DK.blue.withAlphaComponent(0.32).cgColor
        layer.shadowOffset = CGSize(width: 0, height: 4)
        layer.shadowRadius = 6
        layer.shadowOpacity = 1.0
        layer.insertSublayer(gradLayer, at: 0)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let r = min(16, bounds.height > 0 ? bounds.height / 2 : 16)
        layer.cornerRadius = r
        gradLayer.cornerRadius = r
        gradLayer.frame = bounds
        if bounds.width > 0 && bounds.height > 0 {
            layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: r).cgPath
        }
    }
}

// MARK: - Original ServiceApp Glossy 3D Hexagon Logo Badge

final class ServiceAppLogoBadgeView: UIView {
    private let logoImageView = UIImageView()

    /// Original ServiceApp logo provided by Pawel (transparent PNG stored as
    /// bundle resource serviceapp_logo.b64 because the GitHub connector cannot
    /// push binary assets; UIImage(named:) takes precedence if an asset
    /// catalog image is added later).
    private static let originalLogoImage: UIImage? = {
        if let named = UIImage(named: "serviceapp_logo") { return named }
        guard let url = Bundle.main.url(forResource: "serviceapp_logo", withExtension: "b64"),
              let text = try? String(contentsOf: url, encoding: .utf8),
              let data = Data(base64Encoded: text.trimmingCharacters(in: .whitespacesAndNewlines))
        else { return nil }
        return UIImage(data: data)
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        backgroundColor = .clear
        logoImageView.image = Self.originalLogoImage
        logoImageView.contentMode = .scaleAspectFit
        logoImageView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(logoImageView)
        NSLayoutConstraint.activate([
            logoImageView.topAnchor.constraint(equalTo: topAnchor),
            logoImageView.bottomAnchor.constraint(equalTo: bottomAnchor),
            logoImageView.leadingAnchor.constraint(equalTo: leadingAnchor),
            logoImageView.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])
    }
}

// MARK: - Rotating Cyan Sweep-Arc Spinner (Matches Android 1.4.50 Loading Popup)

final class ServiceAppSweepSpinnerView: UIView {
    private let trackLayer = CAShapeLayer()
    private let arcLayer = CAShapeLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        backgroundColor = .clear

        trackLayer.fillColor = UIColor.clear.cgColor
        trackLayer.strokeColor = UIColor.white.withAlphaComponent(0.16).cgColor
        trackLayer.lineWidth = 3.5
        layer.addSublayer(trackLayer)

        arcLayer.fillColor = UIColor.clear.cgColor
        arcLayer.strokeColor = ServiceTheme.navCyan.cgColor
        arcLayer.lineWidth = 3.5
        arcLayer.lineCap = .round
        arcLayer.strokeStart = 0.0
        arcLayer.strokeEnd = 0.72
        layer.addSublayer(arcLayer)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        let radius = min(bounds.width, bounds.height) / 2.0 - 3.0
        let path = UIBezierPath(arcCenter: center, radius: radius, startAngle: -.pi / 2, endAngle: 1.5 * .pi, clockwise: true)
        trackLayer.path = path.cgPath
        arcLayer.path = path.cgPath
        arcLayer.frame = bounds
    }

    func startAnimating() {
        arcLayer.removeAnimation(forKey: "serviceapp.spin")
        let spin = CABasicAnimation(keyPath: "transform.rotation.z")
        spin.fromValue = 0
        spin.toValue = CGFloat.pi * 2.0
        spin.duration = 0.95
        spin.repeatCount = .infinity
        spin.isRemovedOnCompletion = false
        arcLayer.add(spin, forKey: "serviceapp.spin")
    }

    func stopAnimating() {
        arcLayer.removeAnimation(forKey: "serviceapp.spin")
    }
}

// MARK: - Dark-Blue Glowing ServiceApp Modal Card

final class ServiceAppPopupCardView: UIView {
    private let gradientLayer = CAGradientLayer()
    private let contentContainer = UIView()

    let headerStack = UIStackView()
    let logoBadge = ServiceAppLogoBadgeView()
    let brandLabel = UILabel()
    let dividerView = UIView()
    let bodyStack = UIStackView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = .clear

        // Outer cyan glow
        layer.shadowColor = UIColor(red: 24/255.0, green: 184/255.0, blue: 255/255.0, alpha: 1.0).cgColor
        layer.shadowOpacity = 0.52
        layer.shadowRadius = 18
        layer.shadowOffset = .zero

        // Clipped gradient container
        contentContainer.translatesAutoresizingMaskIntoConstraints = false
        contentContainer.layer.cornerRadius = 20
        contentContainer.layer.borderWidth = 1.25
        contentContainer.layer.borderColor = ServiceTheme.cardRimCyan.cgColor
        contentContainer.clipsToBounds = true
        addSubview(contentContainer)

        NSLayoutConstraint.activate([
            contentContainer.topAnchor.constraint(equalTo: topAnchor),
            contentContainer.leadingAnchor.constraint(equalTo: leadingAnchor),
            contentContainer.trailingAnchor.constraint(equalTo: trailingAnchor),
            contentContainer.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        gradientLayer.colors = [ServiceTheme.cardTopNavy.cgColor, ServiceTheme.cardBottomNavy.cgColor]
        gradientLayer.startPoint = CGPoint(x: 0.15, y: 0.0)
        gradientLayer.endPoint = CGPoint(x: 0.85, y: 1.0)
        contentContainer.layer.insertSublayer(gradientLayer, at: 0)

        // Header: Hexagon "S" + "ServiceApp"
        logoBadge.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            logoBadge.widthAnchor.constraint(equalToConstant: 28),
            logoBadge.heightAnchor.constraint(equalToConstant: 28)
        ])

        brandLabel.text = "ServiceApp"
        brandLabel.textColor = .white
        brandLabel.font = ServiceTheme.boldFont(19)

        headerStack.axis = .horizontal
        headerStack.alignment = .center
        headerStack.spacing = 10
        headerStack.translatesAutoresizingMaskIntoConstraints = false
        headerStack.addArrangedSubview(logoBadge)
        headerStack.addArrangedSubview(brandLabel)
        contentContainer.addSubview(headerStack)

        dividerView.backgroundColor = ServiceTheme.cardDivider
        dividerView.translatesAutoresizingMaskIntoConstraints = false
        contentContainer.addSubview(dividerView)

        bodyStack.axis = .vertical
        bodyStack.alignment = .fill
        bodyStack.spacing = 14
        bodyStack.translatesAutoresizingMaskIntoConstraints = false
        contentContainer.addSubview(bodyStack)

        NSLayoutConstraint.activate([
            headerStack.topAnchor.constraint(equalTo: contentContainer.topAnchor, constant: 18),
            headerStack.centerXAnchor.constraint(equalTo: contentContainer.centerXAnchor),

            dividerView.topAnchor.constraint(equalTo: headerStack.bottomAnchor, constant: 14),
            dividerView.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor, constant: 20),
            dividerView.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor, constant: -20),
            dividerView.heightAnchor.constraint(equalToConstant: 1),

            bodyStack.topAnchor.constraint(equalTo: dividerView.bottomAnchor, constant: 16),
            bodyStack.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor, constant: 20),
            bodyStack.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor, constant: -20),
            bodyStack.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor, constant: -20)
        ])
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradientLayer.frame = contentContainer.bounds
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: 20).cgPath
    }
}

// MARK: - Redesigned Message Popup (Matches Android 1.4.50 Coral-Red "!" Message Card)

final class ServiceAppMessageViewController: UIViewController {
    private let titleText: String
    private let messageText: String
    private let confirmTitle: String
    private let cancelTitle: String?
    private let showAlertBadge: Bool
    private let onConfirm: (() -> Void)?
    private let onCancel: (() -> Void)?

    init(title: String = ServiceAppI18n.tr("message_title"),
         message: String,
         confirmTitle: String = ServiceAppI18n.tr("ok"),
         cancelTitle: String? = nil,
         showAlertBadge: Bool = true,
         onConfirm: (() -> Void)? = nil,
         onCancel: (() -> Void)? = nil) {
        self.titleText = title
        self.messageText = message
        self.confirmTitle = confirmTitle
        self.cancelTitle = cancelTitle
        self.showAlertBadge = showAlertBadge
        self.onConfirm = onConfirm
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
        view.backgroundColor = UIColor.black.withAlphaComponent(0.52)

        let card = ServiceAppPopupCardView()
        view.addSubview(card)
        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            card.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            card.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, multiplier: 0.86),
            card.widthAnchor.constraint(greaterThanOrEqualToConstant: 290)
        ])

        // Title row: coral-red "!" circle + bold "Message"
        let titleRow = UIStackView()
        titleRow.axis = .horizontal
        titleRow.alignment = .center
        titleRow.spacing = 8

        let titleContainer = UIView()
        titleContainer.translatesAutoresizingMaskIntoConstraints = false
        titleRow.translatesAutoresizingMaskIntoConstraints = false
        titleContainer.addSubview(titleRow)
        NSLayoutConstraint.activate([
            titleRow.centerXAnchor.constraint(equalTo: titleContainer.centerXAnchor),
            titleRow.topAnchor.constraint(equalTo: titleContainer.topAnchor),
            titleRow.bottomAnchor.constraint(equalTo: titleContainer.bottomAnchor),
            titleRow.leadingAnchor.constraint(greaterThanOrEqualTo: titleContainer.leadingAnchor),
            titleRow.trailingAnchor.constraint(lessThanOrEqualTo: titleContainer.trailingAnchor)
        ])

        if showAlertBadge {
            let badge = UILabel()
            badge.text = "!"
            badge.textColor = .white
            badge.font = ServiceTheme.boldFont(14)
            badge.textAlignment = .center
            badge.backgroundColor = ServiceTheme.coralAlert
            badge.layer.cornerRadius = 11
            badge.clipsToBounds = true
            badge.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                badge.widthAnchor.constraint(equalToConstant: 22),
                badge.heightAnchor.constraint(equalToConstant: 22)
            ])
            titleRow.addArrangedSubview(badge)
        }

        let titleLabel = UILabel()
        titleLabel.text = titleText
        titleLabel.textColor = .white
        titleLabel.font = ServiceTheme.boldFont(18)
        titleLabel.numberOfLines = 0
        titleRow.addArrangedSubview(titleLabel)
        card.bodyStack.addArrangedSubview(titleContainer)

        let msgLabel = UILabel()
        msgLabel.text = messageText
        msgLabel.textColor = ServiceTheme.cardBodyText
        msgLabel.font = ServiceTheme.regularFont(15)
        msgLabel.textAlignment = .center
        msgLabel.numberOfLines = 0
        card.bodyStack.addArrangedSubview(msgLabel)

        let buttonsRow = UIStackView()
        buttonsRow.axis = .horizontal
        buttonsRow.distribution = .fillEqually
        buttonsRow.spacing = 12

        if let cancelTitle = cancelTitle {
            let cancelBtn = ServiceTheme.makeSecondaryDarkButton(title: cancelTitle, height: 42)
            cancelBtn.addTarget(self, action: #selector(handleCancel), for: .touchUpInside)
            buttonsRow.addArrangedSubview(cancelBtn)

            let okBtn = ServiceTheme.makePrimaryPillButton(title: confirmTitle, height: 42)
            okBtn.addTarget(self, action: #selector(handleConfirm), for: .touchUpInside)
            buttonsRow.addArrangedSubview(okBtn)
            card.bodyStack.addArrangedSubview(buttonsRow)
        } else {
            let okWrapper = UIView()
            let okBtn = ServiceTheme.makePrimaryPillButton(title: confirmTitle, height: 42)
            okBtn.addTarget(self, action: #selector(handleConfirm), for: .touchUpInside)
            okWrapper.addSubview(okBtn)
            NSLayoutConstraint.activate([
                okBtn.topAnchor.constraint(equalTo: okWrapper.topAnchor, constant: 4),
                okBtn.bottomAnchor.constraint(equalTo: okWrapper.bottomAnchor),
                okBtn.centerXAnchor.constraint(equalTo: okWrapper.centerXAnchor),
                okBtn.widthAnchor.constraint(greaterThanOrEqualToConstant: 132)
            ])
            card.bodyStack.addArrangedSubview(okWrapper)
        }
    }

    @objc private func handleConfirm() {
        let callback = onConfirm
        dismiss(animated: true) { callback?() }
    }

    @objc private func handleCancel() {
        let callback = onCancel
        dismiss(animated: true) { callback?() }
    }
}

// MARK: - Modern Date / Time Picker Popup (Matches Android 1.4.50)

final class ServiceAppDateTimePickerViewController: UIViewController {
    enum Mode {
        case date
        case time
    }

    private let mode: Mode
    private let initialDate: Date
    private let minimumDate: Date?
    private let onPick: (Date) -> Void
    private let picker = UIDatePicker()

    init(mode: Mode, initialDate: Date, minimumDate: Date? = nil, onPick: @escaping (Date) -> Void) {
        self.mode = mode
        self.initialDate = initialDate
        self.minimumDate = minimumDate
        self.onPick = onPick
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
            card.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.90)
        ])

        let titleLbl = UILabel()
        titleLbl.text = mode == .date ? ServiceAppI18n.tr("select_date") : ServiceAppI18n.tr("select_time")
        titleLbl.textColor = .white
        titleLbl.font = ServiceTheme.boldFont(17)
        titleLbl.textAlignment = .center
        card.bodyStack.addArrangedSubview(titleLbl)

        picker.date = initialDate
        picker.minimumDate = minimumDate
        picker.overrideUserInterfaceStyle = .dark
        picker.tintColor = ServiceTheme.navCyan
        if mode == .date {
            picker.datePickerMode = .date
            if #available(iOS 14.0, *) {
                picker.preferredDatePickerStyle = .inline
            }
        } else {
            picker.datePickerMode = .time
            picker.locale = Locale(identifier: "en_GB") // 24-hour HH:mm matching Android 1.4.50
            if #available(iOS 13.4, *) {
                picker.preferredDatePickerStyle = .wheels
            }
        }
        card.bodyStack.addArrangedSubview(picker)

        let btnRow = UIStackView()
        btnRow.axis = .horizontal
        btnRow.distribution = .fillEqually
        btnRow.spacing = 12

        let cancelBtn = ServiceTheme.makeSecondaryDarkButton(title: ServiceAppI18n.tr("cancel"), height: 44)
        cancelBtn.addTarget(self, action: #selector(handleCancel), for: .touchUpInside)

        let okBtn = ServiceTheme.makePrimaryPillButton(title: ServiceAppI18n.tr("ok"), height: 44)
        okBtn.addTarget(self, action: #selector(handleOK), for: .touchUpInside)

        btnRow.addArrangedSubview(cancelBtn)
        btnRow.addArrangedSubview(okBtn)
        card.bodyStack.addArrangedSubview(btnRow)
    }

    @objc private func handleCancel() {
        dismiss(animated: true)
    }

    @objc private func handleOK() {
        let picked = picker.date
        dismiss(animated: true) { [onPick] in
            onPick(picked)
        }
    }
}

// MARK: - Android 1.4.50 Material Button Factories (ServiceApp.Button.*)

extension ServiceTheme {
    /// WhatsApp brand green matching Android 1.4.50 order_details_activity.xml (#25D366)
    static let whatsappGreen = UIColor(red: 37/255.0, green: 211/255.0, blue: 102/255.0, alpha: 1.0)

    /// Exact match for Android @style/ServiceApp.Button.Outlined (minHeight 52dp, r=10, 1dp #3F9CFF border)
    static func makeAndroidOutlinedButton(title: String, iconName: String? = nil, height: CGFloat = 52) -> UIButton {
        let btn = UIButton(type: .system)
        btn.backgroundColor = .white
        btn.setTitleColor(DK.blue, for: .normal)
        btn.tintColor = DK.blue
        btn.titleLabel?.font = mediumFont(15)
        btn.layer.cornerRadius = 16
        btn.layer.borderWidth = 1.2
        btn.layer.borderColor = DK.blue.cgColor
        btn.layer.shadowColor = DK.blueGlow.cgColor
        btn.layer.shadowOffset = CGSize(width: 0, height: 4)
        btn.layer.shadowRadius = 6
        btn.layer.shadowOpacity = 0.85
        btn.translatesAutoresizingMaskIntoConstraints = false
        btn.heightAnchor.constraint(equalToConstant: height).isActive = true
        if let iconName = iconName, let img = UIImage(systemName: iconName, withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)) {
            btn.setImage(img, for: .normal)
            btn.setTitle("  " + title, for: .normal)
        } else {
            btn.setTitle(title, for: .normal)
        }
        return btn
    }

    /// Bottom-menu gradient style (r=16, #2F80FF -> #00C6FF, blue glow shadow)
    static func makeAndroidSolidBlueButton(title: String, iconName: String? = nil, height: CGFloat = 52) -> UIButton {
        // ServiceAppGradientButton resizes its gradient in layoutSubviews; a plain
        // UIButton styled once at creation kept a zero-frame gradient (white text
        // on white) when refresh ran before the button had bounds.
        let btn = ServiceAppGradientButton(type: .system)
        btn.backgroundColor = .clear
        btn.setTitleColor(.white, for: .normal)
        btn.tintColor = .white
        btn.titleLabel?.font = boldFont(15)
        btn.layer.cornerRadius = 16
        btn.translatesAutoresizingMaskIntoConstraints = false
        btn.heightAnchor.constraint(equalToConstant: height).isActive = true
        if let iconName = iconName, let img = UIImage(systemName: iconName, withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)) {
            btn.setImage(img, for: .normal)
            btn.setTitle("  " + title, for: .normal)
        } else {
            btn.setTitle(title, for: .normal)
        }
        return btn
    }

    static func makeAndroidOutlinedButton(title: String, target: Any?, action: Selector, height: CGFloat = 52) -> UIButton {
        let btn = makeAndroidOutlinedButton(title: title, iconName: nil, height: height)
        btn.addTarget(target, action: action, for: .touchUpInside)
        return btn
    }

    static func makeAndroidSolidBlueButton(title: String, target: Any?, action: Selector, height: CGFloat = 52) -> UIButton {
        let btn = makeAndroidSolidBlueButton(title: title, iconName: nil, height: height)
        btn.addTarget(target, action: action, for: .touchUpInside)
        return btn
    }

    /// Bottom-menu gradient style (r=16, #2F80FF -> #00C6FF, blue glow shadow)
    static func makeAndroidPromotionButton(title: String, iconName: String? = "megaphone.fill", height: CGFloat = 52) -> UIButton {
        let btn = ServiceAppGradientButton(type: .system)
        btn.backgroundColor = .clear
        btn.setTitleColor(.white, for: .normal)
        btn.tintColor = .white
        btn.titleLabel?.font = boldFont(15)
        btn.layer.cornerRadius = 16
        btn.translatesAutoresizingMaskIntoConstraints = false
        btn.heightAnchor.constraint(equalToConstant: height).isActive = true
        if let iconName = iconName, let img = UIImage(systemName: iconName, withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)) {
            btn.setImage(img, for: .normal)
            btn.setTitle("  " + title, for: .normal)
        } else {
            btn.setTitle(title, for: .normal)
        }
        return btn
    }

    /// Exact match for Android order_details_activity.xml btnWhatsapp (#25D366, white icon & text, r=10)
    static func makeAndroidWhatsAppButton(title: String = ServiceAppI18n.tr("call_by_whatsapp"), height: CGFloat = 52) -> UIButton {
        let btn = UIButton(type: .system)
        btn.backgroundColor = whatsappGreen
        btn.setTitleColor(.white, for: .normal)
        btn.tintColor = .white
        btn.titleLabel?.font = boldFont(15)
        btn.layer.cornerRadius = 16
        btn.translatesAutoresizingMaskIntoConstraints = false
        btn.heightAnchor.constraint(equalToConstant: height).isActive = true
        let cfg = UIImage.SymbolConfiguration(pointSize: 17, weight: .semibold)
        if let img = UIImage(systemName: "phone.bubble.left.fill", withConfiguration: cfg)
            ?? UIImage(systemName: "message.fill", withConfiguration: cfg) {
            btn.setImage(img, for: .normal)
            btn.setTitle("  " + title, for: .normal)
        } else {
            btn.setTitle(title, for: .normal)
        }
        return btn
    }
}

// MARK: - Android 1.4.50 Phone / WhatsApp / Calendar / Route Contact Helpers

enum ServiceAppContactHelper {

    static func sanitizePhoneForCall(_ phone: String) -> String {
        let allowed = CharacterSet(charactersIn: "+0123456789")
        return String(phone.unicodeScalars.filter { allowed.contains($0) })
    }

    static func sanitizePhoneForWhatsApp(_ phone: String) -> String {
        let digits = CharacterSet.decimalDigits
        var cleaned = String(phone.unicodeScalars.filter { digits.contains($0) })
        if cleaned.hasPrefix("00") {
            cleaned = String(cleaned.dropFirst(2))
        }
        return cleaned
    }

    static func callPhone(_ rawPhone: String, from vc: UIViewController) {
        let cleaned = sanitizePhoneForCall(rawPhone)
        guard !cleaned.isEmpty else {
            vc.present(Helper.standardAlert(NSLocalizedString("Brak numeru telefonu.", comment: "")), animated: true)
            return
        }
        // Use telprompt:// or tel:// directly so iOS immediately opens the native dial sheet
        // with the prefilled phone number and a "Call" button (never blocked by canOpenURL or replaced with Copy).
        let primaryURL = URL(string: "telprompt://\(cleaned)") ?? URL(string: "tel://\(cleaned)")
        let fallbackURL = URL(string: "tel://\(cleaned)")
        guard let urlToOpen = primaryURL ?? fallbackURL else { return }

        UIApplication.shared.open(urlToOpen, options: [:]) { success in
            if success { return }
            // Try plain tel:// if telprompt:// wasn't handled
            if let fallback = fallbackURL, fallback != urlToOpen {
                UIApplication.shared.open(fallback, options: [:]) { fallbackSuccess in
                    if !fallbackSuccess {
                        DispatchQueue.main.async {
                            Self.presentDialConfirmationSheet(rawPhone: rawPhone, cleaned: cleaned, from: vc)
                        }
                    }
                }
            } else {
                DispatchQueue.main.async {
                    Self.presentDialConfirmationSheet(rawPhone: rawPhone, cleaned: cleaned, from: vc)
                }
            }
        }
    }

    private static func presentDialConfirmationSheet(rawPhone: String, cleaned: String, from vc: UIViewController) {
        let sheet = UIAlertController(
            title: ServiceAppI18n.tr("call_by_phone"),
            message: rawPhone,
            preferredStyle: .actionSheet
        )
        let callTitle = "\(ServiceAppI18n.tr("dial_call_action")) \(rawPhone)"
        sheet.addAction(UIAlertAction(title: callTitle, style: .default) { _ in
            if let url = URL(string: "tel://\(cleaned)") {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
        })
        sheet.addAction(UIAlertAction(title: ServiceAppI18n.tr("cancel"), style: .cancel, handler: nil))
        if let pop = sheet.popoverPresentationController {
            pop.sourceView = vc.view
            pop.sourceRect = CGRect(x: vc.view.bounds.midX, y: vc.view.bounds.maxY - 60, width: 1, height: 1)
        }
        vc.present(sheet, animated: true)
    }

    static func openWhatsApp(_ rawPhone: String, text: String? = nil, from vc: UIViewController) {
        let digits = sanitizePhoneForWhatsApp(rawPhone)
        guard !digits.isEmpty else {
            vc.present(Helper.standardAlert(NSLocalizedString("Brak numeru telefonu.", comment: "")), animated: true)
            return
        }

        let encodedText = (text ?? "").addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let querySuffix = encodedText.isEmpty ? "" : "&text=\(encodedText)"

        if let appURL = URL(string: "whatsapp://send?phone=\(digits)\(querySuffix)"),
           UIApplication.shared.canOpenURL(appURL) {
            UIApplication.shared.open(appURL, options: [:], completionHandler: nil)
            return
        }

        if let smbURL = URL(string: "whatsapp-smb://send?phone=\(digits)\(querySuffix)"),
           UIApplication.shared.canOpenURL(smbURL) {
            UIApplication.shared.open(smbURL, options: [:], completionHandler: nil)
            return
        }

        // Fallback matching Android 1.4.50 ("https://api.whatsapp.com/send?phone=")
        if let webURL = URL(string: "https://api.whatsapp.com/send?phone=\(digits)\(querySuffix)") {
            UIApplication.shared.open(webURL, options: [:]) { success in
                if !success {
                    DispatchQueue.main.async {
                        vc.present(Helper.standardAlert(ServiceAppI18n.tr("whatsapp_unavailable")), animated: true)
                    }
                }
            }
        } else {
            vc.present(Helper.standardAlert(ServiceAppI18n.tr("whatsapp_unavailable")), animated: true)
        }
    }

    private static var activeCalendarDelegate: CalendarEventEditDelegate?

    static func openDirections(address: String, lat: Double?, lng: Double?, label: String) {
        let hasCoords = (lat != nil && lng != nil && (lat != 0 || lng != 0))
        let destQuery: String = (hasCoords && lat != nil && lng != nil) ? "\(lat!),\(lng!)" : address
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&+#=?")
        let encoded = destQuery.addingPercentEncoding(withAllowedCharacters: allowed) ?? ""

        if let gmapsScheme = URL(string: "comgooglemaps://"),
           UIApplication.shared.canOpenURL(gmapsScheme),
           let gmapsURL = URL(string: "comgooglemaps://?saddr=&daddr=\(encoded)&directionsmode=driving") {
            UIApplication.shared.open(gmapsURL, options: [:], completionHandler: nil)
            return
        }

        if hasCoords, let lat = lat, let lng = lng {
            let placemark = MKPlacemark(coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lng))
            let destinationItem = MKMapItem(placemark: placemark)
            destinationItem.name = address.isEmpty ? label : address
            MKMapItem.openMaps(
                with: [MKMapItem.forCurrentLocation(), destinationItem],
                launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving]
            )
            return
        }

        if let appleWebURL = URL(string: "https://maps.apple.com/?saddr=Current+Location&daddr=\(encoded)&dirflg=d") {
            UIApplication.shared.open(appleWebURL, options: [:], completionHandler: nil)
        }
    }

    static func saveInCalendar(title: String, notes: String, location: String, startDate: Date?, endDate: Date?, from vc: UIViewController) {
        let store = EKEventStore()
        let start = startDate ?? Date().addingTimeInterval(3600)
        let end = (endDate != nil && endDate! > start) ? endDate! : start.addingTimeInterval(3600)

        let presentEditor: (Bool, Error?) -> Void = { granted, _ in
            DispatchQueue.main.async {
                guard granted else {
                    vc.present(Helper.standardAlert(NSLocalizedString("Brak uprawnień do kalendarza. Włącz dostęp w Ustawieniach.", comment: "")), animated: true)
                    return
                }
                let event = EKEvent(eventStore: store)
                event.title = title.isEmpty ? "ServiceApp" : title
                event.notes = notes
                event.location = location
                event.startDate = start
                event.endDate = end
                event.calendar = store.defaultCalendarForNewEvents
                event.addAlarm(EKAlarm(relativeOffset: -3600))

                let editVC = EKEventEditViewController()
                editVC.eventStore = store
                editVC.event = event
                let delegate = CalendarEventEditDelegate(store: store, fallbackLocation: location, fallbackNotes: notes) {
                    ServiceAppContactHelper.activeCalendarDelegate = nil
                }
                ServiceAppContactHelper.activeCalendarDelegate = delegate
                editVC.editViewDelegate = delegate
                vc.present(editVC, animated: true)
            }
        }

        if #available(iOS 17.0, *) {
            store.requestFullAccessToEvents(completion: presentEditor)
        } else {
            store.requestAccess(to: .event, completion: presentEditor)
        }
    }
}

private final class CalendarEventEditDelegate: NSObject, EKEventEditViewDelegate {
    private let store: EKEventStore
    private let fallbackLocation: String
    private let fallbackNotes: String
    private let onDone: () -> Void

    init(store: EKEventStore, fallbackLocation: String, fallbackNotes: String, onDone: @escaping () -> Void) {
        self.store = store
        self.fallbackLocation = fallbackLocation
        self.fallbackNotes = fallbackNotes
        self.onDone = onDone
    }

    func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) {
        let savedEvent = controller.event
        controller.dismiss(animated: true) { [weak self] in
            guard let self = self else { return }
            if action == .saved {
                let title = savedEvent?.title ?? "ServiceApp"
                let loc = savedEvent?.location ?? ""
                let note = !loc.isEmpty ? loc : ((savedEvent?.notes?.isEmpty == false ? savedEvent?.notes : nil) ?? (!self.fallbackLocation.isEmpty ? self.fallbackLocation : self.fallbackNotes))
                let start = savedEvent?.startDate ?? Date().addingTimeInterval(3600)
                ServiceAppNotificationManager.shared.scheduleCalendarReminder(
                    title: title,
                    notes: note,
                    startDate: start
                )
            }
            _ = self.store
            self.onDone()
        }
    }
}

// MARK: - Android 1.4.50 ServiceAreaDialogHelper (dialog_delivery_range.xml)

final class AndroidServiceAreaDialog {

    struct AreaOption {
        let id: String
        let name: String
    }

    static func present(from presenter: UIViewController, onUpdated: @escaping () -> Void) {
        guard let token = Helper.getToken(),
              let areaURL = IZURL.getDistanceAreaEndpoint else {
            presenter.present(Helper.standardAlert(Constants.defaultErrorMessage), animated: true)
            return
        }

        LoadingView.cover()
        let headers: HTTPHeaders = ["Authorization": token]

        // 1. Fetch available distance areas (Dictionaries/GetDistanceArea)
        AlamofireSessionManager.sharedInstance
            .request(areaURL, method: .get, headers: headers)
            .responseJSON { response in
                guard response.result.isSuccess,
                      let value = response.result.value,
                      let arr = JSON(value).array else {
                    LoadingView.hide()
                    presenter.present(Helper.standardAlert(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage), animated: true)
                    return
                }

                let options: [AreaOption] = arr.compactMap { item in
                    // SwiftyJSON .string returns nil for integer IDs — always use .stringValue first!
                    let idCandidates = [
                        item["id"].stringValue,
                        item["Id"].stringValue,
                        item["ID"].stringValue,
                        item["value"].stringValue,
                        item["Value"].stringValue
                    ]
                    let nameCandidates = [
                        item["name"].stringValue,
                        item["Name"].stringValue,
                        item["label"].stringValue,
                        item["Label"].stringValue,
                        item["text"].stringValue,
                        item["value"].stringValue
                    ]
                    let id = idCandidates.first(where: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) ?? ""
                    let name = nameCandidates.first(where: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) ?? ""
                    guard !id.isEmpty, !name.isEmpty else { return nil }
                    return AreaOption(id: id, name: name)
                }

                guard !options.isEmpty else {
                    LoadingView.hide()
                    presenter.present(Helper.standardAlert(Constants.defaultErrorMessage), animated: true)
                    return
                }

                // 2. Fetch fresh User data so UpdateUserData never loses any fields
                fetchCurrentUser(token: token) { user in
                    DispatchQueue.main.async {
                        LoadingView.hide()
                        guard let user = user else {
                            presenter.present(Helper.standardAlert(Constants.defaultErrorMessage), animated: true)
                            return
                        }
                        let pickerVC = ServiceAreaPickerModalViewController(
                            options: options,
                            selectedId: user.companyBusinessAreaId
                        ) { chosen in
                            updateUserServiceArea(user: user, chosen: chosen, token: token, presenter: presenter, onUpdated: onUpdated)
                        }
                        presenter.present(pickerVC, animated: true)
                    }
                }
            }
    }

    private static func fetchCurrentUser(token: String, completion: @escaping (User?) -> Void) {
        if let userURL = IZURL.getUserDataEndpoint {
            AlamofireSessionManager.sharedInstance
                .request(userURL, method: .get, headers: ["Authorization": token])
                .responseJSON { resp in
                    if resp.result.isSuccess,
                       resp.response?.statusCode == 200,
                       let val = resp.result.value {
                        let user = User(JSON(val))
                        if let archived = try? NSKeyedArchiver.archivedData(withRootObject: user, requiringSecureCoding: false) {
                            Helper.saveUserData(archived)
                        }
                        completion(user)
                        return
                    }
                    if let cached = Helper.getUserData(),
                       let user = try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(cached) as? User {
                        completion(user)
                    } else {
                        completion(nil)
                    }
                }
        } else if let cached = Helper.getUserData(),
                  let user = try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(cached) as? User {
            completion(user)
        } else {
            completion(nil)
        }
    }

    private static func updateUserServiceArea(user: User, chosen: AreaOption, token: String, presenter: UIViewController, onUpdated: @escaping () -> Void) {
        // 1:1 Android 1.4.50 ProfileApi.updateServiceArea: PUT /api/Account/service-area {"companyBusinessAreaId": Int64}
        guard let updateURL = IZURL.updateServiceAreaEndpoint else { return }
        LoadingView.cover()

        let areaValue: Any = Int64(chosen.id) ?? chosen.id
        let params: Parameters = [
            "companyBusinessAreaId": areaValue,
            "companyBusinessArea": chosen.name
        ]
        let headers: HTTPHeaders = ["Authorization": token, "Content-Type": ContentType.json]

        AlamofireSessionManager.sharedInstance
            .request(updateURL, method: .put, parameters: params, encoding: JSONEncoding.default, headers: headers)
            .responseData { resp in
                let code = resp.response?.statusCode ?? 0
                if (200...299).contains(code) {
                    finishServiceAreaUpdate(user: user, chosen: chosen, presenter: presenter, onUpdated: onUpdated)
                    return
                }
                // Fallback to POST /api/Account/UpdateUserData on any non-401 error (e.g., 404/405 IIS rewrite or 400/500 service_area_update_failed)
                if code != 401 {
                    updateUserServiceAreaViaLegacyProfile(user: user, chosen: chosen, token: token, presenter: presenter, onUpdated: onUpdated)
                    return
                }
                LoadingView.hide()
                let serverMsg: String
                if let data = resp.data, let json = try? JSON(data: data),
                   let msg = json["message"].string ?? json["Message"].string ?? json["title"].string,
                   !msg.isEmpty {
                    serverMsg = msg
                } else {
                    serverMsg = resp.result.error?.localizedDescription ?? Constants.defaultErrorMessage
                }
                presenter.present(Helper.standardAlert(serverMsg), animated: true)
            }
    }

    private static func updateUserServiceAreaViaLegacyProfile(user: User, chosen: AreaOption, token: String, presenter: UIViewController, onUpdated: @escaping () -> Void) {
        guard let legacyURL = IZURL.updateUserDataEndpoint else {
            LoadingView.hide()
            presenter.present(Helper.standardAlert(Constants.defaultErrorMessage), animated: true)
            return
        }
        var seenServiceIds = Set<String>()
        let uniqueProvidedServices: [[String: String]] = user.providedServices.compactMap { svc in
            let trimmedId = Helper.trim(svc.serviceId)
            guard !trimmedId.isEmpty, !seenServiceIds.contains(trimmedId) else { return nil }
            seenServiceIds.insert(trimmedId)
            return ["serviceId": trimmedId]
        }
        var params: Parameters = [
            "name": user.name,
            "lastName": user.lastname,
            "email": user.email,
            "phone": user.phone,
            "street": user.street,
            "number": user.number,
            "postalCode": user.postalCode,
            "city": user.city,
            "companyName": user.companyName,
            "nip": user.nip,
            "companyDescription": user.companyDescription,
            "accountType": user.accountType,
            "companyBusinessAreaId": Int64(chosen.id) ?? chosen.id,
            "providedServices": uniqueProvidedServices
        ]
        let trimmedCountryId = Helper.trim(user.countryId)
        if !trimmedCountryId.isEmpty {
            params["countryId"] = trimmedCountryId
        }
        let headers: HTTPHeaders = ["Authorization": token, "Content-Type": ContentType.json]
        AlamofireSessionManager.sharedInstance
            .request(legacyURL, method: .post, parameters: params, encoding: JSONEncoding.default, headers: headers)
            .responseData { resp in
                let code = resp.response?.statusCode ?? 0
                if (200...299).contains(code) {
                    finishServiceAreaUpdate(user: user, chosen: chosen, presenter: presenter, onUpdated: onUpdated)
                } else {
                    LoadingView.hide()
                    let serverMsg: String
                    if let data = resp.data, let json = try? JSON(data: data),
                       let msg = json["message"].string ?? json["Message"].string ?? json["title"].string,
                       !msg.isEmpty {
                        serverMsg = msg
                    } else {
                        serverMsg = resp.result.error?.localizedDescription ?? Constants.defaultErrorMessage
                    }
                    presenter.present(Helper.standardAlert(serverMsg), animated: true)
                }
            }
    }

    private static func finishServiceAreaUpdate(user: User, chosen: AreaOption, presenter: UIViewController, onUpdated: @escaping () -> Void) {
        LoadingView.hide()
        user.companyBusinessAreaId = chosen.id
        user.companyBusinessArea = chosen.name
        if let archived = try? NSKeyedArchiver.archivedData(withRootObject: user, requiringSecureCoding: false) {
            Helper.saveUserData(archived)
        }
        let msg = "\(ServiceAppI18n.tr("service_area_updated")) (\(chosen.name))"
        ServiceAppNotificationManager.shared.presentInAppBanner(
            title: ServiceAppI18n.tr("choose_service_area"),
            body: msg,
            type: "service_area"
        )
        onUpdated()
    }
}

private final class ServiceAreaPickerModalViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    private let options: [AndroidServiceAreaDialog.AreaOption]
    private let selectedId: String
    private let onSelect: (AndroidServiceAreaDialog.AreaOption) -> Void
    private let tableView = UITableView(frame: .zero, style: .plain)

    init(options: [AndroidServiceAreaDialog.AreaOption], selectedId: String, onSelect: @escaping (AndroidServiceAreaDialog.AreaOption) -> Void) {
        self.options = options
        self.selectedId = selectedId
        self.onSelect = onSelect
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.black.withAlphaComponent(0.48)

        let card = ServiceTheme.makeMaterialCard(cornerRadius: 16)
        view.addSubview(card)

        // Header matching dialog_delivery_range.xml
        let icon = UIImageView(image: UIImage(systemName: "mappin.and.ellipse"))
        icon.tintColor = ServiceTheme.androidMain
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: 22),
            icon.heightAnchor.constraint(equalToConstant: 22)
        ])

        let titleLbl = UILabel()
        titleLbl.text = ServiceAppI18n.tr("choose_service_area")
        titleLbl.font = ServiceTheme.boldFont(16)
        titleLbl.textColor = ServiceTheme.androidText1

        let closeBtn = UIButton(type: .system)
        closeBtn.setImage(UIImage(systemName: "xmark"), for: .normal)
        closeBtn.tintColor = ServiceTheme.androidGrey1
        closeBtn.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)

        let headerRow = UIStackView(arrangedSubviews: [icon, titleLbl, UIView(), closeBtn])
        headerRow.axis = .horizontal
        headerRow.alignment = .center
        headerRow.spacing = 10
        headerRow.translatesAutoresizingMaskIntoConstraints = false

        let divider = UIView()
        divider.backgroundColor = ServiceTheme.androidLineColor
        divider.translatesAutoresizingMaskIntoConstraints = false

        tableView.dataSource = self
        tableView.delegate = self
        tableView.separatorColor = ServiceTheme.androidLineColor
        tableView.backgroundColor = .white
        tableView.rowHeight = 50
        tableView.translatesAutoresizingMaskIntoConstraints = false

        let cancelBtn = ServiceTheme.makeAndroidOutlinedButton(title: ServiceAppI18n.tr("cancel"), height: 46)
        cancelBtn.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)

        card.addSubview(headerRow)
        card.addSubview(divider)
        card.addSubview(tableView)
        card.addSubview(cancelBtn)

        let listHeight = min(CGFloat(options.count) * 50.0, 320.0)
        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            card.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            card.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.88),

            headerRow.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            headerRow.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 18),
            headerRow.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),

            divider.topAnchor.constraint(equalTo: headerRow.bottomAnchor, constant: 12),
            divider.leadingAnchor.constraint(equalTo: card.leadingAnchor),
            divider.trailingAnchor.constraint(equalTo: card.trailingAnchor),
            divider.heightAnchor.constraint(equalToConstant: 1),

            tableView.topAnchor.constraint(equalTo: divider.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: card.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: card.trailingAnchor),
            tableView.heightAnchor.constraint(equalToConstant: listHeight),

            cancelBtn.topAnchor.constraint(equalTo: tableView.bottomAnchor, constant: 12),
            cancelBtn.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            cancelBtn.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            cancelBtn.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16)
        ])
    }

    @objc private func closeTapped() {
        dismiss(animated: true)
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return options.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "areaCell") ?? UITableViewCell(style: .default, reuseIdentifier: "areaCell")
        let opt = options[indexPath.row]
        let isSelected = (opt.id == selectedId)
        cell.textLabel?.text = opt.name
        cell.textLabel?.font = isSelected ? ServiceTheme.boldFont(15) : ServiceTheme.regularFont(15)
        cell.textLabel?.textColor = isSelected ? ServiceTheme.androidMain : ServiceTheme.androidText1
        cell.backgroundColor = isSelected ? ServiceTheme.androidBlueBg : .white
        cell.accessoryType = isSelected ? .checkmark : .none
        cell.tintColor = ServiceTheme.androidMain
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let chosen = options[indexPath.row]
        dismiss(animated: true) { [onSelect] in
            onSelect(chosen)
        }
    }
}

// MARK: - Android 1.4.50 Empty State & Action Buttons (recycler_view_frame.xml / layout_no_items.xml)

final class AndroidEmptyStateView: UIView {
    private let messageLabel = UILabel()
    private let buttonsStack = UIStackView()
    private let containerStack = UIStackView()
    private let refreshButton: UIButton
    private let promoteButton: UIButton
    private let modifyAreaButton: UIButton?

    private var containerLeading: NSLayoutConstraint!
    private var containerTrailing: NSLayoutConstraint!
    private var buttonHeightConstraints: [NSLayoutConstraint] = []
    private var lastMetrics: ResponsiveMetrics?

    private let onRefresh: () -> Void
    private let onPromote: (() -> Void)?
    private let onModifyArea: (() -> Void)?

    init(message: String,
         showRefresh: Bool = true,
         showPromote: Bool = false,
         showModifyServiceArea: Bool = false,
         onRefresh: @escaping () -> Void,
         onPromote: (() -> Void)? = nil,
         onModifyArea: (() -> Void)? = nil) {
        self.onRefresh = onRefresh
        self.onPromote = onPromote
        self.onModifyArea = onModifyArea
        let m = ResponsiveMetrics.forView(nil)
        self.refreshButton = ServiceTheme.makeAndroidOutlinedButton(
            title: ServiceAppI18n.tr("refresh_list"),
            iconName: "arrow.clockwise",
            height: m.primaryButtonHeight
        )
        self.promoteButton = ServiceTheme.makeAndroidPromotionButton(
            title: ServiceAppI18n.tr("promote_title"),
            iconName: "megaphone.fill",
            height: m.primaryButtonHeight
        )
        self.modifyAreaButton = showModifyServiceArea
            ? ServiceTheme.makeAndroidSolidBlueButton(
                title: ServiceAppI18n.tr("modify_service_area"),
                iconName: "mappin.and.ellipse",
                height: m.primaryButtonHeight
            )
            : nil
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = .white

        let scroll = UIScrollView()
        scroll.alwaysBounceVertical = true
        scroll.translatesAutoresizingMaskIntoConstraints = false
        addSubview(scroll)

        containerStack.axis = .vertical
        containerStack.alignment = .fill
        containerStack.spacing = max(10, m.sectionSpacing)
        containerStack.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(containerStack)

        messageLabel.text = message
        messageLabel.font = ServiceTheme.mediumFont(m.fontSize(13.5))
        messageLabel.textColor = ServiceTheme.androidGrey1
        messageLabel.textAlignment = .center
        messageLabel.numberOfLines = 0

        buttonsStack.axis = .vertical
        buttonsStack.alignment = .fill
        buttonsStack.spacing = max(8, m.itemSpacing)

        refreshButton.addTarget(self, action: #selector(handleRefresh), for: .touchUpInside)
        refreshButton.titleLabel?.adjustsFontSizeToFitWidth = true
        refreshButton.titleLabel?.minimumScaleFactor = 0.80
        refreshButton.contentEdgeInsets = UIEdgeInsets(top: 0, left: 10, bottom: 0, right: 10)

        // When Promote My Service is enabled (Awaiting tab with 0 requests), put it FIRST as the primary CTA
        // and pair Refresh + Modify Service Area cleanly side-by-side underneath so ALL buttons fit above the fold!
        promoteButton.addTarget(self, action: #selector(handlePromote), for: .touchUpInside)
        promoteButton.titleLabel?.adjustsFontSizeToFitWidth = true
        promoteButton.titleLabel?.minimumScaleFactor = 0.85
        if showPromote { buttonsStack.addArrangedSubview(promoteButton) }

        if let areaBtn = modifyAreaButton {
            areaBtn.addTarget(self, action: #selector(handleModifyArea), for: .touchUpInside)
            areaBtn.titleLabel?.adjustsFontSizeToFitWidth = true
            areaBtn.titleLabel?.minimumScaleFactor = 0.78
            areaBtn.contentEdgeInsets = UIEdgeInsets(top: 0, left: 10, bottom: 0, right: 10)

            let secondaryRow = UIStackView(arrangedSubviews: showRefresh ? [refreshButton, areaBtn] : [areaBtn])
            secondaryRow.axis = .horizontal
            secondaryRow.spacing = 8
            secondaryRow.distribution = .fill
            if showRefresh {
                refreshButton.widthAnchor.constraint(equalTo: areaBtn.widthAnchor, multiplier: 0.82).isActive = true
            }
            buttonsStack.addArrangedSubview(secondaryRow)
        } else if showRefresh {
            buttonsStack.addArrangedSubview(refreshButton)
        }

        let allButtons = [refreshButton, promoteButton, modifyAreaButton].compactMap { $0 }
        for b in allButtons {
            if let hc = b.constraints.first(where: { $0.firstAttribute == .height }) {
                buttonHeightConstraints.append(hc)
            }
        }

        containerStack.addArrangedSubview(messageLabel)
        containerStack.addArrangedSubview(buttonsStack)

        containerLeading = containerStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: m.horizontalMargin)
        containerTrailing = containerStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -m.horizontalMargin)

        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: topAnchor),
            scroll.leadingAnchor.constraint(equalTo: leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: bottomAnchor),

            containerStack.topAnchor.constraint(greaterThanOrEqualTo: scroll.topAnchor, constant: 10),
            containerStack.bottomAnchor.constraint(lessThanOrEqualTo: scroll.bottomAnchor, constant: -14),
            containerStack.centerYAnchor.constraint(equalTo: scroll.centerYAnchor).withPriority(.defaultLow),
            containerLeading,
            containerTrailing
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        // Gradient frames must follow bounds on every layout pass; the metrics
        // guard below previously froze them at zero (invisible buttons).
        [refreshButton, promoteButton, modifyAreaButton].compactMap { $0 }
            .forEach { ServiceTheme.refreshAndroidGradientFrame($0) }
        let m = ResponsiveMetrics.forView(self)
        guard m != lastMetrics else { return }
        lastMetrics = m

        containerLeading.constant = m.horizontalMargin
        containerTrailing.constant = -m.horizontalMargin
        containerStack.spacing = max(10, m.sectionSpacing)
        buttonsStack.spacing = max(8, m.itemSpacing)
        messageLabel.font = ServiceTheme.mediumFont(m.fontSize(13.5))

        for hc in buttonHeightConstraints {
            let isPromote = (hc.firstItem as? UIButton === promoteButton)
            hc.constant = isPromote ? m.primaryButtonHeight : m.compactButtonHeight
        }
        let allButtons = [refreshButton, promoteButton, modifyAreaButton].compactMap { $0 }
        for btn in allButtons {
            btn.layer.cornerRadius = 16
            ServiceTheme.refreshAndroidGradientFrame(btn)
            let isPromote = (btn === promoteButton)
            btn.titleLabel?.font = isPromote
                ? ServiceTheme.boldFont(m.fontSize(15))
                : ServiceTheme.mediumFont(m.fontSize(13))
        }
    }

    func setMessage(_ text: String) {
        messageLabel.text = text
    }

    func setPromotionVisible(_ visible: Bool) {
        let isVisible = buttonsStack.arrangedSubviews.contains(promoteButton)
        guard visible != isVisible else { return }
        if visible {
            buttonsStack.insertArrangedSubview(promoteButton, at: 0)
        } else {
            buttonsStack.removeArrangedSubview(promoteButton)
            promoteButton.removeFromSuperview()
        }
        setNeedsLayout()
    }

    @objc private func handleRefresh() { onRefresh() }
    @objc private func handlePromote() { onPromote?() }
    @objc private func handleModifyArea() { onModifyArea?() }
}

private extension NSLayoutConstraint {
    func withPriority(_ priority: UILayoutPriority) -> NSLayoutConstraint {
        self.priority = priority
        return self
    }
}

/// Docked compact bottom action bar shown when an Enquiry list has items (so Refresh / Modify Service Area / Promote stay accessible!)
final class AndroidEnquiryBottomBar: UIView {
    private let onRefresh: () -> Void
    private let onModifyArea: () -> Void
    private let onPromote: (() -> Void)?

    private let outerStack = UIStackView()
    private let refreshBtn: UIButton
    private let areaBtn: UIButton
    private let promoteBtn: UIButton
    private var stackLeading: NSLayoutConstraint!
    private var stackTrailing: NSLayoutConstraint!
    private var lastMetrics: ResponsiveMetrics?

    init(showPromote: Bool, onRefresh: @escaping () -> Void, onModifyArea: @escaping () -> Void, onPromote: (() -> Void)? = nil) {
        self.onRefresh = onRefresh
        self.onModifyArea = onModifyArea
        self.onPromote = onPromote
        let m = ResponsiveMetrics.forView(nil)
        self.refreshBtn = ServiceTheme.makeAndroidOutlinedButton(title: ServiceAppI18n.tr("refresh_list"), iconName: "arrow.clockwise", height: m.compactButtonHeight)
        self.areaBtn = ServiceTheme.makeAndroidSolidBlueButton(title: ServiceAppI18n.tr("modify_service_area"), iconName: "mappin.and.ellipse", height: m.compactButtonHeight)
        self.promoteBtn = ServiceTheme.makeAndroidPromotionButton(title: ServiceAppI18n.tr("promote_title"), iconName: "megaphone.fill", height: m.secondaryButtonHeight)
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = .white

        let topBorder = UIView()
        topBorder.backgroundColor = ServiceTheme.androidLineColor
        topBorder.translatesAutoresizingMaskIntoConstraints = false
        addSubview(topBorder)

        outerStack.axis = .vertical
        outerStack.spacing = 8
        outerStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(outerStack)

        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = m.itemSpacing
        row.distribution = .fill

        refreshBtn.titleLabel?.font = ServiceTheme.mediumFont(m.fontSize(13))
        refreshBtn.titleLabel?.adjustsFontSizeToFitWidth = true
        refreshBtn.titleLabel?.minimumScaleFactor = 0.82
        refreshBtn.contentEdgeInsets = UIEdgeInsets(top: 0, left: 10, bottom: 0, right: 10)
        refreshBtn.addTarget(self, action: #selector(handleRefresh), for: .touchUpInside)

        areaBtn.titleLabel?.font = ServiceTheme.mediumFont(m.fontSize(13))
        areaBtn.titleLabel?.adjustsFontSizeToFitWidth = true
        areaBtn.titleLabel?.minimumScaleFactor = 0.82
        areaBtn.contentEdgeInsets = UIEdgeInsets(top: 0, left: 10, bottom: 0, right: 10)
        areaBtn.addTarget(self, action: #selector(handleArea), for: .touchUpInside)

        row.addArrangedSubview(refreshBtn)
        row.addArrangedSubview(areaBtn)
        refreshBtn.widthAnchor.constraint(equalTo: areaBtn.widthAnchor, multiplier: 0.78).isActive = true
        outerStack.addArrangedSubview(row)

        promoteBtn.titleLabel?.font = ServiceTheme.boldFont(m.fontSize(14))
        promoteBtn.addTarget(self, action: #selector(handlePromote), for: .touchUpInside)
        if showPromote { outerStack.addArrangedSubview(promoteBtn) }

        stackLeading = outerStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: m.horizontalMargin)
        stackTrailing = outerStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -m.horizontalMargin)

        NSLayoutConstraint.activate([
            topBorder.topAnchor.constraint(equalTo: topAnchor),
            topBorder.leadingAnchor.constraint(equalTo: leadingAnchor),
            topBorder.trailingAnchor.constraint(equalTo: trailingAnchor),
            topBorder.heightAnchor.constraint(equalToConstant: 1),

            outerStack.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            stackLeading,
            stackTrailing,
            outerStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        [refreshBtn, areaBtn, promoteBtn].compactMap { $0 }
            .forEach { ServiceTheme.refreshAndroidGradientFrame($0) }
        let m = ResponsiveMetrics.forView(self)
        guard m != lastMetrics else { return }
        lastMetrics = m
        stackLeading.constant = m.horizontalMargin
        stackTrailing.constant = -m.horizontalMargin
        refreshBtn.constraints.first(where: { $0.firstAttribute == .height })?.constant = m.compactButtonHeight
        areaBtn.constraints.first(where: { $0.firstAttribute == .height })?.constant = m.compactButtonHeight
        promoteBtn?.constraints.first(where: { $0.firstAttribute == .height })?.constant = m.secondaryButtonHeight
        [refreshBtn, areaBtn, promoteBtn].compactMap { $0 }.forEach { ServiceTheme.refreshAndroidGradientFrame($0) }
    }

    func setPromotionVisible(_ visible: Bool) {
        let isVisible = outerStack.arrangedSubviews.contains(promoteBtn)
        guard visible != isVisible else { return }
        if visible {
            outerStack.addArrangedSubview(promoteBtn)
        } else {
            outerStack.removeArrangedSubview(promoteBtn)
            promoteBtn.removeFromSuperview()
        }
        setNeedsLayout()
    }

    @objc private func handleRefresh() { onRefresh() }
    @objc private func handleArea() { onModifyArea() }
    @objc private func handlePromote() { onPromote?() }
}

// MARK: - Android 1.4.50 Interactive Map Helper (Zoom +/-, Fullscreen 40x40 Button, Numbered Pins)

final class AndroidMapControlsOverlay: NSObject {
    private weak var mapView: MKMapView?
    private weak var parentVC: UIViewController?
    private let screenTitle: String

    init(mapView: MKMapView, parentVC: UIViewController, title: String) {
        self.mapView = mapView
        self.parentVC = parentVC
        self.screenTitle = title
        super.init()
    }

    @objc func zoomInTapped() {
        guard let map = mapView else { return }
        var region = map.region
        region.span.latitudeDelta = max(region.span.latitudeDelta * 0.5, 0.001)
        region.span.longitudeDelta = max(region.span.longitudeDelta * 0.5, 0.001)
        AndroidMapHelper.safeSetRegion(region, on: map, animated: true)
    }

    @objc func zoomOutTapped() {
        guard let map = mapView else { return }
        var region = map.region
        region.span.latitudeDelta = min(region.span.latitudeDelta * 2.0, 120.0)
        region.span.longitudeDelta = min(region.span.longitudeDelta * 2.0, 160.0)
        AndroidMapHelper.safeSetRegion(region, on: map, animated: true)
    }

    @objc func expandTapped() {
        guard let map = mapView, let parent = parentVC else { return }
        let items = map.annotations.compactMap { $0 as? CustomPointAnnotation }
        let fullVC = AndroidFullscreenMapViewController(annotations: items, initialRegion: map.region, title: screenTitle)
        let nav = UINavigationController(rootViewController: fullVC)
        nav.modalPresentationStyle = .fullScreen
        parent.present(nav, animated: true)
    }
}

private var saMapOverlayAssocKey: UInt8 = 0

final class AndroidResponsiveMapLayout {
    private let mapHeightConstraint: NSLayoutConstraint
    private let mapLeadingConstraint: NSLayoutConstraint
    private let mapTrailingConstraint: NSLayoutConstraint
    private var lastMetrics: ResponsiveMetrics?

    init(height: NSLayoutConstraint, leading: NSLayoutConstraint, trailing: NSLayoutConstraint) {
        self.mapHeightConstraint = height
        self.mapLeadingConstraint = leading
        self.mapTrailingConstraint = trailing
    }

    func update(for view: UIView) {
        let m = ResponsiveMetrics.forView(view)
        guard m != lastMetrics else { return }
        lastMetrics = m
        mapHeightConstraint.constant = m.mapHeight
        mapLeadingConstraint.constant = m.horizontalMargin
        mapTrailingConstraint.constant = -m.horizontalMargin
    }
}

enum AndroidMapHelper {

    /// Replaces legacy storyboard 50%-screen-height map constraints with Android 1.4.50 responsive proportions:
    /// map height = @dimen/map_height (~22.5% of viewport height, 152–224pt), list/empty state takes remaining ~77.5%.
    @discardableResult
    static func applyResponsiveMapProportions(
        mapView: MKMapView,
        tableView: UITableView,
        in container: UIView
    ) -> AndroidResponsiveMapLayout {
        let m = ResponsiveMetrics.forView(container)

        // Remove conflicting legacy storyboard constraints referencing mapView or tableView
        let toDeactivate = container.constraints.filter { c in
            let involvesMap = (c.firstItem as? UIView === mapView) || (c.secondItem as? UIView === mapView)
            let involvesTable = (c.firstItem as? UIView === tableView) || (c.secondItem as? UIView === tableView)
            return involvesMap || involvesTable
        }
        NSLayoutConstraint.deactivate(toDeactivate)

        let mapSelfHeight = mapView.constraints.filter { $0.firstAttribute == .height }
        NSLayoutConstraint.deactivate(mapSelfHeight)

        mapView.translatesAutoresizingMaskIntoConstraints = false
        tableView.translatesAutoresizingMaskIntoConstraints = false

        let mapLeading = mapView.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: m.horizontalMargin)
        let mapTrailing = mapView.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -m.horizontalMargin)
        let mapHeight = mapView.heightAnchor.constraint(equalToConstant: m.mapHeight)

        NSLayoutConstraint.activate([
            mapView.topAnchor.constraint(equalTo: container.topAnchor, constant: 6),
            mapLeading,
            mapTrailing,
            mapHeight,

            tableView.topAnchor.constraint(equalTo: mapView.bottomAnchor, constant: 8),
            tableView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])

        return AndroidResponsiveMapLayout(height: mapHeight, leading: mapLeading, trailing: mapTrailing)
    }

    /// Parses coordinates safely from JSON supporting Double, String ("52.23" or "52,23"), and alt keys
    static func parseCoordinate(_ json: JSON, keys: [String]) -> Double {
        for key in keys {
            let val = json[key]
            if let d = val.double, d != 0 {
                return d
            }
            if let s = val.string?.trimmingCharacters(in: .whitespacesAndNewlines), !s.isEmpty {
                let normalized = s.replacingOccurrences(of: ",", with: ".")
                if let d = Double(normalized), d != 0 {
                    return d
                }
            }
        }
        return 0.0
    }

    /// Renders a crisp Android 1.4.50 numbered blue map pin (replaces broken legacy ltrNONE image)
    static func makeNumberedPinImage(number: Int, color: UIColor = ServiceTheme.androidMain) -> UIImage {
        let size = CGSize(width: 34, height: 34)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            let rect = CGRect(x: 2, y: 2, width: 30, height: 30)
            ctx.cgContext.setShadow(offset: CGSize(width: 0, height: 1.5), blur: 3, color: UIColor.black.withAlphaComponent(0.32).cgColor)
            color.setFill()
            let path = UIBezierPath(ovalIn: rect)
            path.fill()
            ctx.cgContext.setShadow(offset: .zero, blur: 0, color: nil)
            UIColor.white.setStroke()
            path.lineWidth = 2.5
            path.stroke()

            let text = "\(number)" as NSString
            let attrs: [NSAttributedString.Key: Any] = [
                .font: ServiceTheme.boldFont(number >= 10 ? 11 : 13),
                .foregroundColor: UIColor.white
            ]
            let textSize = text.size(withAttributes: attrs)
            let textRect = CGRect(
                x: (size.width - textSize.width) / 2.0,
                y: (size.height - textSize.height) / 2.0,
                width: textSize.width,
                height: textSize.height
            )
            text.draw(in: textRect, withAttributes: attrs)
        }
    }

    static func annotationView(for annotation: MKAnnotation, in mapView: MKMapView) -> MKAnnotationView? {
        guard let custom = annotation as? CustomPointAnnotation else { return nil }
        let reuseID = "sa_numbered_pin"
        let view = mapView.dequeueReusableAnnotationView(withIdentifier: reuseID)
            ?? MKAnnotationView(annotation: annotation, reuseIdentifier: reuseID)
        view.annotation = annotation
        view.subviews.forEach { $0.removeFromSuperview() }
        view.image = makeNumberedPinImage(number: custom.nr)
        view.centerOffset = CGPoint(x: 0, y: 0)
        view.canShowCallout = true
        return view
    }

    /// Validates and clamps a coordinate so MapKit never throws NSInvalidArgumentException
    static func safeCoordinate(_ coord: CLLocationCoordinate2D, fallback: CLLocationCoordinate2D = CLLocationCoordinate2D(latitude: 52.2297, longitude: 21.0122)) -> CLLocationCoordinate2D {
        guard CLLocationCoordinate2DIsValid(coord),
              coord.latitude.isFinite,
              coord.longitude.isFinite else {
            return fallback
        }
        let lat = min(max(coord.latitude, -85.0), 85.0)
        let lng = min(max(coord.longitude, -180.0), 180.0)
        return CLLocationCoordinate2D(latitude: lat, longitude: lng)
    }

    /// Computes a guaranteed-valid MKCoordinateRegion from a center & radius in meters (prevents NSInvalidArgumentException on large/nationwide radii)
    static func safeRegion(center: CLLocationCoordinate2D, radiusMeters: CLLocationDistance) -> MKCoordinateRegion {
        let validCenter = safeCoordinate(center)
        let finiteRadius = radiusMeters.isFinite ? radiusMeters : 10_000.0
        let clampedSpanMeters = min(max(finiteRadius * 2.6, 800.0), 5_500_000.0)
        let raw = MKCoordinateRegion(
            center: validCenter,
            latitudinalMeters: clampedSpanMeters,
            longitudinalMeters: clampedSpanMeters
        )
        return clampRegion(raw)
    }

    /// Clamps MKCoordinateRegion center & span strictly within MapKit's safe bounds
    static func clampRegion(_ region: MKCoordinateRegion) -> MKCoordinateRegion {
        let validCenter = safeCoordinate(region.center)
        let rawLatDelta = region.span.latitudeDelta.isFinite && region.span.latitudeDelta > 0 ? region.span.latitudeDelta : 0.08
        let rawLngDelta = region.span.longitudeDelta.isFinite && region.span.longitudeDelta > 0 ? region.span.longitudeDelta : 0.08
        let maxLatDelta = max(0.002, min(140.0, (85.0 - abs(validCenter.latitude)) * 1.9))
        let latDelta = min(max(rawLatDelta, 0.001), maxLatDelta)
        let lngDelta = min(max(rawLngDelta, 0.001), 160.0)
        return MKCoordinateRegion(
            center: validCenter,
            span: MKCoordinateSpan(latitudeDelta: latDelta, longitudeDelta: lngDelta)
        )
    }

    /// Crash-proof wrapper around MKMapView.setRegion(_:animated:)
    static func safeSetRegion(_ region: MKCoordinateRegion, on mapView: MKMapView, animated: Bool) {
        let clamped = clampRegion(region)
        let fitted = mapView.regionThatFits(clamped)
        let finalRegion: MKCoordinateRegion
        if CLLocationCoordinate2DIsValid(fitted.center),
           fitted.span.latitudeDelta.isFinite, fitted.span.latitudeDelta > 0, fitted.span.latitudeDelta <= 170.0,
           fitted.span.longitudeDelta.isFinite, fitted.span.longitudeDelta > 0, fitted.span.longitudeDelta <= 340.0 {
            finalRegion = fitted
        } else {
            finalRegion = clamped
        }
        mapView.setRegion(finalRegion, animated: animated)
    }

    /// Auto-fits MKMapView camera so ALL service locations / providers are immediately visible
    static func fitMap(_ mapView: MKMapView, to annotations: [MKAnnotation], fallbackUser: User? = nil) {
        let valid = annotations.filter {
            CLLocationCoordinate2DIsValid($0.coordinate) &&
            (abs($0.coordinate.latitude) > 0.0001 || abs($0.coordinate.longitude) > 0.0001)
        }
        if valid.count == 1, let first = valid.first {
            let region = MKCoordinateRegion(
                center: first.coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.035, longitudeDelta: 0.035)
            )
            safeSetRegion(region, on: mapView, animated: true)
            return
        }
        if valid.count > 1 {
            var zoomRect = MKMapRect.null
            for ann in valid {
                let pt = MKMapPoint(safeCoordinate(ann.coordinate))
                let rect = MKMapRect(x: pt.x, y: pt.y, width: 0.1, height: 0.1)
                zoomRect = zoomRect.union(rect)
            }
            if !zoomRect.isNull {
                mapView.setVisibleMapRect(
                    zoomRect,
                    edgePadding: UIEdgeInsets(top: 44, left: 44, bottom: 44, right: 44),
                    animated: true
                )
                return
            }
        }

        // No annotations: center on user's saved coordinates if available
        if let u = fallbackUser, (abs(u.lat) > 0.0001 || abs(u.lng) > 0.0001) {
            let region = MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: u.lat, longitude: u.lng),
                span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)
            )
            safeSetRegion(region, on: mapView, animated: false)
        } else if let userLoc = mapView.userLocation.location {
            let region = MKCoordinateRegion(
                center: userLoc.coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)
            )
            safeSetRegion(region, on: mapView, animated: false)
        }
    }

    /// Installs Android 1.4.50 40x40 top-right Expand Fullscreen button + bottom-right +/- Zoom buttons on an MKMapView
    static func installMapControls(on mapView: MKMapView, in parentVC: UIViewController, title: String) {
        mapView.isUserInteractionEnabled = true
        mapView.isZoomEnabled = true
        mapView.isScrollEnabled = true
        mapView.isRotateEnabled = true
        mapView.showsUserLocation = true
        mapView.layer.cornerRadius = 10
        mapView.clipsToBounds = true

        guard let hostView = mapView.superview else { return }
        if hostView.viewWithTag(77401) != nil { return }

        let controller = AndroidMapControlsOverlay(mapView: mapView, parentVC: parentVC, title: title)
        objc_setAssociatedObject(mapView, &saMapOverlayAssocKey, controller, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)

        let m = ResponsiveMetrics.forView(hostView)

        // 1. Top-right Expand Fullscreen button (exact Android bg_map_button + ic_map_fullscreen, responsive size)
        let expandBtn = makeMapOverlayButton(symbol: "arrow.up.left.and.arrow.down.right", size: m.mapExpandButtonSize)
        expandBtn.tag = 77401
        expandBtn.accessibilityLabel = ServiceAppI18n.tr("map_enlarge")
        expandBtn.addTarget(controller, action: #selector(AndroidMapControlsOverlay.expandTapped), for: .touchUpInside)
        hostView.addSubview(expandBtn)

        // 2. Bottom-right stacked Zoom In (+) & Zoom Out (-) buttons
        let zoomInBtn = makeMapOverlayButton(symbol: "plus", size: m.mapZoomButtonSize)
        zoomInBtn.tag = 77402
        zoomInBtn.addTarget(controller, action: #selector(AndroidMapControlsOverlay.zoomInTapped), for: .touchUpInside)

        let zoomOutBtn = makeMapOverlayButton(symbol: "minus", size: m.mapZoomButtonSize)
        zoomOutBtn.tag = 77403
        zoomOutBtn.addTarget(controller, action: #selector(AndroidMapControlsOverlay.zoomOutTapped), for: .touchUpInside)

        let zoomStack = UIStackView(arrangedSubviews: [zoomInBtn, zoomOutBtn])
        zoomStack.axis = .vertical
        zoomStack.spacing = 6
        zoomStack.translatesAutoresizingMaskIntoConstraints = false
        hostView.addSubview(zoomStack)

        NSLayoutConstraint.activate([
            expandBtn.topAnchor.constraint(equalTo: mapView.topAnchor, constant: 8),
            expandBtn.trailingAnchor.constraint(equalTo: mapView.trailingAnchor, constant: -8),

            zoomStack.trailingAnchor.constraint(equalTo: mapView.trailingAnchor, constant: -8),
            zoomStack.bottomAnchor.constraint(equalTo: mapView.bottomAnchor, constant: -8)
        ])
    }

    static func makeMapOverlayButton(symbol: String, size: CGFloat) -> UIButton {
        let btn = UIButton(type: .system)
        let cfg = UIImage.SymbolConfiguration(pointSize: size > 36 ? 16 : 15, weight: .bold)
        btn.setImage(UIImage(systemName: symbol, withConfiguration: cfg), for: .normal)
        btn.tintColor = ServiceTheme.androidDarkText
        btn.backgroundColor = UIColor.white.withAlphaComponent(0.95)
        btn.layer.cornerRadius = 8
        btn.layer.shadowColor = UIColor.black.cgColor
        btn.layer.shadowOpacity = 0.22
        btn.layer.shadowRadius = 4
        btn.layer.shadowOffset = CGSize(width: 0, height: 2)
        btn.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            btn.widthAnchor.constraint(equalToConstant: size),
            btn.heightAnchor.constraint(equalToConstant: size)
        ])
        return btn
    }
}

// MARK: - Android 1.4.50 Fullscreen Interactive Map Modal

final class AndroidFullscreenMapViewController: UIViewController, MKMapViewDelegate {
    private let mapView = MKMapView()
    private let items: [CustomPointAnnotation]
    private let initialRegion: MKCoordinateRegion
    private let screenTitle: String

    init(annotations: [CustomPointAnnotation], initialRegion: MKCoordinateRegion, title: String) {
        self.items = annotations
        self.initialRegion = initialRegion
        self.screenTitle = title
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ServiceTheme.androidInputBg
        navigationItem.title = screenTitle
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        navigationItem.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: self, action: #selector(closeTapped))
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: ServiceAppI18n.tr("close"),
            style: .plain,
            target: self,
            action: #selector(closeTapped)
        )
        navigationItem.rightBarButtonItem?.tintColor = ServiceTheme.androidMain

        mapView.delegate = self
        mapView.isZoomEnabled = true
        mapView.isScrollEnabled = true
        mapView.isRotateEnabled = true
        mapView.showsUserLocation = true
        mapView.showsCompass = true
        mapView.showsScale = true
        mapView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(mapView)

        let zoomIn = AndroidMapHelper.makeMapOverlayButton(symbol: "plus", size: 44)
        zoomIn.addTarget(self, action: #selector(zoomInTapped), for: .touchUpInside)

        let zoomOut = AndroidMapHelper.makeMapOverlayButton(symbol: "minus", size: 44)
        zoomOut.addTarget(self, action: #selector(zoomOutTapped), for: .touchUpInside)

        let fitBtn = AndroidMapHelper.makeMapOverlayButton(symbol: "scope", size: 44)
        fitBtn.tintColor = ServiceTheme.androidMain
        fitBtn.addTarget(self, action: #selector(fitAllTapped), for: .touchUpInside)

        let controls = UIStackView(arrangedSubviews: [fitBtn, zoomIn, zoomOut])
        controls.axis = .vertical
        controls.spacing = 10
        controls.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(controls)

        NSLayoutConstraint.activate([
            mapView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            mapView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            mapView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            mapView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            controls.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            controls.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -24)
        ])

        // Clone annotations so we don't steal them from the parent MKMapView
        let cloned: [CustomPointAnnotation] = items.map { src in
            let ann = CustomPointAnnotation()
            ann.coordinate = src.coordinate
            ann.nr = src.nr
            ann.title = src.title
            ann.subtitle = src.subtitle
            return ann
        }
        mapView.addAnnotations(cloned)

        if !cloned.isEmpty {
            AndroidMapHelper.fitMap(mapView, to: cloned)
        } else {
            AndroidMapHelper.safeSetRegion(initialRegion, on: mapView, animated: false)
        }
    }

    @objc private func closeTapped() {
        dismiss(animated: true)
    }

    @objc private func zoomInTapped() {
        var r = mapView.region
        r.span.latitudeDelta = max(r.span.latitudeDelta * 0.5, 0.001)
        r.span.longitudeDelta = max(r.span.longitudeDelta * 0.5, 0.001)
        AndroidMapHelper.safeSetRegion(r, on: mapView, animated: true)
    }

    @objc private func zoomOutTapped() {
        var r = mapView.region
        r.span.latitudeDelta = min(r.span.latitudeDelta * 2.0, 120.0)
        r.span.longitudeDelta = min(r.span.longitudeDelta * 2.0, 160.0)
        AndroidMapHelper.safeSetRegion(r, on: mapView, animated: true)
    }

    @objc private func fitAllTapped() {
        let anns = mapView.annotations.filter { !($0 is MKUserLocation) }
        if !anns.isEmpty {
            AndroidMapHelper.fitMap(mapView, to: anns)
        }
    }

    func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        return AndroidMapHelper.annotationView(for: annotation, in: mapView)
    }
}
