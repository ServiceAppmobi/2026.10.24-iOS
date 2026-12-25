//
//  DesignKit.swift
//  ServiceApp — building blocks shared by the redesigned module screens.
//
//  Self-contained on purpose: depends on UIKit only, so a module screen can be
//  type-checked together with this file alone.
//

import UIKit

enum DK {

    // MARK: Palette (tokens of the redesign)

    static func rgb(_ hex: UInt32, alpha: CGFloat = 1) -> UIColor {
        UIColor(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }

    static let blue = rgb(0x2F80FF)
    static let cyan = rgb(0x00C6FF)
    static let ink = rgb(0x0F172A)
    static let text = rgb(0x334155)
    static let muted = rgb(0x64748B)
    static let faint = rgb(0x94A3B8)
    static let chevron = rgb(0xCBD5E1)
    static let line = rgb(0xE2E8F0)
    static let tile = rgb(0xF1F5F9)
    static let soft = rgb(0xF8FAFC)
    static let surface = rgb(0xF7F8FA)
    static let blueSoft = rgb(0xEFF6FF)
    static let blueGlow = rgb(0xBFDBFE)
    static let green = rgb(0x059669)
    static let greenSoft = rgb(0xECFDF5)
    static let amber = rgb(0xB45309)
    static let amberSoft = rgb(0xFFFBEB)
    static let red = rgb(0xE11D48)
    static let redSoft = rgb(0xFFF1F2)
    static let violet = rgb(0x7C3AED)
    static let violetSoft = rgb(0xF5F3FF)

    // MARK: Typography

    enum Weight {
        case regular, medium, semibold, bold
    }

    static func font(_ size: CGFloat, _ weight: Weight = .regular) -> UIFont {
        switch weight {
        case .regular: return UIFont(name: "Poppins-Regular", size: size) ?? .systemFont(ofSize: size, weight: .regular)
        case .medium: return UIFont(name: "Poppins-Medium", size: size) ?? .systemFont(ofSize: size, weight: .medium)
        case .semibold: return UIFont(name: "Poppins-SemiBold", size: size) ?? .systemFont(ofSize: size, weight: .semibold)
        case .bold: return UIFont(name: "Poppins-Bold", size: size) ?? .systemFont(ofSize: size, weight: .bold)
        }
    }

    // MARK: Text (Polish removed from app; resolves dynamically against active ServiceAppI18n language)

    static var isPolish: Bool { ServiceAppI18n.currentLanguageCode == "pl" }
    static var isEnglish: Bool { ServiceAppI18n.currentLanguageCode == "en" }

    /// Resolves against the active app/notification language (`ServiceAppI18n.currentLanguageCode`),
    /// looking up `key` in the matching `.lproj` bundle and falling back to English `en`.
    static func tr(_ key: String, _ en: String) -> String {
        let code = ServiceAppI18n.currentLanguageCode
        if code == "en" { return en }
        // Polish is the source language for DK.tr keys; return it directly so
        // missing pl.lproj entries never fall back to English.
        if code == "pl" { return key }
        return ServiceAppI18n.localizedBundleString(forKey: key, fallback: en)
    }

    /// `tr` for texts with inserted values: write `%1$@`, `%2$@`… where the values go.
    static func trf(_ pl: String, _ en: String, _ values: String...) -> String {
        String(format: tr(pl, en), arguments: values)
    }

    static func initials(_ name: String) -> String {
        let letters = name.split(separator: " ").prefix(2).compactMap { $0.first }.map { String($0).uppercased() }.joined()
        return letters.isEmpty ? "•" : letters
    }

    // MARK: Small factories

    /// 135° #2F80FF → #00C6FF brand gradient
    static func gradientLayer() -> CAGradientLayer {
        let layer = CAGradientLayer()
        layer.colors = [blue.cgColor, cyan.cgColor]
        layer.startPoint = CGPoint(x: 0, y: 0)
        layer.endPoint = CGPoint(x: 1, y: 1)
        return layer
    }

    static func symbol(_ name: String, size: CGFloat = 17, weight: UIImage.SymbolWeight = .medium) -> UIImage? {
        UIImage(systemName: name, withConfiguration: UIImage.SymbolConfiguration(pointSize: size, weight: weight))
    }

    static func label(_ text: String, size: CGFloat = 14, weight: Weight = .regular, color: UIColor = DK.ink,
                      lines: Int = 0, alignment: NSTextAlignment = .natural) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = font(size, weight)
        label.textColor = color
        label.numberOfLines = lines
        label.textAlignment = alignment
        return label
    }

    static func icon(_ symbolName: String, size: CGFloat = 17, color: UIColor = DK.muted, weight: UIImage.SymbolWeight = .medium) -> UIImageView {
        let view = UIImageView(image: symbol(symbolName, size: size, weight: weight))
        view.tintColor = color
        view.contentMode = .center
        view.setContentHuggingPriority(.required, for: .horizontal)
        view.setContentCompressionResistancePriority(.required, for: .horizontal)
        return view
    }

    static func hstack(_ views: [UIView], spacing: CGFloat = 8, alignment: UIStackView.Alignment = .center,
                       distribution: UIStackView.Distribution = .fill) -> UIStackView {
        let stack = UIStackView(arrangedSubviews: views)
        stack.axis = .horizontal
        stack.spacing = spacing
        stack.alignment = alignment
        stack.distribution = distribution
        return stack
    }

    static func vstack(_ views: [UIView], spacing: CGFloat = 8, alignment: UIStackView.Alignment = .fill) -> UIStackView {
        let stack = UIStackView(arrangedSubviews: views)
        stack.axis = .vertical
        stack.spacing = spacing
        stack.alignment = alignment
        return stack
    }

    /// Flexible filler for stacks; pass a height (or width) for a fixed gap.
    static func spacer(height: CGFloat? = nil, width: CGFloat? = nil) -> UIView {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        if let height = height { view.heightAnchor.constraint(equalToConstant: height).isActive = true }
        if let width = width { view.widthAnchor.constraint(equalToConstant: width).isActive = true }
        if height == nil && width == nil {
            view.setContentHuggingPriority(.defaultLow - 1, for: .horizontal)
            view.setContentHuggingPriority(.defaultLow - 1, for: .vertical)
        }
        return view
    }

    static func separator() -> UIView {
        let line = UIView()
        line.backgroundColor = tile
        line.translatesAutoresizingMaskIntoConstraints = false
        line.heightAnchor.constraint(equalToConstant: 1).isActive = true
        return line
    }

    /// Screen heading: 20pt bold title with an optional 12pt muted subtitle.
    static func sectionTitle(_ title: String, subtitle: String? = nil) -> UIView {
        var views: [UIView] = [label(title, size: 20, weight: .bold)]
        if let subtitle = subtitle, !subtitle.isEmpty {
            views.append(label(subtitle, size: 12, color: muted))
        }
        return vstack(views, spacing: 2)
    }

    /// Small uppercase caption used above groups ("MENU", "HISTORIA"...).
    static func caption(_ text: String) -> UILabel {
        let label = UILabel()
        label.attributedText = NSAttributedString(
            string: text.uppercased(),
            attributes: [.kern: 1.2, .font: font(10, .bold), .foregroundColor: faint]
        )
        return label
    }

    /// "Label   value" line: fixed-width muted key on the left, semibold value on the right.
    static func keyValue(_ key: String, _ value: String, keyWidth: CGFloat = 96) -> UIView {
        let keyLabel = label(key, size: 12, weight: .bold, color: faint)
        keyLabel.translatesAutoresizingMaskIntoConstraints = false
        keyLabel.widthAnchor.constraint(equalToConstant: keyWidth).isActive = true
        let valueLabel = label(value.isEmpty ? "—" : value, size: 13, weight: .semibold)
        return hstack([keyLabel, valueLabel], spacing: 12, alignment: .firstBaseline)
    }

    /// Wraps a view with insets (handy for padding inside stacks).
    static func padded(_ view: UIView, _ insets: UIEdgeInsets) -> UIView {
        let wrap = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        wrap.addSubview(view)
        NSLayoutConstraint.activate([
            view.topAnchor.constraint(equalTo: wrap.topAnchor, constant: insets.top),
            view.leadingAnchor.constraint(equalTo: wrap.leadingAnchor, constant: insets.left),
            view.trailingAnchor.constraint(equalTo: wrap.trailingAnchor, constant: -insets.right),
            view.bottomAnchor.constraint(equalTo: wrap.bottomAnchor, constant: -insets.bottom)
        ])
        return wrap
    }

    // MARK: Host hook

    /// Installed by the app: applies the navigation bar style and adds the ☰ drawer button on root screens.
    /// Called from `viewDidLoad` and every `viewWillAppear`, so it must be idempotent.
    static var configureScreen: ((UIViewController) -> Void)?
}

// MARK: - Gradient surface

/// View filled with the brand gradient (hero cards, avatars, active chips).
final class DKGradientView: UIView {

    override class var layerClass: AnyClass { CAGradientLayer.self }

    init(cornerRadius: CGFloat = 0, colors: [UIColor] = [DK.blue, DK.cyan]) {
        super.init(frame: .zero)
        guard let gradient = layer as? CAGradientLayer else { return }
        gradient.colors = colors.map { $0.cgColor }
        gradient.startPoint = CGPoint(x: 0, y: 0)
        gradient.endPoint = CGPoint(x: 1, y: 1)
        gradient.cornerRadius = cornerRadius
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

// MARK: - Card

/// White rounded card with a soft shadow; add content to `stack`.
final class DKCard: UIView {

    let stack = UIStackView()

    init(padding: CGFloat = 16, spacing: CGFloat = 10, cornerRadius: CGFloat = 22, background: UIColor = .white) {
        super.init(frame: .zero)
        backgroundColor = background
        layer.cornerRadius = cornerRadius
        layer.borderWidth = 1
        layer.borderColor = DK.tile.cgColor
        layer.shadowColor = DK.rgb(0x101828).cgColor
        layer.shadowOpacity = 0.06
        layer.shadowRadius = 10
        layer.shadowOffset = CGSize(width: 0, height: 6)

        stack.axis = .vertical
        stack.spacing = spacing
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: padding),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: padding),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -padding),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -padding)
        ])
    }

    convenience init(_ views: [UIView], padding: CGFloat = 16, spacing: CGFloat = 10, cornerRadius: CGFloat = 22) {
        self.init(padding: padding, spacing: spacing, cornerRadius: cornerRadius)
        views.forEach { stack.addArrangedSubview($0) }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func add(_ views: UIView...) {
        views.forEach { stack.addArrangedSubview($0) }
    }
}

// MARK: - Pill tabs

/// Segmented switch of the redesign: grey pill track, white sliding thumb, blue active title.
final class DKPillTabs: UIControl {

    var onChange: ((Int) -> Void)?

    private(set) var selectedIndex = 0
    private let thumb = UIView()
    private let thumbGradient = DK.gradientLayer()
    private let stack = UIStackView()
    private var buttons: [UIButton] = []

    init(titles: [String], selectedIndex: Int = 0) {
        super.init(frame: .zero)
        self.selectedIndex = selectedIndex
        backgroundColor = DK.tile
        clipsToBounds = false
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: 46).isActive = true

        thumb.backgroundColor = .clear
        thumb.layer.insertSublayer(thumbGradient, at: 0)
        thumb.layer.shadowColor = DK.blueGlow.cgColor
        thumb.layer.shadowOpacity = 1.0
        thumb.layer.shadowRadius = 6
        thumb.layer.shadowOffset = CGSize(width: 0, height: 4)
        thumb.isUserInteractionEnabled = false
        addSubview(thumb)

        stack.axis = .horizontal
        stack.distribution = .fillEqually
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 4),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -4),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 4),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -4)
        ])
        setTitles(titles)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setTitles(_ titles: [String]) {
        buttons.forEach { $0.removeFromSuperview() }
        buttons = titles.enumerated().map { index, title in
            let button = UIButton(type: .custom)
            button.setTitle(title.uppercased(), for: .normal)
            button.titleLabel?.font = DK.font(11, .bold)
            button.titleLabel?.adjustsFontSizeToFitWidth = true
            button.titleLabel?.minimumScaleFactor = 0.75
            button.tag = index
            button.addTarget(self, action: #selector(tapped(_:)), for: .touchUpInside)
            stack.addArrangedSubview(button)
            return button
        }
        selectedIndex = min(selectedIndex, max(titles.count - 1, 0))
        applySelection()
        setNeedsLayout()
    }

    /// Programmatic selection; does not call `onChange`.
    func select(_ index: Int, animated: Bool = true) {
        guard index != selectedIndex, buttons.indices.contains(index) else { return }
        selectedIndex = index
        applySelection()
        if animated {
            UIView.animate(withDuration: 0.25) { self.layoutThumb() }
        } else {
            layoutThumb()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = 16
        layoutThumb()
    }

    private func layoutThumb() {
        guard !buttons.isEmpty else { return }
        let width = (bounds.width - 8) / CGFloat(buttons.count)
        thumb.frame = CGRect(x: 4 + CGFloat(selectedIndex) * width, y: 4, width: width, height: bounds.height - 8)
        let r: CGFloat = min(14, thumb.bounds.height / 2)
        thumb.layer.cornerRadius = r
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        thumbGradient.frame = thumb.bounds
        thumbGradient.cornerRadius = r
        thumb.layer.shadowPath = UIBezierPath(roundedRect: thumb.bounds, cornerRadius: r).cgPath
        CATransaction.commit()
    }

    private func applySelection() {
        for (index, button) in buttons.enumerated() {
            button.setTitleColor(index == selectedIndex ? .white : DK.muted, for: .normal)
            button.accessibilityTraits = index == selectedIndex ? [.button, .selected] : .button
        }
    }

    @objc private func tapped(_ sender: UIButton) {
        guard sender.tag != selectedIndex else { return }
        select(sender.tag)
        sendActions(for: .valueChanged)
        onChange?(sender.tag)
    }
}

// MARK: - Filter chips

/// Horizontally scrolling filter chips; the active chip is filled with the brand gradient.
final class DKChipBar: UIView {

    var onChange: ((Int) -> Void)?

    private(set) var selectedIndex = 0
    private let scroll = UIScrollView()
    private let stack = UIStackView()
    private var chips: [Chip] = []

    init(titles: [String], selectedIndex: Int = 0) {
        super.init(frame: .zero)
        self.selectedIndex = selectedIndex
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: 36).isActive = true

        scroll.showsHorizontalScrollIndicator = false
        scroll.clipsToBounds = false
        scroll.translatesAutoresizingMaskIntoConstraints = false
        addSubview(scroll)

        stack.axis = .horizontal
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(stack)

        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: topAnchor),
            scroll.bottomAnchor.constraint(equalTo: bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo: leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            stack.heightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor)
        ])
        setTitles(titles)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setTitles(_ titles: [String]) {
        chips.forEach { $0.removeFromSuperview() }
        chips = titles.enumerated().map { index, title in
            let chip = Chip(title: title)
            chip.tag = index
            chip.addTarget(self, action: #selector(tapped(_:)), for: .touchUpInside)
            stack.addArrangedSubview(chip)
            return chip
        }
        selectedIndex = min(selectedIndex, max(titles.count - 1, 0))
        applySelection()
    }

    /// Programmatic selection; does not call `onChange`.
    func select(_ index: Int) {
        guard chips.indices.contains(index) else { return }
        selectedIndex = index
        applySelection()
    }

    private func applySelection() {
        for (index, chip) in chips.enumerated() {
            chip.isSelected = (index == selectedIndex)
        }
    }

    @objc private func tapped(_ sender: UIControl) {
        guard sender.tag != selectedIndex else { return }
        select(sender.tag)
        onChange?(sender.tag)
    }

    private final class Chip: UIControl {

        private let gradient = DK.gradientLayer()
        private let titleLabel = UILabel()

        init(title: String) {
            super.init(frame: .zero)
            layer.insertSublayer(gradient, at: 0)
            layer.borderWidth = 1
            titleLabel.text = title
            titleLabel.font = DK.font(12, .bold)
            titleLabel.translatesAutoresizingMaskIntoConstraints = false
            addSubview(titleLabel)
            NSLayoutConstraint.activate([
                titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
                titleLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
                titleLabel.centerYAnchor.constraint(equalTo: centerYAnchor)
            ])
            isAccessibilityElement = true
            accessibilityLabel = title
            applySelection()
        }

        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            layer.cornerRadius = bounds.height / 2
            gradient.frame = bounds
            gradient.cornerRadius = bounds.height / 2
        }

        override var isSelected: Bool {
            didSet { applySelection() }
        }

        private func applySelection() {
            gradient.isHidden = !isSelected
            backgroundColor = isSelected ? .clear : .white
            layer.borderColor = (isSelected ? UIColor.clear : DK.line).cgColor
            titleLabel.textColor = isSelected ? .white : DK.text
            accessibilityTraits = isSelected ? [.button, .selected] : .button
        }
    }
}

// MARK: - Button

/// Rounded action button. `.primary` is the gradient call-to-action of the redesign.
final class DKButton: UIControl {

    enum Style {
        case primary
        case soft(tint: UIColor, background: UIColor)
        case outline
        case danger
    }

    var onTap: (() -> Void)?

    private let gradient = DK.gradientLayer()
    private let iconView = UIImageView()
    private let titleLabel = UILabel()
    private let content = UIStackView()
    private var style: Style

    init(title: String, symbol: String? = nil, style: Style = .primary, height: CGFloat = 50, fontSize: CGFloat = 14) {
        self.style = style
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: height).isActive = true
        layer.cornerRadius = min(16, height / 2)
        gradient.cornerRadius = layer.cornerRadius
        layer.insertSublayer(gradient, at: 0)

        titleLabel.font = DK.font(fontSize, .bold)
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.75
        iconView.contentMode = .center
        iconView.setContentHuggingPriority(.required, for: .horizontal)

        content.addArrangedSubview(iconView)
        content.addArrangedSubview(titleLabel)
        content.axis = .horizontal
        content.spacing = 6
        content.alignment = .center
        content.isUserInteractionEnabled = false
        content.translatesAutoresizingMaskIntoConstraints = false
        addSubview(content)
        NSLayoutConstraint.activate([
            content.centerXAnchor.constraint(equalTo: centerXAnchor),
            content.centerYAnchor.constraint(equalTo: centerYAnchor),
            content.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 10),
            content.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -10)
        ])

        isAccessibilityElement = true
        accessibilityTraits = .button
        addTarget(self, action: #selector(tapped), for: .touchUpInside)
        set(title: title, symbol: symbol)
        applyStyle()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func set(title: String, symbol: String? = nil) {
        titleLabel.text = title
        titleLabel.isHidden = title.isEmpty
        accessibilityLabel = title
        iconView.image = symbol.flatMap { DK.symbol($0, size: 14, weight: .semibold) }
        iconView.isHidden = (symbol == nil)
        invalidateIntrinsicContentSize()
    }

    /// Lets the button hug its title in horizontal stacks; it still stretches where the layout asks it to.
    override var intrinsicContentSize: CGSize {
        let fitting = content.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
        return CGSize(width: fitting.width + 28, height: UIView.noIntrinsicMetric)
    }

    func setStyle(_ style: Style) {
        self.style = style
        applyStyle()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let r = min(16, bounds.height / 2)
        layer.cornerRadius = r
        gradient.cornerRadius = r
        gradient.frame = bounds
        if bounds.width > 0 && bounds.height > 0 {
            layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: r).cgPath
        }
    }

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.78 : (isEnabled ? 1 : 0.5) }
    }

    override var isEnabled: Bool {
        didSet { alpha = isEnabled ? 1 : 0.5 }
    }

    private func applyStyle() {
        clipsToBounds = false
        layer.borderWidth = 0
        gradient.isHidden = true
        layer.shadowOffset = CGSize(width: 0, height: 4)
        layer.shadowRadius = 6
        let tint: UIColor
        switch style {
        case .primary:
            gradient.isHidden = false
            backgroundColor = .clear
            tint = .white
            layer.shadowColor = DK.blue.withAlphaComponent(0.32).cgColor
            layer.shadowOpacity = 1.0
        case .soft(let softTint, let background):
            backgroundColor = background
            tint = softTint
            layer.shadowColor = DK.blue.withAlphaComponent(0.20).cgColor
            layer.shadowOpacity = 1.0
        case .outline:
            backgroundColor = .white
            layer.borderWidth = 1
            layer.borderColor = DK.line.cgColor
            tint = DK.ink
            layer.shadowColor = DK.rgb(0x0F172A, alpha: 0.10).cgColor
            layer.shadowOpacity = 1.0
        case .danger:
            backgroundColor = DK.redSoft
            tint = DK.red
            layer.shadowColor = DK.red.withAlphaComponent(0.24).cgColor
            layer.shadowOpacity = 1.0
        }
        titleLabel.textColor = tint
        iconView.tintColor = tint
    }

    @objc private func tapped() {
        onTap?()
    }
}

// MARK: - Badge

/// Small rounded status pill ("Paid", "Otwarte", "3 nowe").
final class DKBadge: UIView {

    private let label = UILabel()

    init(_ text: String, color: UIColor = DK.blue, background: UIColor = DK.blueSoft) {
        super.init(frame: .zero)
        label.font = DK.font(11, .bold)
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: topAnchor, constant: 4),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -4),
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10)
        ])
        // The pill has no intrinsic size of its own, so the label carries the "never squeeze me" priorities.
        label.setContentHuggingPriority(.required, for: .horizontal)
        label.setContentCompressionResistancePriority(.required, for: .horizontal)
        set(text, color: color, background: background)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func set(_ text: String, color: UIColor, background: UIColor) {
        label.text = text
        label.textColor = color
        backgroundColor = background
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
    }
}

// MARK: - Icon tile / avatar

/// Square rounded tile with an SF Symbol, or a round gradient avatar with initials.
final class DKIconTile: UIView {

    init(symbol: String, tint: UIColor = DK.blue, background: UIColor = DK.tile, size: CGFloat = 40, gradient: Bool = false) {
        super.init(frame: .zero)
        setUp(size: size, cornerRadius: size * 0.35, gradient: gradient, background: background)
        let icon = DK.icon(symbol, size: size * 0.42, color: gradient ? .white : tint)
        embed(icon)
    }

    /// Round gradient avatar with initials.
    init(initials: String, size: CGFloat = 44) {
        super.init(frame: .zero)
        setUp(size: size, cornerRadius: size / 2, gradient: true, background: .clear)
        embed(DK.label(initials, size: size * 0.32, weight: .bold, color: .white, lines: 1, alignment: .center))
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setUp(size: CGFloat, cornerRadius: CGFloat, gradient: Bool, background: UIColor) {
        translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: size),
            heightAnchor.constraint(equalToConstant: size)
        ])
        setContentHuggingPriority(.required, for: .horizontal)
        setContentCompressionResistancePriority(.required, for: .horizontal)
        layer.cornerRadius = cornerRadius
        clipsToBounds = true
        backgroundColor = background
        if gradient {
            let fill = DKGradientView()
            fill.frame = CGRect(x: 0, y: 0, width: size, height: size)
            addSubview(fill)
        }
    }

    private func embed(_ view: UIView) {
        view.translatesAutoresizingMaskIntoConstraints = false
        addSubview(view)
        NSLayoutConstraint.activate([
            view.centerXAnchor.constraint(equalTo: centerXAnchor),
            view.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }
}

// MARK: - List row

/// List row: leading tile or avatar, title, subtitle, and a trailing text / custom view / chevron.
/// Set `onTap` to make the whole row tappable.
final class DKRow: UIControl {

    var onTap: (() -> Void)?

    let titleLabel = UILabel()
    let subtitleLabel = UILabel()
    let trailingLabel = UILabel()
    private let content = UIStackView()

    init(leading: UIView? = nil, title: String, subtitle: String? = nil, trailing: String? = nil,
         trailingView: UIView? = nil, showsChevron: Bool = false, minHeight: CGFloat = 56) {
        super.init(frame: .zero)
        layer.cornerRadius = 16

        titleLabel.text = title
        titleLabel.font = DK.font(14, .bold)
        titleLabel.textColor = DK.ink
        titleLabel.numberOfLines = 2
        subtitleLabel.text = subtitle
        subtitleLabel.font = DK.font(12)
        subtitleLabel.textColor = DK.muted
        subtitleLabel.numberOfLines = 2
        subtitleLabel.isHidden = (subtitle ?? "").isEmpty
        let labels = DK.vstack([titleLabel, subtitleLabel], spacing: 1)

        trailingLabel.text = trailing
        trailingLabel.font = DK.font(13, .bold)
        trailingLabel.textColor = DK.ink
        trailingLabel.textAlignment = .right
        trailingLabel.isHidden = (trailing ?? "").isEmpty
        trailingLabel.setContentHuggingPriority(.required, for: .horizontal)
        trailingLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        var views: [UIView] = []
        if let leading = leading { views.append(leading) }
        views.append(labels)
        views.append(trailingLabel)
        if let trailingView = trailingView { views.append(trailingView) }
        if showsChevron { views.append(DK.icon("chevron.right", size: 12, color: DK.chevron, weight: .semibold)) }

        content.axis = .horizontal
        content.spacing = 12
        content.alignment = .center
        views.forEach { content.addArrangedSubview($0) }
        content.translatesAutoresizingMaskIntoConstraints = false
        addSubview(content)
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            content.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),
            content.leadingAnchor.constraint(equalTo: leadingAnchor),
            content.trailingAnchor.constraint(equalTo: trailingAnchor),
            heightAnchor.constraint(greaterThanOrEqualToConstant: minHeight)
        ])
        isAccessibilityElement = true
        accessibilityLabel = [title, subtitle ?? "", trailing ?? ""].filter { !$0.isEmpty }.joined(separator: ", ")
        addTarget(self, action: #selector(tapped), for: .touchUpInside)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// With a tap handler the row behaves as one button, while embedded controls keep their own touches.
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let hit = super.hitTest(point, with: event)
        guard onTap != nil, hit != nil else { return hit }
        return (hit is UIControl && hit !== self) ? hit : self
    }

    override var isHighlighted: Bool {
        didSet { alpha = (isHighlighted && onTap != nil) ? 0.6 : 1 }
    }

    @objc private func tapped() {
        onTap?()
    }
}

// MARK: - Inputs

/// Rounded search box with a magnifier.
final class DKSearchField: UIView, UITextFieldDelegate {

    var onChange: ((String) -> Void)?
    let textField = UITextField()

    var text: String {
        get { textField.text ?? "" }
        set { textField.text = newValue }
    }

    init(placeholder: String) {
        super.init(frame: .zero)
        backgroundColor = .white
        layer.cornerRadius = 16
        layer.borderWidth = 1
        layer.borderColor = DK.line.cgColor
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: 46).isActive = true

        let icon = DK.icon("magnifyingglass", size: 15, color: DK.faint)
        textField.attributedPlaceholder = NSAttributedString(string: placeholder, attributes: [.foregroundColor: DK.faint, .font: DK.font(13, .medium)])
        textField.font = DK.font(13, .medium)
        textField.textColor = DK.ink
        textField.autocorrectionType = .no
        textField.returnKeyType = .search
        textField.clearButtonMode = .whileEditing
        textField.delegate = self
        textField.addTarget(self, action: #selector(changed), for: .editingChanged)

        let row = DK.hstack([icon, textField], spacing: 8)
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            row.topAnchor.constraint(equalTo: topAnchor),
            row.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    @objc private func changed() {
        onChange?(text)
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
}

/// Rounded single-line input used in forms and sheets.
final class DKTextField: UITextField, UITextFieldDelegate {

    var onChange: ((String) -> Void)?

    init(placeholder: String, text: String = "", keyboard: UIKeyboardType = .default) {
        super.init(frame: .zero)
        self.text = text
        attributedPlaceholder = NSAttributedString(string: placeholder, attributes: [.foregroundColor: DK.faint, .font: DK.font(14, .medium)])
        font = DK.font(14, .semibold)
        textColor = DK.ink
        keyboardType = keyboard
        autocorrectionType = .no
        backgroundColor = .white
        layer.cornerRadius = 16
        layer.borderWidth = 1
        layer.borderColor = DK.line.cgColor
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: 48).isActive = true
        delegate = self
        addTarget(self, action: #selector(changed), for: .editingChanged)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func textRect(forBounds bounds: CGRect) -> CGRect { bounds.insetBy(dx: 16, dy: 0) }
    override func editingRect(forBounds bounds: CGRect) -> CGRect { bounds.insetBy(dx: 16, dy: 0) }
    override func placeholderRect(forBounds bounds: CGRect) -> CGRect { bounds.insetBy(dx: 16, dy: 0) }

    @objc private func changed() {
        onChange?(text ?? "")
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
}

/// Rounded multi-line input.
final class DKTextView: UITextView {

    init(text: String = "", height: CGFloat = 96) {
        super.init(frame: .zero, textContainer: nil)
        self.text = text
        font = DK.font(14, .medium)
        textColor = DK.ink
        backgroundColor = .white
        layer.cornerRadius = 16
        layer.borderWidth = 1
        layer.borderColor = DK.line.cgColor
        textContainerInset = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: height).isActive = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

extension DK {
    /// Form field: small bold caption above an input.
    static func field(_ caption: String, _ input: UIView) -> UIView {
        vstack([label(caption, size: 12, weight: .bold, color: text), input], spacing: 6)
    }
}

/// Title + subtitle on the left, UISwitch on the right.
final class DKSwitchRow: UIView {

    var onChange: ((Bool) -> Void)?
    let toggle = UISwitch()

    init(title: String, subtitle: String? = nil, isOn: Bool) {
        super.init(frame: .zero)
        toggle.isOn = isOn
        toggle.onTintColor = DK.blue
        toggle.addTarget(self, action: #selector(changed), for: .valueChanged)
        toggle.setContentHuggingPriority(.required, for: .horizontal)
        var labels: [UIView] = [DK.label(title, size: 14, weight: .bold)]
        if let subtitle = subtitle, !subtitle.isEmpty {
            labels.append(DK.label(subtitle, size: 12, color: DK.muted))
        }
        let row = DK.hstack([DK.vstack(labels, spacing: 1), toggle], spacing: 12)
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: topAnchor, constant: 4),
            row.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -4),
            row.leadingAnchor.constraint(equalTo: leadingAnchor),
            row.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    @objc private func changed() {
        onChange?(toggle.isOn)
    }
}

// MARK: - Progress bar

/// Rounded track with a gradient (or tinted) fill; `progress` is 0…1.
final class DKProgressBar: UIView {

    private let fill: UIView
    private var fillWidth: NSLayoutConstraint?

    var progress: CGFloat = 0 {
        didSet { updateFill(animated: true) }
    }

    init(progress: CGFloat = 0, tint: UIColor? = nil, height: CGFloat = 8) {
        if let tint = tint {
            let plain = UIView()
            plain.backgroundColor = tint
            fill = plain
        } else {
            fill = DKGradientView()
        }
        super.init(frame: .zero)
        self.progress = progress
        backgroundColor = DK.tile
        clipsToBounds = true
        layer.cornerRadius = height / 2
        fill.layer.cornerRadius = height / 2
        fill.clipsToBounds = true
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: height).isActive = true
        fill.translatesAutoresizingMaskIntoConstraints = false
        addSubview(fill)
        NSLayoutConstraint.activate([
            fill.leadingAnchor.constraint(equalTo: leadingAnchor),
            fill.topAnchor.constraint(equalTo: topAnchor),
            fill.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        updateFill(animated: false)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func updateFill(animated: Bool) {
        fillWidth?.isActive = false
        let clamped = min(max(progress, 0), 1)
        fillWidth = fill.widthAnchor.constraint(equalTo: widthAnchor, multiplier: max(clamped, 0.0001))
        fillWidth?.isActive = true
        if animated, window != nil {
            UIView.animate(withDuration: 0.35) { self.layoutIfNeeded() }
        }
    }
}

// MARK: - Empty state

/// Dashed placeholder card shown when a list has nothing to display.
final class DKEmptyState: UIView {

    private let border = CAShapeLayer()

    init(symbol: String, title: String, subtitle: String? = nil) {
        super.init(frame: .zero)
        backgroundColor = .white
        layer.cornerRadius = 22
        border.strokeColor = DK.line.cgColor
        border.fillColor = nil
        border.lineDashPattern = [5, 4]
        layer.addSublayer(border)

        var views: [UIView] = [
            DK.icon(symbol, size: 26, color: DK.chevron),
            DK.label(title, size: 14, weight: .bold, alignment: .center)
        ]
        if let subtitle = subtitle, !subtitle.isEmpty {
            views.append(DK.label(subtitle, size: 12, color: DK.muted, alignment: .center))
        }
        let stack = DK.vstack(views, spacing: 6, alignment: .center)
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 24),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -24),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        border.frame = bounds
        border.path = UIBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), cornerRadius: 22).cgPath
    }
}

// MARK: - Toast

/// Dark pill toast shown above the bottom edge for a moment.
enum DKToast {

    static func show(_ text: String, in controller: UIViewController) {
        guard let host = controller.navigationController?.view ?? controller.view else { return }
        let pill = UIView()
        pill.backgroundColor = DK.rgb(0x111827)
        pill.layer.cornerRadius = 20
        pill.alpha = 0

        let check = DK.icon("checkmark", size: 12, color: DK.rgb(0x34D399), weight: .bold)
        let label = DK.label(text, size: 12, weight: .bold, color: .white, lines: 2)
        let row = DK.hstack([check, label], spacing: 8)
        row.translatesAutoresizingMaskIntoConstraints = false
        pill.addSubview(row)
        pill.translatesAutoresizingMaskIntoConstraints = false
        host.addSubview(pill)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: pill.topAnchor, constant: 11),
            row.bottomAnchor.constraint(equalTo: pill.bottomAnchor, constant: -11),
            row.leadingAnchor.constraint(equalTo: pill.leadingAnchor, constant: 16),
            row.trailingAnchor.constraint(equalTo: pill.trailingAnchor, constant: -16),
            pill.centerXAnchor.constraint(equalTo: host.centerXAnchor),
            pill.bottomAnchor.constraint(equalTo: host.safeAreaLayoutGuide.bottomAnchor, constant: -24),
            pill.widthAnchor.constraint(lessThanOrEqualTo: host.widthAnchor, constant: -48)
        ])
        pill.transform = CGAffineTransform(translationX: 0, y: 12)
        UIView.animate(withDuration: 0.25) {
            pill.alpha = 1
            pill.transform = .identity
        }
        UIView.animate(withDuration: 0.25, delay: 2.2, options: []) {
            pill.alpha = 0
        } completion: { _ in
            pill.removeFromSuperview()
        }
    }
}

// MARK: - Screen base

/// Base of every module screen: light surface, vertical scrolling `content` stack,
/// optional views pinned above (`setPinnedTop`) or below (`setPinnedBottom`) the scroll area.
/// Subclasses override `buildContent()` and call `rebuild()` whenever their state changes.
class DKScreenViewController: UIViewController {

    let scrollView = UIScrollView()
    let content = UIStackView()

    private let pinnedTopContainer = UIStackView()
    private let pinnedBottomContainer = UIStackView()

    override func viewDidLoad() {
        super.viewDidLoad()
        overrideUserInterfaceStyle = .light
        view.backgroundColor = DK.surface

        for container in [pinnedTopContainer, pinnedBottomContainer] {
            container.axis = .vertical
            container.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(container)
        }

        scrollView.alwaysBounceVertical = true
        scrollView.keyboardDismissMode = .interactive
        scrollView.showsVerticalScrollIndicator = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        content.axis = .vertical
        content.spacing = 12
        content.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(content)

        NSLayoutConstraint.activate([
            pinnedTopContainer.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            pinnedTopContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            pinnedTopContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            scrollView.topAnchor.constraint(equalTo: pinnedTopContainer.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: pinnedBottomContainer.topAnchor),

            pinnedBottomContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            pinnedBottomContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            pinnedBottomContainer.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),

            content.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 12),
            content.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24),
            content.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor, constant: 16),
            content.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor, constant: -16)
        ])

        DK.configureScreen?(self)
        rebuild()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Repeated here because a screen can load before it is attached to its container.
        DK.configureScreen?(self)
    }

    /// Return the views of the scrolling area, top to bottom.
    func buildContent() -> [UIView] {
        []
    }

    /// Replaces the scrolling content with a fresh `buildContent()`.
    func rebuild() {
        guard isViewLoaded else { return }
        content.arrangedSubviews.forEach { $0.removeFromSuperview() }
        buildContent().forEach { content.addArrangedSubview($0) }
    }

    /// Pins a view (typically `DKPillTabs`) above the scrolling area, inset 16pt from the edges.
    func setPinnedTop(_ view: UIView?) {
        pinnedTopContainer.arrangedSubviews.forEach { $0.removeFromSuperview() }
        guard let view = view else { return }
        pinnedTopContainer.addArrangedSubview(DK.padded(view, UIEdgeInsets(top: 8, left: 16, bottom: 4, right: 16)))
    }

    /// Pins a view (composer, primary action) below the scrolling area; it rides above the keyboard.
    func setPinnedBottom(_ view: UIView?) {
        pinnedBottomContainer.arrangedSubviews.forEach { $0.removeFromSuperview() }
        guard let view = view else { return }
        pinnedBottomContainer.addArrangedSubview(DK.padded(view, UIEdgeInsets(top: 8, left: 16, bottom: 8, right: 16)))
    }

    func toast(_ text: String) {
        DKToast.show(text, in: self)
    }

    /// Simple confirmation alert with a destructive or default action.
    func confirm(title: String, message: String? = nil, actionTitle: String, destructive: Bool = false, action: @escaping () -> Void) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: DK.tr("Anuluj", "Cancel"), style: .cancel))
        alert.addAction(UIAlertAction(title: actionTitle, style: destructive ? .destructive : .default) { _ in action() })
        present(alert, animated: true)
    }
}

// MARK: - Bottom sheet

/// Bottom sheet with a title, close button and a scrolling stack.
/// Present with `DKSheetViewController.present(from:title:) { sheet in [views] }`;
/// call `sheet.rebuild()` to refresh and `sheet.dismiss(animated:)` to close.
final class DKSheetViewController: UIViewController {

    private let sheetTitle: String
    private let builder: (DKSheetViewController) -> [UIView]
    private let scrollView = UIScrollView()
    private let content = UIStackView()

    init(title: String, builder: @escaping (DKSheetViewController) -> [UIView]) {
        self.sheetTitle = title
        self.builder = builder
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    @discardableResult
    static func present(from presenter: UIViewController, title: String, large: Bool = false,
                        builder: @escaping (DKSheetViewController) -> [UIView]) -> DKSheetViewController {
        let sheet = DKSheetViewController(title: title, builder: builder)
        if let presentation = sheet.sheetPresentationController {
            presentation.detents = large ? [.large()] : [.medium(), .large()]
            presentation.prefersGrabberVisible = true
            presentation.preferredCornerRadius = 28
        }
        presenter.present(sheet, animated: true)
        return sheet
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        overrideUserInterfaceStyle = .light
        view.backgroundColor = .white

        let titleLabel = DK.label(sheetTitle, size: 17, weight: .bold, lines: 2)
        let close = UIButton(type: .system)
        close.setImage(DK.symbol("xmark", size: 12, weight: .bold), for: .normal)
        close.tintColor = DK.ink
        close.backgroundColor = DK.tile
        close.layer.cornerRadius = 16
        close.accessibilityLabel = DK.tr("Zamknij", "Close")
        close.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        close.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            close.widthAnchor.constraint(equalToConstant: 32),
            close.heightAnchor.constraint(equalToConstant: 32)
        ])
        let header = DK.hstack([titleLabel, close], spacing: 12)
        header.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(header)

        scrollView.alwaysBounceVertical = true
        scrollView.keyboardDismissMode = .interactive
        scrollView.showsVerticalScrollIndicator = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        content.axis = .vertical
        content.spacing = 12
        content.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(content)

        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 22),
            header.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            header.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),

            scrollView.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 12),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),

            content.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 4),
            content.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24),
            content.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor, constant: 20),
            content.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor, constant: -20)
        ])
        rebuild()
    }

    func rebuild() {
        guard isViewLoaded else { return }
        content.arrangedSubviews.forEach { $0.removeFromSuperview() }
        builder(self).forEach { content.addArrangedSubview($0) }
    }

    @objc private func closeTapped() {
        dismiss(animated: true)
    }
}

// MARK: - Restyling legacy storyboard screens

/// Scrolling stack that takes over a legacy storyboard screen: `install(in:)` hides the old
/// subviews and fills the view; `set(_:)` replaces the visible content.
final class DKContentView: UIView {

    private let scrollView = UIScrollView()
    private let stack = UIStackView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = DK.surface
        scrollView.alwaysBounceVertical = true
        scrollView.keyboardDismissMode = .interactive
        scrollView.showsVerticalScrollIndicator = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(scrollView)

        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 12),
            stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24),
            stack.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor, constant: -16)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func install(in host: UIView) {
        host.subviews.forEach { $0.isHidden = true }
        host.backgroundColor = DK.surface
        translatesAutoresizingMaskIntoConstraints = false
        host.addSubview(self)
        NSLayoutConstraint.activate([
            topAnchor.constraint(equalTo: host.topAnchor),
            bottomAnchor.constraint(equalTo: host.bottomAnchor),
            leadingAnchor.constraint(equalTo: host.leadingAnchor),
            trailingAnchor.constraint(equalTo: host.trailingAnchor)
        ])
    }

    func set(_ views: [UIView]) {
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        views.forEach { stack.addArrangedSubview($0) }
    }
}

extension DKPillTabs {

    /// Puts pill tabs in place of a legacy `UISegmentedControl`, which stays in the hierarchy (hidden)
    /// and keeps driving the screen: every change is forwarded to it as `.valueChanged`.
    /// Legacy segment titles are used when present; `fallbackTitles` (indexed like the segments) cover empty ones.
    @discardableResult
    static func replacing(_ legacy: UISegmentedControl, fallbackTitles: [String]) -> DKPillTabs? {
        guard let host = legacy.superview else { return nil }
        // (legacy segment index, title); segments without any title are placeholders and are left out
        let segments = (0..<legacy.numberOfSegments).compactMap { index -> (Int, String)? in
            var title = legacy.titleForSegment(at: index) ?? ""
            if title.isEmpty, index < fallbackTitles.count { title = fallbackTitles[index] }
            return title.isEmpty ? nil : (index, title)
        }
        let selected = segments.firstIndex { $0.0 == legacy.selectedSegmentIndex } ?? 0
        let tabs = DKPillTabs(titles: segments.map { $0.1 }, selectedIndex: selected)
        tabs.onChange = { [weak legacy] index in
            legacy?.selectedSegmentIndex = segments[index].0
            legacy?.sendActions(for: .valueChanged)
        }
        legacy.isHidden = true
        host.backgroundColor = DK.surface
        host.addSubview(tabs)
        NSLayoutConstraint.activate([
            tabs.topAnchor.constraint(equalTo: legacy.topAnchor, constant: 6),
            tabs.leadingAnchor.constraint(equalTo: host.leadingAnchor, constant: 16),
            tabs.trailingAnchor.constraint(equalTo: host.trailingAnchor, constant: -16)
        ])
        return tabs
    }
}
