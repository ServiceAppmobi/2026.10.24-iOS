//
//  ProductCard.swift
//  ServiceApp (iOS 15+, Swift 5 — Reusable, Stateless, State-Hoisted ProductCard Component)
//
//  Strict unidirectional data flow:
//  - ZERO internal mutable state (selection, enabled state, badges, and pricing are hoisted
//    into immutable `ProductCard.State` passed via `render(state:)`).
//  - All user interactions emit upward via `ProductCard.Actions` callbacks.
//  - Responsive layout & typography driven by `state.metrics`.
//

import UIKit

final class ProductCard: UIView {

    // MARK: - Hoisted Immutable State & Callbacks

    struct State: Equatable {
        let id: String
        let title: String
        let subtitle: String?
        let badgeText: String?
        let priceText: String?
        let leadingSymbolName: String?
        let isSelected: Bool
        let isEnabled: Bool
        let showsSelectionIndicator: Bool
        let primaryActionTitle: String?
        let secondaryActionTitle: String?
        let accentColor: UIColor
        let selectedBackgroundColor: UIColor
        let selectedBorderColor: UIColor
        let metrics: ResponsiveMetrics

        init(
            id: String,
            title: String,
            subtitle: String? = nil,
            badgeText: String? = nil,
            priceText: String? = nil,
            leadingSymbolName: String? = nil,
            isSelected: Bool = false,
            isEnabled: Bool = true,
            showsSelectionIndicator: Bool = true,
            primaryActionTitle: String? = nil,
            secondaryActionTitle: String? = nil,
            accentColor: UIColor = UIColor(red: 22/255.0, green: 65/255.0, blue: 148/255.0, alpha: 1.0),
            selectedBackgroundColor: UIColor = UIColor(red: 230/255.0, green: 240/255.0, blue: 254/255.0, alpha: 1.0), // Android bg_service_item #E6F0FE
            selectedBorderColor: UIColor = UIColor(red: 63/255.0, green: 156/255.0, blue: 255/255.0, alpha: 1.0),    // Android @color/main #3F9CFF
            metrics: ResponsiveMetrics = .forView(nil)
        ) {
            self.id = id
            self.title = title
            self.subtitle = subtitle
            self.badgeText = badgeText
            self.priceText = priceText
            self.leadingSymbolName = leadingSymbolName
            self.isSelected = isSelected
            self.isEnabled = isEnabled
            self.showsSelectionIndicator = showsSelectionIndicator
            self.primaryActionTitle = primaryActionTitle
            self.secondaryActionTitle = secondaryActionTitle
            self.accentColor = accentColor
            self.selectedBackgroundColor = selectedBackgroundColor
            self.selectedBorderColor = selectedBorderColor
            self.metrics = metrics
        }
    }

    struct Actions {
        var onSelect: (() -> Void)?
        var onPrimaryAction: (() -> Void)?
        var onSecondaryAction: (() -> Void)?

        init(
            onSelect: (() -> Void)? = nil,
            onPrimaryAction: (() -> Void)? = nil,
            onSecondaryAction: (() -> Void)? = nil
        ) {
            self.onSelect = onSelect
            self.onPrimaryAction = onPrimaryAction
            self.onSecondaryAction = onSecondaryAction
        }
    }

    // MARK: - Hoisted Callbacks (no internal mutable domain state)

    var actions: Actions

    // MARK: - Subviews

    private let outerStack = UIStackView()
    private let mainRow = UIStackView()
    private let leadingBadge = UIView()
    private let leadingIcon = UIImageView()
    private let textStack = UIStackView()
    private let badgeLabel = UILabel()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let trailingStack = UIStackView()
    private let priceLabel = UILabel()
    private let selectionIndicator = UIImageView()
    private let actionsRow = UIStackView()
    private let secondaryButton = UIButton(type: .system)
    private let primaryButton = UIButton(type: .system)

    // Responsive constraints
    private var topPaddingConstraint: NSLayoutConstraint!
    private var bottomPaddingConstraint: NSLayoutConstraint!
    private var leadingPaddingConstraint: NSLayoutConstraint!
    private var trailingPaddingConstraint: NSLayoutConstraint!
    private var minHeightConstraint: NSLayoutConstraint!
    private var leadingBadgeSizeConstraint: (NSLayoutConstraint, NSLayoutConstraint)!
    private var primaryHeightConstraint: NSLayoutConstraint!
    private var secondaryHeightConstraint: NSLayoutConstraint!

    private let defaultSurface = UIColor(red: 248/255.0, green: 250/255.0, blue: 252/255.0, alpha: 1.0)
    private let selectedTintBg = UIColor(red: 239/255.0, green: 246/255.0, blue: 255/255.0, alpha: 1.0)
    private let neutralBorder = UIColor(red: 226/255.0, green: 232/255.0, blue: 240/255.0, alpha: 1.0)
    private let darkText = UIColor(red: 15/255.0, green: 23/255.0, blue: 42/255.0, alpha: 1.0)
    private let subText = UIColor(red: 100/255.0, green: 116/255.0, blue: 139/255.0, alpha: 1.0)

    // MARK: - Init

    init(state: State, actions: Actions = Actions()) {
        self.actions = actions
        super.init(frame: .zero)
        setupHierarchy()
        render(state: state)
    }

    required init?(coder: NSCoder) {
        self.actions = Actions()
        super.init(coder: coder)
        setupHierarchy()
    }

    // MARK: - Layout

    private func setupHierarchy() {
        translatesAutoresizingMaskIntoConstraints = false
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.04
        layer.shadowRadius = 6
        layer.shadowOffset = CGSize(width: 0, height: 2)

        let tap = UITapGestureRecognizer(target: self, action: #selector(handleCardTapped))
        tap.cancelsTouchesInView = false
        addGestureRecognizer(tap)

        outerStack.axis = .vertical
        outerStack.alignment = .fill
        outerStack.spacing = 10
        outerStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(outerStack)

        mainRow.axis = .horizontal
        mainRow.alignment = .center
        mainRow.spacing = 12
        outerStack.addArrangedSubview(mainRow)

        leadingBadge.layer.cornerRadius = 10
        leadingBadge.translatesAutoresizingMaskIntoConstraints = false
        let bw = leadingBadge.widthAnchor.constraint(equalToConstant: 36)
        let bh = leadingBadge.heightAnchor.constraint(equalToConstant: 36)
        leadingBadgeSizeConstraint = (bw, bh)
        NSLayoutConstraint.activate([bw, bh])

        leadingIcon.contentMode = .scaleAspectFit
        leadingIcon.translatesAutoresizingMaskIntoConstraints = false
        leadingBadge.addSubview(leadingIcon)
        NSLayoutConstraint.activate([
            leadingIcon.centerXAnchor.constraint(equalTo: leadingBadge.centerXAnchor),
            leadingIcon.centerYAnchor.constraint(equalTo: leadingBadge.centerYAnchor),
            leadingIcon.widthAnchor.constraint(equalTo: leadingBadge.widthAnchor, multiplier: 0.55),
            leadingIcon.heightAnchor.constraint(equalTo: leadingBadge.heightAnchor, multiplier: 0.55)
        ])
        mainRow.addArrangedSubview(leadingBadge)

        textStack.axis = .vertical
        textStack.alignment = .leading
        textStack.spacing = 3

        badgeLabel.layer.cornerRadius = 8
        badgeLabel.clipsToBounds = true

        titleLabel.numberOfLines = 2
        subtitleLabel.numberOfLines = 2

        textStack.addArrangedSubview(badgeLabel)
        textStack.addArrangedSubview(titleLabel)
        textStack.addArrangedSubview(subtitleLabel)
        mainRow.addArrangedSubview(textStack)

        trailingStack.axis = .horizontal
        trailingStack.alignment = .center
        trailingStack.spacing = 8
        trailingStack.setContentCompressionResistancePriority(.required, for: .horizontal)

        priceLabel.textAlignment = .right
        priceLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        trailingStack.addArrangedSubview(priceLabel)

        selectionIndicator.contentMode = .scaleAspectFit
        selectionIndicator.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            selectionIndicator.widthAnchor.constraint(equalToConstant: 22),
            selectionIndicator.heightAnchor.constraint(equalToConstant: 22)
        ])
        trailingStack.addArrangedSubview(selectionIndicator)
        mainRow.addArrangedSubview(trailingStack)

        // Optional action buttons row
        actionsRow.axis = .horizontal
        actionsRow.distribution = .fillEqually
        actionsRow.spacing = 10

        secondaryButton.addTarget(self, action: #selector(handleSecondaryTapped), for: .touchUpInside)
        secondaryButton.translatesAutoresizingMaskIntoConstraints = false
        secondaryHeightConstraint = secondaryButton.heightAnchor.constraint(equalToConstant: 42)
        secondaryHeightConstraint.isActive = true

        primaryButton.addTarget(self, action: #selector(handlePrimaryTapped), for: .touchUpInside)
        primaryButton.translatesAutoresizingMaskIntoConstraints = false
        primaryHeightConstraint = primaryButton.heightAnchor.constraint(equalToConstant: 42)
        primaryHeightConstraint.isActive = true

        actionsRow.addArrangedSubview(secondaryButton)
        actionsRow.addArrangedSubview(primaryButton)
        outerStack.addArrangedSubview(actionsRow)

        topPaddingConstraint = outerStack.topAnchor.constraint(equalTo: topAnchor, constant: 13)
        bottomPaddingConstraint = outerStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -13)
        leadingPaddingConstraint = outerStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 15)
        trailingPaddingConstraint = outerStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -15)
        minHeightConstraint = heightAnchor.constraint(greaterThanOrEqualToConstant: 54)

        NSLayoutConstraint.activate([
            topPaddingConstraint,
            bottomPaddingConstraint,
            leadingPaddingConstraint,
            trailingPaddingConstraint,
            minHeightConstraint
        ])
    }

    // MARK: - Pure Render from Hoisted State

    func render(state: State) {
        let m = state.metrics

        accessibilityIdentifier = "product_card_\(state.id)"
        isUserInteractionEnabled = state.isEnabled
        alpha = state.isEnabled ? 1.0 : 0.55

        backgroundColor = state.isSelected ? state.selectedBackgroundColor : defaultSurface
        layer.cornerRadius = min(max((12.0 * m.widthScale).rounded(), 10), 16)
        layer.borderWidth = state.isSelected ? 1.5 : 1.0
        layer.borderColor = (state.isSelected ? state.selectedBorderColor : neutralBorder).cgColor

        let vPad = (12.0 * m.heightScale).rounded()
        let hPad = (14.0 * m.widthScale).rounded()
        topPaddingConstraint.constant = vPad
        bottomPaddingConstraint.constant = -vPad
        leadingPaddingConstraint.constant = hPad
        trailingPaddingConstraint.constant = -hPad
        minHeightConstraint.constant = m.inputHeight

        if let sym = state.leadingSymbolName, !sym.isEmpty {
            let badgeDim = min(max((36.0 * m.widthScale).rounded(), 32), 42)
            leadingBadgeSizeConstraint.0.constant = badgeDim
            leadingBadgeSizeConstraint.1.constant = badgeDim
            leadingBadge.layer.cornerRadius = (10.0 * m.widthScale).rounded()
            leadingBadge.backgroundColor = state.isSelected ? state.accentColor.withAlphaComponent(0.14) : UIColor.white
            leadingIcon.image = UIImage(systemName: sym)
            leadingIcon.tintColor = state.accentColor
            leadingBadge.isHidden = false
        } else {
            leadingBadge.isHidden = true
        }

        if let badge = state.badgeText, !badge.isEmpty {
            badgeLabel.text = "  \(badge)  "
            badgeLabel.font = ServiceTheme.boldFont(m.fontSize(10))
            badgeLabel.textColor = state.accentColor
            badgeLabel.backgroundColor = state.accentColor.withAlphaComponent(0.12)
            badgeLabel.isHidden = false
        } else {
            badgeLabel.isHidden = true
        }

        titleLabel.text = state.title
        titleLabel.font = state.isSelected
            ? ServiceTheme.boldFont(m.fontSize(15))
            : ServiceTheme.mediumFont(m.fontSize(15))
        titleLabel.textColor = state.isSelected ? state.accentColor : darkText

        if let sub = state.subtitle, !sub.isEmpty {
            subtitleLabel.text = sub
            subtitleLabel.font = ServiceTheme.regularFont(m.fontSize(12))
            subtitleLabel.textColor = subText
            subtitleLabel.isHidden = false
        } else {
            subtitleLabel.isHidden = true
        }

        if let price = state.priceText, !price.isEmpty {
            priceLabel.text = price
            priceLabel.font = ServiceTheme.boldFont(m.fontSize(15))
            priceLabel.textColor = state.accentColor
            priceLabel.isHidden = false
        } else {
            priceLabel.isHidden = true
        }

        if state.showsSelectionIndicator {
            let iconName = state.isSelected ? "checkmark.circle.fill" : "circle"
            selectionIndicator.image = UIImage(systemName: iconName)
            selectionIndicator.tintColor = state.isSelected ? state.accentColor : neutralBorder
            selectionIndicator.isHidden = false
        } else {
            selectionIndicator.isHidden = true
        }

        let hasPrimary = !(state.primaryActionTitle ?? "").isEmpty
        let hasSecondary = !(state.secondaryActionTitle ?? "").isEmpty
        actionsRow.isHidden = !(hasPrimary || hasSecondary)

        primaryHeightConstraint.constant = m.compactButtonHeight
        secondaryHeightConstraint.constant = m.compactButtonHeight

        if hasPrimary {
            primaryButton.isHidden = false
            primaryButton.setTitle(state.primaryActionTitle, for: .normal)
            primaryButton.setTitleColor(.white, for: .normal)
            primaryButton.titleLabel?.font = ServiceTheme.boldFont(m.fontSize(13))
            primaryButton.backgroundColor = state.accentColor
            primaryButton.layer.cornerRadius = m.buttonCornerRadius
        } else {
            primaryButton.isHidden = true
        }

        if hasSecondary {
            secondaryButton.isHidden = false
            secondaryButton.setTitle(state.secondaryActionTitle, for: .normal)
            secondaryButton.setTitleColor(state.accentColor, for: .normal)
            secondaryButton.titleLabel?.font = ServiceTheme.semiBoldFont(m.fontSize(13))
            secondaryButton.backgroundColor = .white
            secondaryButton.layer.cornerRadius = m.buttonCornerRadius
            secondaryButton.layer.borderWidth = 1.2
            secondaryButton.layer.borderColor = state.accentColor.cgColor
        } else {
            secondaryButton.isHidden = true
        }
    }

    // MARK: - Event Forwarding

    @objc private func handleCardTapped() {
        actions.onSelect?()
    }

    @objc private func handlePrimaryTapped() {
        actions.onPrimaryAction?()
    }

    @objc private func handleSecondaryTapped() {
        actions.onSecondaryAction?()
    }
}
