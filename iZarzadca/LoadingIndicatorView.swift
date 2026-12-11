//
//  LoadingIndicatorView.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 Glowing Loading Popup)
//

import UIKit

class LoadingView {

    static var currentOverlay: UIView?
    private static weak var currentSpinner: ServiceAppSweepSpinnerView?

    static func cover() {
        guard let currentMainWindow = ServiceTheme.keyWindow else {
            return
        }
        cover(currentMainWindow, loadingText: nil)
    }

    static func cover(_ loadingText: String) {
        guard let currentMainWindow = ServiceTheme.keyWindow else {
            return
        }
        cover(currentMainWindow, loadingText: loadingText)
    }

    static func cover(_ overlayTarget: UIView) {
        cover(overlayTarget, loadingText: nil)
    }

    static func cover(_ overlayTarget: UIView, loadingText: String?) {
        let work = {
            hide()

            let overlay = UIView(frame: overlayTarget.bounds)
            overlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            overlay.backgroundColor = UIColor.black.withAlphaComponent(0.48)
            overlay.alpha = 0
            overlayTarget.addSubview(overlay)
            overlayTarget.bringSubviewToFront(overlay)

            let card = ServiceAppPopupCardView()
            overlay.addSubview(card)
            NSLayoutConstraint.activate([
                card.centerXAnchor.constraint(equalTo: overlay.centerXAnchor),
                card.centerYAnchor.constraint(equalTo: overlay.centerYAnchor),
                card.widthAnchor.constraint(equalToConstant: 268)
            ])

            let titleLabel = UILabel()
            titleLabel.text = ServiceAppI18n.tr("loading_title")
            titleLabel.textColor = .white
            titleLabel.font = ServiceTheme.boldFont(17)
            titleLabel.textAlignment = .center
            card.bodyStack.addArrangedSubview(titleLabel)

            let spinnerRow = UIStackView()
            spinnerRow.axis = .horizontal
            spinnerRow.alignment = .center
            spinnerRow.spacing = 12

            let spinner = ServiceAppSweepSpinnerView()
            spinner.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                spinner.widthAnchor.constraint(equalToConstant: 32),
                spinner.heightAnchor.constraint(equalToConstant: 32)
            ])
            spinner.startAnimating()
            currentSpinner = spinner

            let waitLabel = UILabel()
            waitLabel.text = (loadingText?.isEmpty == false) ? loadingText : ServiceAppI18n.tr("please_wait")
            waitLabel.textColor = ServiceTheme.cardBodyText
            waitLabel.font = ServiceTheme.regularFont(15)
            waitLabel.numberOfLines = 2

            spinnerRow.addArrangedSubview(spinner)
            spinnerRow.addArrangedSubview(waitLabel)

            let spinnerContainer = UIView()
            spinnerRow.translatesAutoresizingMaskIntoConstraints = false
            spinnerContainer.addSubview(spinnerRow)
            NSLayoutConstraint.activate([
                spinnerRow.centerXAnchor.constraint(equalTo: spinnerContainer.centerXAnchor),
                spinnerRow.topAnchor.constraint(equalTo: spinnerContainer.topAnchor, constant: 4),
                spinnerRow.bottomAnchor.constraint(equalTo: spinnerContainer.bottomAnchor, constant: 4),
                spinnerRow.leadingAnchor.constraint(greaterThanOrEqualTo: spinnerContainer.leadingAnchor),
                spinnerRow.trailingAnchor.constraint(lessThanOrEqualTo: spinnerContainer.trailingAnchor)
            ])
            card.bodyStack.addArrangedSubview(spinnerContainer)

            UIView.animate(withDuration: 0.16) {
                overlay.alpha = 1
            }

            currentOverlay = overlay
        }

        if Thread.isMainThread {
            work()
        } else {
            DispatchQueue.main.async(execute: work)
        }
    }

    static func hide() {
        let work = {
            currentSpinner?.stopAnimating()
            currentSpinner = nil
            currentOverlay?.removeFromSuperview()
            currentOverlay = nil
        }
        if Thread.isMainThread {
            work()
        } else {
            DispatchQueue.main.async(execute: work)
        }
    }
}
