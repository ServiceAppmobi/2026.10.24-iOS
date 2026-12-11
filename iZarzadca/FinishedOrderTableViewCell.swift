//
//  FinishedOrderTableViewCell.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 order_complete_row.xml Parity)
//

import UIKit

protocol FinishedOrderCellProtocol: AnyObject {
    func didButtonCliked(_ buttonName: ButtonName, cell: FinishedOrderTableViewCell)
}

class FinishedOrderTableViewCell: UITableViewCell {
    private var orderId: String?
    weak var delegate: FinishedOrderCellProtocol?

    @IBOutlet private weak var rateButtonWidthConstraint: NSLayoutConstraint!
    @IBOutlet private weak var periodOfTimeLabel: UILabel!
    @IBOutlet private weak var serviceNameLabel: UILabel!
    @IBOutlet private weak var serviceProviderLabel: UILabel!
    @IBOutlet private weak var serviceAddressLabel: UILabel!
    @IBOutlet private weak var rateOrderButton: UIButton!

    private let cardView = ServiceTheme.makeMaterialCard(cornerRadius: 10)
    private let titleLbl = UILabel()
    private let providerLbl = UILabel()
    private let addressLbl = UILabel()
    private let rateBtn = UIButton(type: .system)
    private let btnRow = UIStackView()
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

        let providerRow = makeIconRow(symbol: "briefcase.fill", label: providerLbl)
        let addressRow = makeIconRow(symbol: "mappin.and.ellipse", label: addressLbl)

        rateBtn.setTitle(NSLocalizedString("Oceń", comment: ""), for: .normal)
        rateBtn.setTitleColor(ServiceTheme.androidMain, for: .normal)
        rateBtn.titleLabel?.font = ServiceTheme.mediumFont(13)
        rateBtn.backgroundColor = ServiceTheme.androidBlueBg
        rateBtn.layer.borderColor = ServiceTheme.androidMain.cgColor
        rateBtn.layer.borderWidth = 1
        rateBtn.layer.cornerRadius = 10
        rateBtn.contentEdgeInsets = UIEdgeInsets(top: 7, left: 16, bottom: 7, right: 16)
        rateBtn.addTarget(self, action: #selector(rateOrder(_:)), for: .touchUpInside)

        btnRow.axis = .horizontal
        btnRow.addArrangedSubview(UIView())
        btnRow.addArrangedSubview(rateBtn)

        let stack = UIStackView(arrangedSubviews: [titleLbl, providerRow, addressRow, btnRow])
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

    private func makeIconRow(symbol: String, label: UILabel) -> UIStackView {
        let icon = UIImageView(image: UIImage(systemName: symbol))
        icon.tintColor = ServiceTheme.androidSky
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: 15),
            icon.heightAnchor.constraint(equalToConstant: 15)
        ])
        label.font = ServiceTheme.regularFont(12)
        label.textColor = ServiceTheme.androidText1
        label.numberOfLines = 2
        let row = UIStackView(arrangedSubviews: [icon, label])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 10
        return row
    }

    @IBAction private func rateOrder(_ sender: UIButton) {
        delegate?.didButtonCliked(ButtonName.rateOrder, cell: self)
    }

    func fillWith(_ finishedOrder: FinishedOrder) {
        setupAndroidCard()
        let addr = [finishedOrder.street + " " + finishedOrder.number, finishedOrder.postalCode + " " + finishedOrder.city]
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")

        orderId = finishedOrder.id
        titleLbl.text = finishedOrder.serviceName
        providerLbl.text = finishedOrder.serviceProvider
        addressLbl.text = addr
        btnRow.isHidden = (finishedOrder.rating != -1)
    }

    func OrderId() -> String? {
        return orderId
    }
}
