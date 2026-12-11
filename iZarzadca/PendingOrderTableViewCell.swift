//
//  PendingOrderTableViewCell.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 order_wait_row.xml Parity)
//

import UIKit

protocol PendingOrderCellProtocol: AnyObject {
    func didButtonCliked(_ buttonName: ButtonName, cell: PendingOrderTableViewCell)
}

class PendingOrderTableViewCell: UITableViewCell {

    weak var delegate: PendingOrderCellProtocol?
    private var orderId: String?
    private var issueDescription: String?

    // Keep storyboard IBOutlets connected (hidden)
    @IBOutlet private weak var periodOfTimeLabel: UILabel!
    @IBOutlet private weak var serviceNameLabel: UILabel!
    @IBOutlet private weak var serviceAddressLabel: UILabel!
    @IBOutlet private weak var askAgainButton: UIButton!
    @IBOutlet private weak var cancelOrderButton: UIButton!

    // 1:1 Android order_wait_row.xml CardView hierarchy
    private let cardView = ServiceTheme.makeMaterialCard(cornerRadius: 10)
    private let titleLbl = UILabel()
    private let addressLbl = UILabel()
    private let askBtn = UIButton(type: .system)
    private let removeBtn = UIButton(type: .system)
    private var didBuildCard = false

    override func awakeFromNib() {
        super.awakeFromNib()
        setupAndroidCard()
    }

    private func setupAndroidCard() {
        guard !didBuildCard else { return }
        didBuildCard = true

        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none
        contentView.subviews.forEach { $0.isHidden = true }

        contentView.addSubview(cardView)

        titleLbl.font = ServiceTheme.mediumFont(14)
        titleLbl.textColor = ServiceTheme.androidText1
        titleLbl.numberOfLines = 0

        let addressRow = UIStackView()
        addressRow.axis = .horizontal
        addressRow.alignment = .center
        addressRow.spacing = 10

        let pinIcon = UIImageView(image: UIImage(systemName: "mappin.and.ellipse"))
        pinIcon.tintColor = ServiceTheme.androidSky
        pinIcon.contentMode = .scaleAspectFit
        pinIcon.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            pinIcon.widthAnchor.constraint(equalToConstant: 15),
            pinIcon.heightAnchor.constraint(equalToConstant: 15)
        ])

        addressLbl.font = ServiceTheme.regularFont(12)
        addressLbl.textColor = ServiceTheme.androidText1
        addressLbl.numberOfLines = 2
        addressRow.addArrangedSubview(pinIcon)
        addressRow.addArrangedSubview(addressLbl)

        askBtn.setTitle(NSLocalizedString("Zapytaj ponownie", comment: ""), for: .normal)
        askBtn.setTitleColor(ServiceTheme.androidMain, for: .normal)
        askBtn.titleLabel?.font = ServiceTheme.mediumFont(13)
        askBtn.backgroundColor = ServiceTheme.androidBlueBg
        askBtn.layer.borderColor = ServiceTheme.androidMain.cgColor
        askBtn.layer.borderWidth = 1
        askBtn.layer.cornerRadius = 10
        askBtn.contentEdgeInsets = UIEdgeInsets(top: 8, left: 14, bottom: 8, right: 14)
        askBtn.addTarget(self, action: #selector(askAgain(_:)), for: .touchUpInside)

        removeBtn.setTitle(NSLocalizedString("Usuń", comment: ""), for: .normal)
        removeBtn.setTitleColor(ServiceTheme.androidRed, for: .normal)
        removeBtn.titleLabel?.font = ServiceTheme.mediumFont(13)
        removeBtn.backgroundColor = ServiceTheme.androidRedBg
        removeBtn.layer.borderColor = ServiceTheme.androidRed.cgColor
        removeBtn.layer.borderWidth = 1
        removeBtn.layer.cornerRadius = 10
        removeBtn.contentEdgeInsets = UIEdgeInsets(top: 8, left: 14, bottom: 8, right: 14)
        removeBtn.addTarget(self, action: #selector(cancelOrder(_:)), for: .touchUpInside)

        let btnRow = UIStackView(arrangedSubviews: [UIView(), askBtn, removeBtn])
        btnRow.axis = .horizontal
        btnRow.spacing = 10
        btnRow.alignment = .center

        let stack = UIStackView(arrangedSubviews: [titleLbl, addressRow, btnRow])
        stack.axis = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(stack)

        NSLayoutConstraint.activate([
            cardView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 5),
            cardView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -5),
            cardView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 14),
            cardView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -14),

            stack.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 12),
            stack.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -12),
            stack.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 15),
            stack.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -15)
        ])
    }

    @IBAction func cancelOrder(_ sender: UIButton) {
        delegate?.didButtonCliked(ButtonName.cancelOrder, cell: self)
    }

    @IBAction func askAgain(_ sender: UIButton) {
        delegate?.didButtonCliked(ButtonName.askAgain, cell: self)
    }

    func fillWith(_ pendingOrder: PendingOrder) {
        setupAndroidCard()
        let addr = [pendingOrder.street + " " + pendingOrder.number, pendingOrder.postalCode + " " + pendingOrder.city]
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")

        titleLbl.text = pendingOrder.serviceName
        addressLbl.text = addr
        orderId = pendingOrder.id
        issueDescription = pendingOrder.issueDescription
    }

    func OrderId() -> String? {
        return orderId
    }
}
