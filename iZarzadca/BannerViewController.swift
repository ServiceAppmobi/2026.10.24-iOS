//
//  BannerViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — Full-Screen Edge-to-Edge Container, Legacy Video Banner Removed)
//

import UIKit
import AVKit
import AVFoundation

class BannerViewController: UIViewController {

    var playerController: AVPlayerViewController?
    var player: AVPlayer?
    @IBOutlet weak var bannerPlaceholder: UIView!

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ServiceTheme.m3Surface
        edgesForExtendedLayout = .all
        extendedLayoutIncludesOpaqueBars = true

        // Android 1.4.50 does NOT show the legacy 2017 video banner and stretches edge-to-edge.
        // Removing bannerPlaceholder deactivates the legacy 7.5% height constraint and bottom gap,
        // and re-pinning every remaining embedded containerView 0,0,0,0 eliminates top/bottom gaps.
        if let placeholder = bannerPlaceholder {
            placeholder.isHidden = true
            placeholder.removeFromSuperview()
        }

        let containerSubviews = view.subviews.filter { sub in
            !(sub is UILayoutSupport)
        }
        if !containerSubviews.isEmpty {
            let constraintsToRemove = view.constraints.filter { constraint in
                let firstIsContainer = (constraint.firstItem as? UIView).map { containerSubviews.contains($0) } ?? false
                let secondIsContainer = (constraint.secondItem as? UIView).map { containerSubviews.contains($0) } ?? false
                return firstIsContainer || secondIsContainer
            }
            NSLayoutConstraint.deactivate(constraintsToRemove)

            for sub in containerSubviews {
                sub.translatesAutoresizingMaskIntoConstraints = false
                NSLayoutConstraint.activate([
                    sub.topAnchor.constraint(equalTo: view.topAnchor),
                    sub.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                    sub.trailingAnchor.constraint(equalTo: view.trailingAnchor),
                    sub.bottomAnchor.constraint(equalTo: view.bottomAnchor)
                ])
            }
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        bannerPlaceholder?.isHidden = true
    }

    @objc func playerItemDidReachEnd(notification: NSNotification) {
        self.player?.seek(to: CMTime.zero)
        self.player?.play()
    }
}
