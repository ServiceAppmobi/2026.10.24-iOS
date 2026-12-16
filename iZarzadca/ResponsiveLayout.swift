//
//  ResponsiveLayout.swift
//  ServiceApp (iOS 15+, Swift 5 — Responsive Screen Metrics matching Android 1.4.50 360dp×800dp Baseline)
//
//  Computes proportional dimensions, typography, button heights, card spacing, and map heights
//  dynamically from the current viewport size (iPhone SE -> iPhone 16 -> Pro Max -> iPad).
//

import UIKit

struct ResponsiveMetrics: Equatable {
    let viewportSize: CGSize
    let widthScale: CGFloat
    let heightScale: CGFloat
    let isCompactHeight: Bool
    let isRegularWidth: Bool

    static func forSize(_ rawSize: CGSize) -> ResponsiveMetrics {
        let fallback = UIScreen.main.bounds.size
        let width = rawSize.width > 0 ? rawSize.width : fallback.width
        let height = rawSize.height > 0 ? rawSize.height : fallback.height
        let size = CGSize(width: width, height: height)

        // Android 1.4.50 baseline: 360dp width × 800dp height
        let wScale = min(max(width / 360.0, 0.88), 1.24)
        let hScale = min(max(height / 800.0, 0.84), 1.18)

        return ResponsiveMetrics(
            viewportSize: size,
            widthScale: wScale,
            heightScale: hScale,
            isCompactHeight: height < 700,
            isRegularWidth: width >= 600
        )
    }

    static func forView(_ view: UIView?) -> ResponsiveMetrics {
        if let v = view, v.bounds.width > 0, v.bounds.height > 0 {
            // Use the hosting window size when available so child VCs scale consistently with the device screen
            if let win = v.window, win.bounds.width > 0, win.bounds.height > 0 {
                return forSize(win.bounds.size)
            }
            return forSize(v.bounds.size)
        }
        return forSize(ServiceTheme.keyWindow?.bounds.size ?? UIScreen.main.bounds.size)
    }

    // MARK: - Responsive Proportions (1:1 Android 1.4.50 Ratios)

    /// Standard screen horizontal margin (Android 16dp -> ~16–20pt)
    var horizontalMargin: CGFloat {
        if isRegularWidth { return 28 }
        return (16.0 * widthScale).rounded()
    }

    /// Wide screen horizontal margin for auth/empty action stacks (Android 24dp -> ~21–28pt)
    var wideHorizontalMargin: CGFloat {
        if isRegularWidth { return 40 }
        return (24.0 * widthScale).rounded()
    }

    /// Vertical spacing between major sections (Android 14dp)
    var sectionSpacing: CGFloat {
        (14.0 * heightScale).rounded()
    }

    /// Spacing between stacked items/buttons (Android 10–12dp)
    var itemSpacing: CGFloat {
        (10.0 * heightScale).rounded()
    }

    /// Card inner padding (Android 16–18dp)
    var cardPadding: CGFloat {
        (16.0 * widthScale).rounded()
    }

    /// Primary CTA button height (Android ServiceApp.Button minHeight=52dp on 800dp)
    var primaryButtonHeight: CGFloat {
        min(max((50.0 * heightScale).rounded(), 44), 56)
    }

    /// Secondary / outlined button height (Android 48dp)
    var secondaryButtonHeight: CGFloat {
        min(max((46.0 * heightScale).rounded(), 42), 52)
    }

    /// Compact bottom-bar button height (Android 44dp)
    var compactButtonHeight: CGFloat {
        min(max((42.0 * heightScale).rounded(), 38), 46)
    }

    /// Text input / dropdown row height (Android 52–54dp)
    var inputHeight: CGFloat {
        min(max((52.0 * heightScale).rounded(), 46), 58)
    }

    /// Map height matching Android 1.4.50 @dimen/map_height = 180dp on 800dp (~22.5% of screen height)
    var mapHeight: CGFloat {
        min(max((viewportSize.height * 0.225).rounded(), 152), 224)
    }

    /// Map overlay control button size (Android 40dp fullscreen / 34dp zoom)
    var mapExpandButtonSize: CGFloat {
        min(max((38.0 * widthScale).rounded(), 34), 44)
    }

    var mapZoomButtonSize: CGFloat {
        min(max((34.0 * widthScale).rounded(), 30), 40)
    }

    /// TopBar row height (Android 44–48dp)
    var topBarHeight: CGFloat {
        min(max((44.0 * heightScale).rounded(), 40), 52)
    }

    /// TopBar circular icon pill size (Android 36dp)
    var topBarIconSize: CGFloat {
        min(max((36.0 * widthScale).rounded(), 32), 42)
    }

    /// Corner radii scaled cleanly
    var buttonCornerRadius: CGFloat {
        min(max((12.0 * widthScale).rounded(), 10), 16)
    }

    var cardCornerRadius: CGFloat {
        min(max((16.0 * widthScale).rounded(), 12), 20)
    }

    var wizardCardCornerRadius: CGFloat {
        min(max((20.0 * widthScale).rounded(), 16), 24)
    }

    /// Maximum readable content width on iPad / landscape screens
    var maxContentWidth: CGFloat {
        isRegularWidth ? min(viewportSize.width - 48, 600) : viewportSize.width
    }

    /// Responsive font scaling clamped to preserve legibility on both SE and Pro Max
    func fontSize(_ base: CGFloat) -> CGFloat {
        let clampedScale = min(max(widthScale, 0.90), 1.14)
        return (base * clampedScale).rounded()
    }
}

// MARK: - Order Service primary button (identical on Steps 1-5, reference: Step 2)
extension UIViewController {
    /// Moves `button` into a white sticky footer with exactly the Step 2
    /// dimensions: height `primaryButtonHeight`, leading/trailing
    /// `horizontalMargin`, 10pt above the safe area, gradient + corner radius.
    @discardableResult
    func installOrderPrimaryFooter(button: UIButton) -> UIView {
        let m = ResponsiveMetrics.forView(view)
        // Storyboard content is often anchored ONLY to this button
        // (Step 4: button.top = scrollView.bottom + 8; Step 5:
        // button.top = contentView.bottom + 20). Deactivating those
        // constraints without a replacement collapses the content to
        // zero height — Step 4 shipped blank in build 180. Remember
        // such siblings so they can be re-pinned to the footer, and
        // remember views hung below the button (legacy progress bar
        // image) so they can be hidden instead of floating loose.
        var contentAboveButton: [(view: UIView, gap: CGFloat)] = []
        var viewsBelowButton: [UIView] = []
        var scan: [UIView] = [view]
        while let v = scan.popLast() {
            for c in v.constraints where c.isActive {
                let first = c.firstItem as? UIView
                let second = c.secondItem as? UIView
                if first === button, c.firstAttribute == .top,
                   let other = second, other !== view, c.secondAttribute == .bottom {
                    contentAboveButton.append((other, c.constant))
                } else if second === button, c.secondAttribute == .top,
                          let other = first, other !== view, c.firstAttribute == .bottom {
                    contentAboveButton.append((other, -c.constant))
                } else if first === button, c.firstAttribute == .bottom,
                          let other = second, other !== view, c.secondAttribute == .top {
                    viewsBelowButton.append(other)
                } else if second === button, c.secondAttribute == .bottom,
                          let other = first, other !== view, c.firstAttribute == .top {
                    viewsBelowButton.append(other)
                }
            }
            scan.append(contentsOf: v.subviews)
        }
        // Drop storyboard/legacy constraints that sized or placed the button.
        var stack: [UIView] = [view]
        while let v = stack.popLast() {
            let stale = v.constraints.filter {
                ($0.firstItem as? UIView) === button || ($0.secondItem as? UIView) === button
            }
            NSLayoutConstraint.deactivate(stale)
            stack.append(contentsOf: v.subviews)
        }
        NSLayoutConstraint.deactivate(button.constraints)
        button.removeFromSuperview()
        button.isHidden = false
        button.translatesAutoresizingMaskIntoConstraints = false
        button.contentEdgeInsets = .zero
        button.setTitleColor(.white, for: .normal)
        button.titleLabel?.font = ServiceTheme.boldFont(m.fontSize(15.5))
        button.layer.cornerRadius = m.buttonCornerRadius
        ServiceTheme.styleAndroidGradientButton(button)
        // Gradient layer now autoresizes with the button (was fixed 420pt
        // wide when bounds were empty, spilling past the right edge on
        // Step 1); refresh once for storyboard buttons with stale frames.
        ServiceTheme.refreshAndroidGradientFrame(button)

        let footer = UIView()
        footer.backgroundColor = .white
        footer.layer.shadowColor = UIColor.black.cgColor
        footer.layer.shadowOpacity = 0.06
        footer.layer.shadowRadius = 8
        footer.layer.shadowOffset = CGSize(width: 0, height: -2)
        footer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(footer)

        let topBorder = UIView()
        topBorder.backgroundColor = UIColor(red: 226/255.0, green: 232/255.0, blue: 240/255.0, alpha: 1.0)
        topBorder.translatesAutoresizingMaskIntoConstraints = false
        footer.addSubview(topBorder)
        footer.addSubview(button)

        NSLayoutConstraint.activate([
            footer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            footer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            footer.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            topBorder.topAnchor.constraint(equalTo: footer.topAnchor),
            topBorder.leadingAnchor.constraint(equalTo: footer.leadingAnchor),
            topBorder.trailingAnchor.constraint(equalTo: footer.trailingAnchor),
            topBorder.heightAnchor.constraint(equalToConstant: 1),
            button.topAnchor.constraint(equalTo: footer.topAnchor, constant: 10),
            button.leadingAnchor.constraint(equalTo: footer.leadingAnchor, constant: m.horizontalMargin),
            button.trailingAnchor.constraint(equalTo: footer.trailingAnchor, constant: -m.horizontalMargin),
            button.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -10),
            button.heightAnchor.constraint(equalToConstant: m.primaryButtonHeight)
        ])
        // Re-pin content that was anchored to the button (see above) to
        // the footer top, restoring its height; hide the legacy
        // progress-bar image that sat below the button.
        for (content, gap) in contentAboveButton where content.superview != nil {
            content.bottomAnchor.constraint(equalTo: footer.topAnchor,
                                            constant: -max(gap, 0)).isActive = true
        }
        for legacy in viewsBelowButton {
            legacy.isHidden = true
        }
        view.bringSubviewToFront(footer)
        return footer
    }
}
