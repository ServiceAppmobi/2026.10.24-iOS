//
//  FinishedServiceRequestTableViewCell.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 service_complete_row.xml Parity)
//

import UIKit

protocol FinishedServiceRequestCellProtocol: AnyObject {
    func showServiceRequestDetails(_ serviceRequestId: String)
}

class FinishedServiceRequestTableViewCell: UITableViewCell {

    weak var delegate: FinishedServiceRequestCellProtocol?
    var serviceRequestId: String?

    @IBOutlet private weak var periodOfTimeLabel: UILabel!
    @IBOutlet private weak var serviceNameLabel: UILabel!
    @IBOutlet private weak var opinionLabel: UILabel!
    @IBOutlet private weak var starImageView1: UIImageView!
    @IBOutlet private weak var starImageView2: UIImageView!
    @IBOutlet private weak var starImageView3: UIImageView!
    @IBOutlet private weak var starImageView4: UIImageView!
    @IBOutlet private weak var starImageView5: UIImageView!
    @IBOutlet private weak var nrLabel: UILabel!
    @IBOutlet private weak var showDetailsButton: UIButton!

    private let cardView = ServiceTheme.makeMaterialCard(cornerRadius: 10)
    private let titleLbl = UILabel()
    private let starsStack = UIStackView()
    private var starViews: [UIImageView] = []
    private let opinionLbl = UILabel()
    private let detailsBtn = UIButton(type: .system)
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

        starsStack.axis = .horizontal
        starsStack.spacing = 3
        starsStack.alignment = .center
        starViews = (0..<5).map { _ in
            let iv = UIImageView(image: UIImage(systemName: "star"))
            iv.tintColor = ServiceTheme.androidMain
            iv.contentMode = .scaleAspectFit
            iv.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                iv.widthAnchor.constraint(equalToConstant: 15),
                iv.heightAnchor.constraint(equalToConstant: 15)
            ])
            starsStack.addArrangedSubview(iv)
            return iv
        }
        starsStack.addArrangedSubview(UIView())

        opinionLbl.font = ServiceTheme.regularFont(12)
        opinionLbl.textColor = ServiceTheme.androidGrey1
        opinionLbl.numberOfLines = 2

        let leftStack = UIStackView(arrangedSubviews: [titleLbl, starsStack, opinionLbl])
        leftStack.axis = .vertical
        leftStack.spacing = 6

        detailsBtn.setTitle(NSLocalizedString("Szczegóły", comment: ""), for: .normal)
        detailsBtn.setTitleColor(ServiceTheme.androidMain, for: .normal)
        detailsBtn.titleLabel?.font = ServiceTheme.mediumFont(14)
        detailsBtn.setContentHuggingPriority(.required, for: .horizontal)
        detailsBtn.addTarget(self, action: #selector(showDetails(_:)), for: .touchUpInside)

        let hStack = UIStackView(arrangedSubviews: [leftStack, detailsBtn])
        hStack.axis = .horizontal
        hStack.alignment = .center
        hStack.spacing = 12
        hStack.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(hStack)

        NSLayoutConstraint.activate([
            cardView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 5),
            cardView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -5),
            cardView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 14),
            cardView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -14),

            hStack.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 12),
            hStack.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -12),
            hStack.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 16),
            hStack.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -16)
        ])
    }

    @IBAction func showDetails(_ sender: UIButton) {
        if let serviceRequestId = serviceRequestId {
            delegate?.showServiceRequestDetails(serviceRequestId)
        }
    }

    func fillWith(_ finishedServiceRequest: FinishedServiceRequest, indexPath: IndexPath) {
        setupAndroidCard()
        serviceRequestId = finishedServiceRequest.id
        titleLbl.text = "\(indexPath.row + 1). \(finishedServiceRequest.serviceName)"

        let rating = max(0, min(5, finishedServiceRequest.rating))
        for (i, iv) in starViews.enumerated() {
            iv.image = UIImage(systemName: i < rating ? "star.fill" : "star")
            iv.tintColor = i < rating ? ServiceTheme.androidMain : ServiceTheme.androidStroke
        }

        let op = finishedServiceRequest.opinion.trimmingCharacters(in: .whitespacesAndNewlines)
        opinionLbl.text = op
        opinionLbl.isHidden = op.isEmpty
    }
}
