//
//  AcceptedOrderTableViewCell.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 order_accepted_row.xml Parity)
//

import UIKit

protocol AcceptedOrderCellProtocol: AnyObject {
    func didButtonCliked(_ buttonName: ButtonName, cell: AcceptedOrderTableViewCell)
    func callProvider(phone: String)
    func whatsappProvider(phone: String)
}

class AcceptedOrderTableViewCell: UITableViewCell {

    private var orderId: String?
    private var providerPhone: String = ""
    weak var delegate: AcceptedOrderCellProtocol?

    @IBOutlet private weak var periodOfTimeLabel: UILabel!
    @IBOutlet private weak var serviceNameLabel: UILabel!
    @IBOutlet private weak var serviceProviderLabel: UILabel!
    @IBOutlet private weak var serviceAddressLabel: UILabel!
    @IBOutlet private weak var closeOrderButton: UIButton!

    private let cardView = ServiceTheme.makeMaterialCard(cornerRadius: 10)
    private let titleLbl = UILabel()
    private let providerLbl = UILabel()
    private let addressLbl = UILabel()
    private let contactRow = UIStackView()
    private let phoneBtn = UIButton(type: .system)
    private let whatsappBtn = UIButton(type: .system)
    private let closeBtn = UIButton(type: .system)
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

        // Contact buttons (Call by Phone + WhatsApp when phone is available)
        phoneBtn.setImage(UIImage(systemName: "phone.fill"), for: .normal)
        phoneBtn.setTitle("  " + ServiceAppI18n.tr("call_by_phone"), for: .normal)
        phoneBtn.tintColor = ServiceTheme.androidMain
        phoneBtn.setTitleColor(ServiceTheme.androidMain, for: .normal)
        phoneBtn.titleLabel?.font = ServiceTheme.mediumFont(12)
        phoneBtn.backgroundColor = .white
        phoneBtn.layer.borderColor = ServiceTheme.androidMain.cgColor
        phoneBtn.layer.borderWidth = 1
        phoneBtn.layer.cornerRadius = 10
        phoneBtn.heightAnchor.constraint(equalToConstant: 40).isActive = true
        phoneBtn.addTarget(self, action: #selector(callTapped), for: .touchUpInside)

        whatsappBtn.setImage(UIImage(systemName: "message.fill"), for: .normal)
        whatsappBtn.setTitle("  WhatsApp", for: .normal)
        whatsappBtn.tintColor = .white
        whatsappBtn.setTitleColor(.white, for: .normal)
        whatsappBtn.titleLabel?.font = ServiceTheme.boldFont(12)
        whatsappBtn.backgroundColor = ServiceTheme.whatsappGreen
        whatsappBtn.layer.cornerRadius = 10
        whatsappBtn.heightAnchor.constraint(equalToConstant: 40).isActive = true
        whatsappBtn.addTarget(self, action: #selector(whatsappTapped), for: .touchUpInside)

        contactRow.axis = .horizontal
        contactRow.distribution = .fillEqually
        contactRow.spacing = 8
        contactRow.addArrangedSubview(phoneBtn)
        contactRow.addArrangedSubview(whatsappBtn)
        contactRow.isHidden = true

        closeBtn.setTitle(NSLocalizedString("Zamknij zlecenie", comment: ""), for: .normal)
        closeBtn.setTitleColor(.white, for: .normal)
        closeBtn.titleLabel?.font = ServiceTheme.mediumFont(13)
        closeBtn.backgroundColor = ServiceTheme.androidMain
        closeBtn.layer.cornerRadius = 10
        closeBtn.contentEdgeInsets = UIEdgeInsets(top: 10, left: 16, bottom: 10, right: 16)
        closeBtn.heightAnchor.constraint(equalToConstant: 44).isActive = true
        closeBtn.addTarget(self, action: #selector(closeOrder(_:)), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [titleLbl, providerRow, addressRow, contactRow, closeBtn])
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

    @objc private func callTapped() {
        if !providerPhone.isEmpty {
            delegate?.callProvider(phone: providerPhone)
        }
    }

    @objc private func whatsappTapped() {
        if !providerPhone.isEmpty {
            delegate?.whatsappProvider(phone: providerPhone)
        }
    }

    @IBAction func closeOrder(_ sender: UIButton) {
        delegate?.didButtonCliked(ButtonName.closeOrder, cell: self)
    }

    func fillWith(_ acceptedOrder: AcceptedOrder) {
        setupAndroidCard()
        let addr = [acceptedOrder.street + " " + acceptedOrder.number, acceptedOrder.postalCode + " " + acceptedOrder.city]
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")

        orderId = acceptedOrder.id
        providerPhone = acceptedOrder.phone.trimmingCharacters(in: .whitespacesAndNewlines)
        titleLbl.text = acceptedOrder.serviceName
        providerLbl.text = acceptedOrder.serviceProvider
        addressLbl.text = addr
        contactRow.isHidden = providerPhone.isEmpty
    }

    func OrderId() -> String? {
        return orderId
    }
}
