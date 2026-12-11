//
//  AcceptedServiceRequestTableViewCell.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 service_during_row.xml Parity)
//

import UIKit

protocol AcceptedServiceRequestCellProtocol: AnyObject {
    func showServiceRequestDetails(_ serviceRequestId: String)
}

class AcceptedServiceRequestTableViewCell: UITableViewCell {

    private var serviceRequestId: String?
    weak var delegate: AcceptedServiceRequestCellProtocol?

    @IBOutlet private weak var nrLabel: UILabel!
    @IBOutlet private weak var periodOfTimeandDistanceLabel: UILabel!
    @IBOutlet private weak var serviceNameLabel: UILabel!
    @IBOutlet private weak var serviceAddressLabel: UILabel!
    @IBOutlet private weak var showDetailsButton: UIButton!

    private let cardView = ServiceTheme.makeMaterialCard(cornerRadius: 10)
    private let titleLbl = UILabel()
    private let detailsBtn = UIButton(type: .system)
    private let distanceLbl = UILabel()
    private let dateValueLbl = UILabel()
    private let addressValueLbl = UILabel()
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
        titleLbl.numberOfLines = 2

        detailsBtn.setTitle(NSLocalizedString("Szczegóły", comment: ""), for: .normal)
        detailsBtn.setTitleColor(ServiceTheme.androidMain, for: .normal)
        detailsBtn.titleLabel?.font = ServiceTheme.mediumFont(14)
        detailsBtn.setContentHuggingPriority(.required, for: .horizontal)
        detailsBtn.addTarget(self, action: #selector(showDetails(_:)), for: .touchUpInside)

        let topRow = UIStackView(arrangedSubviews: [titleLbl, detailsBtn])
        topRow.axis = .horizontal
        topRow.alignment = .top
        topRow.spacing = 8

        let geoIcon = UIImageView(image: UIImage(systemName: "location.fill"))
        geoIcon.tintColor = ServiceTheme.androidSky
        geoIcon.contentMode = .scaleAspectFit
        geoIcon.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            geoIcon.widthAnchor.constraint(equalToConstant: 14),
            geoIcon.heightAnchor.constraint(equalToConstant: 14)
        ])

        distanceLbl.font = ServiceTheme.mediumFont(12)
        distanceLbl.textColor = ServiceTheme.androidText1
        let distRow = UIStackView(arrangedSubviews: [geoIcon, distanceLbl])
        distRow.axis = .horizontal
        distRow.alignment = .center
        distRow.spacing = 10

        let dateRow = makeKeyValueRow(key: NSLocalizedString("Data", comment: ""), valueLabel: dateValueLbl)
        let addressRow = makeKeyValueRow(key: NSLocalizedString("Adres", comment: ""), valueLabel: addressValueLbl)

        let stack = UIStackView(arrangedSubviews: [topRow, distRow, dateRow, addressRow])
        stack.axis = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(stack)

        NSLayoutConstraint.activate([
            cardView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 4),
            cardView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -4),
            cardView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 14),
            cardView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -14),

            stack.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 10),
            stack.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -10),
            stack.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -16)
        ])
    }

    private func makeKeyValueRow(key: String, valueLabel: UILabel) -> UIView {
        let row = UIView()
        let keyLbl = UILabel()
        keyLbl.text = key
        keyLbl.font = ServiceTheme.mediumFont(12)
        keyLbl.textColor = ServiceTheme.androidText1
        keyLbl.translatesAutoresizingMaskIntoConstraints = false

        valueLabel.font = ServiceTheme.regularFont(12)
        valueLabel.textColor = ServiceTheme.androidText1
        valueLabel.numberOfLines = 0
        valueLabel.translatesAutoresizingMaskIntoConstraints = false

        row.addSubview(keyLbl)
        row.addSubview(valueLabel)
        NSLayoutConstraint.activate([
            keyLbl.topAnchor.constraint(equalTo: row.topAnchor),
            keyLbl.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            keyLbl.widthAnchor.constraint(equalTo: row.widthAnchor, multiplier: 0.36),

            valueLabel.topAnchor.constraint(equalTo: row.topAnchor),
            valueLabel.leadingAnchor.constraint(equalTo: keyLbl.trailingAnchor, constant: 6),
            valueLabel.trailingAnchor.constraint(equalTo: row.trailingAnchor),
            valueLabel.bottomAnchor.constraint(equalTo: row.bottomAnchor),
            row.bottomAnchor.constraint(greaterThanOrEqualTo: keyLbl.bottomAnchor)
        ])
        return row
    }

    @IBAction func showDetails(_ sender: UIButton) {
        if let serviceRequestId = serviceRequestId {
            delegate?.showServiceRequestDetails(serviceRequestId)
        }
    }

    func fillWith(_ acceptedServiceRequest: AcceptedServiceRequest, indexPath: IndexPath) {
        setupAndroidCard()
        serviceRequestId = acceptedServiceRequest.id

        var startStr = ""
        if let s = acceptedServiceRequest.startDateTime {
            startStr = Helper.dateFormat(Constants.LiteralDateTimeFormat).string(from: s)
        }
        var endStr = ""
        if let e = acceptedServiceRequest.endDateTime {
            endStr = Helper.dateFormat(Constants.LiteralDateTimeFormat).string(from: e)
        }

        titleLbl.text = "\(indexPath.row + 1). \(acceptedServiceRequest.serviceName)"
        distanceLbl.text = acceptedServiceRequest.distanceToCustomer
        dateValueLbl.text = (!endStr.isEmpty && endStr != startStr) ? "\(startStr) - \(endStr)" : startStr
        addressValueLbl.text = [acceptedServiceRequest.street, acceptedServiceRequest.postalCode, acceptedServiceRequest.city]
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            .joined(separator: ", ")
    }
}
