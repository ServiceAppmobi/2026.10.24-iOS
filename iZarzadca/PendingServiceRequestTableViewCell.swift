//
//  PendingServiceRequestTableViewCell.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 service_pending_row.xml Parity)
//

import UIKit

protocol PendingServiceRequestCellProtocol: AnyObject {
    func didButtonCliked(_ buttonName: ButtonName, cell: PendingServiceRequestTableViewCell)
    func showServiceRequestDetails(_ serviceRequestId: String)
}

class PendingServiceRequestTableViewCell: UITableViewCell {

    var accepted = false
    var serviceRequestId: String?
    var startDateTime: Date?
    var phoneNumber: String?
    var isPaymentRequired: Bool = false
    var pendingServiceRequest: PendingServiceRequest?

    weak var delegate: PendingServiceRequestCellProtocol?

    @IBOutlet private weak var nrLabel: UILabel!
    @IBOutlet private weak var periodOfTimeandDistanceLabel: UILabel!
    @IBOutlet private weak var serviceNameLabel: UILabel!
    @IBOutlet private weak var serviceAddressLabel: UILabel!
    @IBOutlet private weak var showDetailsButton: UIButton!
    @IBOutlet private weak var acceptButton: UIButton!
    @IBOutlet private weak var rejectButton: UIButton!

    private let cardView = ServiceTheme.makeMaterialCard(cornerRadius: 10)
    private let titleLbl = UILabel()
    private let detailsBtn = UIButton(type: .system)
    private let distanceLbl = UILabel()
    private let dateValueLbl = UILabel()
    private let addressValueLbl = UILabel()
    private let acceptBtn = UIButton(type: .system)
    private let declineBtn = UIButton(type: .system)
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

        acceptBtn.setTitle(NSLocalizedString("Akceptuj", comment: ""), for: .normal)
        acceptBtn.setTitleColor(.white, for: .normal)
        acceptBtn.titleLabel?.font = ServiceTheme.mediumFont(13)
        acceptBtn.backgroundColor = ServiceTheme.androidMain
        acceptBtn.layer.cornerRadius = 10
        acceptBtn.contentEdgeInsets = UIEdgeInsets(top: 8, left: 16, bottom: 8, right: 16)
        acceptBtn.addTarget(self, action: #selector(acceptServiceRequest(_:)), for: .touchUpInside)

        declineBtn.setTitle(NSLocalizedString("Odrzuć", comment: ""), for: .normal)
        declineBtn.setTitleColor(ServiceTheme.androidMain, for: .normal)
        declineBtn.titleLabel?.font = ServiceTheme.mediumFont(13)
        declineBtn.backgroundColor = .white
        declineBtn.layer.borderColor = ServiceTheme.androidMain.cgColor
        declineBtn.layer.borderWidth = 1
        declineBtn.layer.cornerRadius = 10
        declineBtn.contentEdgeInsets = UIEdgeInsets(top: 8, left: 16, bottom: 8, right: 16)
        declineBtn.addTarget(self, action: #selector(rejectServiceRequest(_:)), for: .touchUpInside)

        let btnRow = UIStackView(arrangedSubviews: [UIView(), acceptBtn, declineBtn])
        btnRow.axis = .horizontal
        btnRow.spacing = 10

        let stack = UIStackView(arrangedSubviews: [topRow, distRow, dateRow, addressRow, btnRow])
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
            keyLbl.widthAnchor.constraint(equalTo: row.widthAnchor, multiplier: 0.4),

            valueLabel.topAnchor.constraint(equalTo: row.topAnchor),
            valueLabel.leadingAnchor.constraint(equalTo: keyLbl.trailingAnchor, constant: 6),
            valueLabel.trailingAnchor.constraint(equalTo: row.trailingAnchor),
            valueLabel.bottomAnchor.constraint(equalTo: row.bottomAnchor),
            row.bottomAnchor.constraint(greaterThanOrEqualTo: keyLbl.bottomAnchor)
        ])
        return row
    }

    @IBAction func acceptServiceRequest(_ sender: UIButton) {
        delegate?.didButtonCliked(ButtonName.acceptServiceRequest, cell: self)
    }

    @IBAction func rejectServiceRequest(_ sender: UIButton) {
        delegate?.didButtonCliked(ButtonName.rejectServiceRequest, cell: self)
    }

    @IBAction func showDetails(_ sender: UIButton) {
        if let serviceRequestId = serviceRequestId {
            delegate?.showServiceRequestDetails(serviceRequestId)
        }
    }

    func fillWith(_ pendingServiceRequest: PendingServiceRequest, indexPath: IndexPath) {
        setupAndroidCard()
        self.pendingServiceRequest = pendingServiceRequest
        isPaymentRequired = pendingServiceRequest.isPaymentRequired
        serviceRequestId = pendingServiceRequest.id

        var startStr = ""
        if let s = pendingServiceRequest.startDateTime {
            startStr = Helper.dateFormat(Constants.LiteralDateTimeFormat).string(from: s)
        }
        var endStr = ""
        if let e = pendingServiceRequest.endDateTime {
            endStr = Helper.dateFormat(Constants.LiteralDateTimeFormat).string(from: e)
        }

        titleLbl.text = "\(indexPath.row + 1). \(pendingServiceRequest.serviceName)"
        distanceLbl.text = pendingServiceRequest.distanceToCustomer
        dateValueLbl.text = (!endStr.isEmpty && endStr != startStr) ? "\(startStr) - \(endStr)" : startStr
        let streetWithNumber = [pendingServiceRequest.street, pendingServiceRequest.number]
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            .joined(separator: " ")
        addressValueLbl.text = [streetWithNumber, pendingServiceRequest.postalCode, pendingServiceRequest.city]
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            .joined(separator: ", ")
    }
}
