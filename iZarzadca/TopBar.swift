//
//  TopBar.swift
//  ServiceApp (iOS 15+, Swift 5 — Reusable, Stateless, State-Hoisted TopBar Component)
//
//  Strict unidirectional data flow:
//  - ZERO internal mutable domain state (no internal `remember` / state ownership).
//  - All visual state is hoisted into immutable `TopBar.State` passed via `render(state:)`.
//  - All user events flow upward via `TopBar.Actions` closures (`onBack`, `onTrailingTap`).
//  - Fully responsive to screen size via `state.metrics`.
//

import UIKit

final class TopBar: UIView {

    // MARK: - Hoisted Immutable State & Callbacks

    enum TrailingContent: Equatable {
        case none
        case accentBadge(symbolName: String, backgroundColor: UIColor, iconTint: UIColor, cornerRadius: CGFloat? = nil)
        case iconButton(symbolName: String, tintColor: UIColor, accessibilityLabel: String?)
    }

    struct StepProgress: Equatable {
        let caption: String
        let percentText: String
        let progress: Float
        let accentColor: UIColor
        let fillColor: UIColor
        let captionColor: UIColor
        let trackColor: UIColor

        init(
            caption: String,
            percentText: String,
            progress: Float,
            accentColor: UIColor,
            fillColor: UIColor? = nil,
            captionColor: UIColor? = nil,
            trackColor: UIColor
        ) {
            self.caption = caption
            self.percentText = percentText
            self.progress = progress
            self.accentColor = accentColor
            self.fillColor = fillColor ?? accentColor
            self.captionColor = captionColor ?? accentColor
            self.trackColor = trackColor
        }
    }

    struct State: Equatable {
        let title: String
        let showsBackButton: Bool
        let trailing: TrailingContent
        let stepProgress: StepProgress?
        let backgroundColor: UIColor
        let titleColor: UIColor
        let accentColor: UIColor
        let borderColor: UIColor
        let backButtonBackgroundColor: UIColor
        let backButtonIconTint: UIColor
        let backButtonCornerRadius: CGFloat?
        let metrics: ResponsiveMetrics

        init(
            title: String,
            showsBackButton: Bool = true,
            trailing: TrailingContent = .none,
            stepProgress: StepProgress? = nil,
            backgroundColor: UIColor = UIColor(red: 248/255.0, green: 250/255.0, blue: 252/255.0, alpha: 1.0),
            titleColor: UIColor = UIColor(red: 15/255.0, green: 23/255.0, blue: 42/255.0, alpha: 1.0),
            accentColor: UIColor = UIColor(red: 22/255.0, green: 65/255.0, blue: 148/255.0, alpha: 1.0),
            borderColor: UIColor = UIColor(red: 226/255.0, green: 232/255.0, blue: 240/255.0, alpha: 1.0),
            backButtonBackgroundColor: UIColor = .white,
            backButtonIconTint: UIColor? = nil,
            backButtonCornerRadius: CGFloat? = nil,
            metrics: ResponsiveMetrics = .forView(nil)
        ) {
            self.title = title
            self.showsBackButton = showsBackButton
            self.trailing = trailing
            self.stepProgress = stepProgress
            self.backgroundColor = backgroundColor
            self.titleColor = titleColor
            self.accentColor = accentColor
            self.borderColor = borderColor
            self.backButtonBackgroundColor = backButtonBackgroundColor
            self.backButtonIconTint = backButtonIconTint ?? accentColor
            self.backButtonCornerRadius = backButtonCornerRadius
            self.metrics = metrics
        }
    }

    struct Actions {
        var onBack: (() -> Void)?
        var onTrailingTap: (() -> Void)?

        init(onBack: (() -> Void)? = nil, onTrailingTap: (() -> Void)? = nil) {
            self.onBack = onBack
            self.onTrailingTap = onTrailingTap
        }
    }

    // MARK: - Hoisted Event Handlers (no internal domain state)

    var actions: Actions

    // MARK: - Subviews

    private let rootStack = UIStackView()
    private let headerRow = UIView()
    private let backButton = UIButton(type: .system)
    private let titleLabel = UILabel()
    private let trailingButton = UIButton(type: .system)

    private let progressContainer = UIStackView()
    private let stepCaptionLabel = UILabel()
    private let stepPercentLabel = UILabel()
    private let progressTrackView = UIView()
    private let progressFillView = UIView()
    private var progressFillWidthConstraint: NSLayoutConstraint?

    // Dynamic responsive constraints
    private var headerHeightConstraint: NSLayoutConstraint!
    private var backWidthConstraint: NSLayoutConstraint!
    private var backHeightConstraint: NSLayoutConstraint!
    private var trailingWidthConstraint: NSLayoutConstraint!
    private var trailingHeightConstraint: NSLayoutConstraint!
    private var rootLeadingConstraint: NSLayoutConstraint!
    private var rootTrailingConstraint: NSLayoutConstraint!

    // MARK: - Init

    init(state: State, actions: Actions = Actions()) {
        self.actions = actions
        super.init(frame: .zero)
        setupHierarchy()
        render(state: state, animated: false)
    }

    required init?(coder: NSCoder) {
        self.actions = Actions()
        super.init(coder: coder)
        setupHierarchy()
    }

    // MARK: - Layout Setup

    private func setupHierarchy() {
        translatesAutoresizingMaskIntoConstraints = false

        rootStack.axis = .vertical
        rootStack.alignment = .fill
        rootStack.spacing = 8
        rootStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(rootStack)

        headerRow.translatesAutoresizingMaskIntoConstraints = false
        rootStack.addArrangedSubview(headerRow)

        backButton.backgroundColor = .white
        backButton.layer.borderWidth = 0
        backButton.addTarget(self, action: #selector(handleBackTapped), for: .touchUpInside)
        backButton.translatesAutoresizingMaskIntoConstraints = false
        headerRow.addSubview(backButton)

        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 1
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.8
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        headerRow.addSubview(titleLabel)

        trailingButton.addTarget(self, action: #selector(handleTrailingTapped), for: .touchUpInside)
        trailingButton.translatesAutoresizingMaskIntoConstraints = false
        headerRow.addSubview(trailingButton)

        // Optional Step Progress Section
        progressContainer.axis = .vertical
        progressContainer.alignment = .fill
        progressContainer.spacing = 6
        progressContainer.translatesAutoresizingMaskIntoConstraints = false

        let captionRow = UIStackView(arrangedSubviews: [stepCaptionLabel, UIView(), stepPercentLabel])
        captionRow.axis = .horizontal
        captionRow.alignment = .center
        captionRow.spacing = 8
        stepPercentLabel.textAlignment = .right
        stepPercentLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        progressContainer.addArrangedSubview(captionRow)

        progressTrackView.layer.cornerRadius = 3
        progressTrackView.clipsToBounds = true
        progressTrackView.translatesAutoresizingMaskIntoConstraints = false
        progressTrackView.heightAnchor.constraint(equalToConstant: 6).isActive = true

        progressFillView.layer.cornerRadius = 3
        progressFillView.translatesAutoresizingMaskIntoConstraints = false
        progressTrackView.addSubview(progressFillView)

        let initialFill = progressFillView.widthAnchor.constraint(equalTo: progressTrackView.widthAnchor, multiplier: 0.25)
        progressFillWidthConstraint = initialFill

        NSLayoutConstraint.activate([
            progressFillView.topAnchor.constraint(equalTo: progressTrackView.topAnchor),
            progressFillView.bottomAnchor.constraint(equalTo: progressTrackView.bottomAnchor),
            progressFillView.leadingAnchor.constraint(equalTo: progressTrackView.leadingAnchor),
            initialFill
        ])

        progressContainer.addArrangedSubview(progressTrackView)
        rootStack.addArrangedSubview(progressContainer)

        headerHeightConstraint = headerRow.heightAnchor.constraint(equalToConstant: 44)
        backWidthConstraint = backButton.widthAnchor.constraint(equalToConstant: 36)
        backHeightConstraint = backButton.heightAnchor.constraint(equalToConstant: 36)
        trailingWidthConstraint = trailingButton.widthAnchor.constraint(equalToConstant: 36)
        trailingHeightConstraint = trailingButton.heightAnchor.constraint(equalToConstant: 36)
        rootLeadingConstraint = rootStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16)
        rootTrailingConstraint = rootStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16)

        NSLayoutConstraint.activate([
            rootStack.topAnchor.constraint(equalTo: topAnchor, constant: 0),
            rootLeadingConstraint,
            rootTrailingConstraint,
            rootStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: 0),

            headerHeightConstraint,

            backButton.leadingAnchor.constraint(equalTo: headerRow.leadingAnchor),
            backButton.centerYAnchor.constraint(equalTo: headerRow.centerYAnchor),
            backWidthConstraint,
            backHeightConstraint,

            trailingButton.trailingAnchor.constraint(equalTo: headerRow.trailingAnchor),
            trailingButton.centerYAnchor.constraint(equalTo: headerRow.centerYAnchor),
            trailingWidthConstraint,
            trailingHeightConstraint,

            titleLabel.centerYAnchor.constraint(equalTo: headerRow.centerYAnchor),
            titleLabel.leadingAnchor.constraint(equalTo: backButton.trailingAnchor, constant: 10),
            titleLabel.trailingAnchor.constraint(equalTo: trailingButton.leadingAnchor, constant: -10)
        ])
    }

    // MARK: - Pure Render from Hoisted State

    func render(state: State, animated: Bool = false) {
        let m = state.metrics
        let iconSize = m.topBarIconSize

        backgroundColor = state.backgroundColor

        rootLeadingConstraint.constant = m.horizontalMargin
        rootTrailingConstraint.constant = -m.horizontalMargin
        headerHeightConstraint.constant = state.title.isEmpty ? 0 : m.topBarHeight

        backWidthConstraint.constant = iconSize
        backHeightConstraint.constant = iconSize
        backButton.backgroundColor = state.backButtonBackgroundColor
        backButton.layer.cornerRadius = state.backButtonCornerRadius ?? (iconSize / 2.0)
        let usesWhiteBorder = state.backButtonBackgroundColor == .white
        backButton.layer.borderWidth = usesWhiteBorder ? 1 : 0
        backButton.layer.borderColor = state.borderColor.cgColor
        backButton.tintColor = state.backButtonIconTint
        let backCfg = UIImage.SymbolConfiguration(pointSize: m.fontSize(15), weight: .bold)
        backButton.setImage(UIImage(systemName: "chevron.left", withConfiguration: backCfg), for: .normal)
        backButton.isHidden = !state.showsBackButton

        titleLabel.text = state.title
        titleLabel.font = ServiceTheme.boldFont(m.fontSize(18))
        titleLabel.textColor = state.titleColor

        trailingWidthConstraint.constant = iconSize
        trailingHeightConstraint.constant = iconSize

        switch state.trailing {
        case .none:
            trailingButton.isHidden = true
            trailingButton.isUserInteractionEnabled = false
        case .accentBadge(let symbolName, let bgColor, let iconTint, let customRadius):
            trailingButton.isHidden = false
            trailingButton.isUserInteractionEnabled = (actions.onTrailingTap != nil)
            trailingButton.backgroundColor = bgColor
            trailingButton.layer.cornerRadius = customRadius ?? (iconSize / 2.0)
            trailingButton.layer.borderWidth = 0
            trailingButton.tintColor = iconTint
            let cfg = UIImage.SymbolConfiguration(pointSize: m.fontSize(15), weight: .semibold)
            trailingButton.setImage(UIImage(systemName: symbolName, withConfiguration: cfg), for: .normal)
            trailingButton.accessibilityLabel = nil
        case .iconButton(let symbolName, let tintColor, let a11y):
            trailingButton.isHidden = false
            trailingButton.isUserInteractionEnabled = true
            trailingButton.backgroundColor = .white
            trailingButton.layer.cornerRadius = iconSize / 2.0
            trailingButton.layer.borderWidth = 1
            trailingButton.layer.borderColor = state.borderColor.cgColor
            trailingButton.tintColor = tintColor
            let cfg = UIImage.SymbolConfiguration(pointSize: m.fontSize(15), weight: .bold)
            trailingButton.setImage(UIImage(systemName: symbolName, withConfiguration: cfg), for: .normal)
            trailingButton.accessibilityLabel = a11y
        }

        if let step = state.stepProgress {
            progressContainer.isHidden = false
            stepCaptionLabel.text = step.caption
            stepCaptionLabel.font = ServiceTheme.boldFont(m.fontSize(13))
            stepCaptionLabel.textColor = step.captionColor

            stepPercentLabel.text = step.percentText
            stepPercentLabel.font = ServiceTheme.boldFont(m.fontSize(13))
            stepPercentLabel.textColor = step.accentColor

            progressTrackView.backgroundColor = step.trackColor
            progressFillView.backgroundColor = step.fillColor

            let clamped = CGFloat(min(max(step.progress, 0.02), 1.0))
            progressFillWidthConstraint?.isActive = false
            let newConstraint = progressFillView.widthAnchor.constraint(equalTo: progressTrackView.widthAnchor, multiplier: clamped)
            newConstraint.isActive = true
            progressFillWidthConstraint = newConstraint

            if animated {
                UIView.animate(withDuration: 0.22) {
                    self.progressTrackView.layoutIfNeeded()
                }
            }
        } else {
            progressContainer.isHidden = true
        }
    }

    // MARK: - Event Forwarding

    @objc private func handleBackTapped() {
        actions.onBack?()
    }

    @objc private func handleTrailingTapped() {
        actions.onTrailingTap?()
    }
}


// MARK: - Shared Service Request Progress Header

enum OrderServiceProgressHeader {
    static let height: CGFloat = 44

    static func install(on controller: UIViewController, step: Int) {
        let clampedStep = min(max(step, 1), 5)
        let metrics = ResponsiveMetrics.forView(controller.view)
        let promoBlue = UIColor(red: 22/255.0, green: 65/255.0, blue: 148/255.0, alpha: 1.0)
        let progressCyan = UIColor(red: 89/255.0, green: 201/255.0, blue: 247/255.0, alpha: 1.0)
        let border = UIColor(red: 226/255.0, green: 232/255.0, blue: 240/255.0, alpha: 1.0)
        let caption = String(format: NSLocalizedString("order_progress_step", comment: ""), clampedStep)

        controller.navigationItem.title = NSLocalizedString("Zamówienie zlecenia", comment: "")

        let header = TopBar(
            state: TopBar.State(
                title: "",
                showsBackButton: false,
                trailing: .none,
                stepProgress: TopBar.StepProgress(
                    caption: caption,
                    percentText: "\(clampedStep * 20)%",
                    progress: Float(clampedStep) / 5.0,
                    accentColor: promoBlue,
                    fillColor: progressCyan,
                    captionColor: promoBlue,
                    trackColor: border
                ),
                backgroundColor: UIColor(red: 248/255.0, green: 250/255.0, blue: 252/255.0, alpha: 1.0),
                titleColor: UIColor(red: 15/255.0, green: 23/255.0, blue: 42/255.0, alpha: 1.0),
                accentColor: promoBlue,
                borderColor: border,
                backButtonBackgroundColor: .white,
                backButtonIconTint: promoBlue,
                metrics: metrics
            )
        )
        header.translatesAutoresizingMaskIntoConstraints = false
        controller.view.addSubview(header)
        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: controller.view.safeAreaLayoutGuide.topAnchor),
            header.leadingAnchor.constraint(equalTo: controller.view.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: controller.view.trailingAnchor),
            header.heightAnchor.constraint(equalToConstant: height)
        ])

        // Shift only the main content container, never the sticky footer.
        func containsServiceRequestContent(_ candidate: UIView) -> Bool {
            if candidate is UIScrollView { return true }
            if candidate.subviews.contains(where: { $0 is UITableView }) { return true }
            return candidate.subviews.contains(where: containsServiceRequestContent)
        }

        let contentRoot: UIView?
        if clampedStep == 1 {
            contentRoot = controller.view.subviews.first {
                ($0 as? UILabel)?.text == NSLocalizedString("Krok 1 z 5", comment: "")
            }
        } else {
            contentRoot = controller.view.subviews.first(where: containsServiceRequestContent)
        }

        if let contentRoot {
            controller.view.constraints
                .filter { ($0.firstItem as? UIView) === contentRoot && $0.firstAttribute == .top }
                .forEach { $0.constant += height }
        }

        if clampedStep == 1 {
            controller.view.subviews.compactMap { $0 as? UILabel }
                .filter { $0.text == NSLocalizedString("Krok 1 z 5", comment: "") }
                .forEach { $0.isHidden = true }
        }

        let legacyProgressName = "barPROGRESSstep\(clampedStep)of5"
        func hideLegacyProgress(in view: UIView) {
            if let imageView = view as? UIImageView,
               let legacyImage = UIImage(named: legacyProgressName),
               imageView.image == legacyImage {
                imageView.isHidden = true
            }
            view.subviews.forEach(hideLegacyProgress)
        }
        hideLegacyProgress(in: controller.view)
        controller.view.bringSubviewToFront(header)
    }
}
