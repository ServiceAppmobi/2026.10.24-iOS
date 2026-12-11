//
//  ServiceProviderTableViewCell.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 provider_row.xml Parity)
//

import UIKit

class ServiceProviderTableViewCell: UITableViewCell {

    @IBOutlet private weak var nrLabel: UILabel!
    @IBOutlet private weak var serviceProvideNameLabel: UILabel!
    @IBOutlet private weak var serviceNameLabel: UILabel!
    @IBOutlet private weak var serviceProviderAddressLabel: UILabel!
    @IBOutlet private weak var opinionsInfoLabel: UILabel!
    @IBOutlet private weak var starImageView1: UIImageView!
    @IBOutlet private weak var starImageView2: UIImageView!
    @IBOutlet private weak var starImageView3: UIImageView!
    @IBOutlet private weak var starImageView4: UIImageView!
    @IBOutlet private weak var starImageView5: UIImageView!

    private let cardView = ServiceTheme.makeMaterialCard(cornerRadius: 10)
    private let nameLbl = UILabel()
    private let addressLbl = UILabel()
    private let opinionsLbl = UILabel()
    private var starViews: [UIImageView] = []
    private var didBuildCard = false

    override func awakeFromNib() {
        super.awakeFromNib()
        setupAndroidCard()
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        cardView.layer.borderWidth = selected ? 1.5 : 0
        cardView.layer.borderColor = selected ? ServiceTheme.androidMain.cgColor : UIColor.clear.cgColor
        cardView.backgroundColor = selected ? ServiceTheme.androidBlueBg : ServiceTheme.m3Surface
    }

    private func setupAndroidCard() {
        guard !didBuildCard else { return }
        didBuildCard = true

        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none
        contentView.subviews.forEach { $0.isHidden = true }

        contentView.addSubview(cardView)

        nameLbl.font = ServiceTheme.mediumFont(14)
        nameLbl.textColor = ServiceTheme.androidText1
        nameLbl.numberOfLines = 1
        nameLbl.lineBreakMode = .byTruncatingTail

        addressLbl.font = ServiceTheme.regularFont(12)
        addressLbl.textColor = ServiceTheme.androidGrey1
        addressLbl.numberOfLines = 1
        addressLbl.lineBreakMode = .byTruncatingTail

        let leftStack = UIStackView(arrangedSubviews: [nameLbl, addressLbl])
        leftStack.axis = .vertical
        leftStack.spacing = 4

        let starsRow = UIStackView()
        starsRow.axis = .horizontal
        starsRow.spacing = 2
        starViews = (0..<5).map { _ in
            let iv = UIImageView(image: UIImage(systemName: "star"))
            iv.tintColor = ServiceTheme.androidMain
            iv.contentMode = .scaleAspectFit
            iv.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                iv.widthAnchor.constraint(equalToConstant: 12),
                iv.heightAnchor.constraint(equalToConstant: 12)
            ])
            starsRow.addArrangedSubview(iv)
            return iv
        }

        opinionsLbl.font = ServiceTheme.mediumFont(11)
        opinionsLbl.textColor = ServiceTheme.androidText1
        opinionsLbl.textAlignment = .right

        let ratingStack = UIStackView(arrangedSubviews: [starsRow, opinionsLbl])
        ratingStack.axis = .vertical
        ratingStack.alignment = .trailing
        ratingStack.spacing = 3
        ratingStack.setContentHuggingPriority(.required, for: .horizontal)

        let chevron = UIImageView(image: UIImage(systemName: "chevron.right"))
        chevron.tintColor = ServiceTheme.androidMain
        chevron.contentMode = .scaleAspectFit
        chevron.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            chevron.widthAnchor.constraint(equalToConstant: 14),
            chevron.heightAnchor.constraint(equalToConstant: 14)
        ])

        let mainRow = UIStackView(arrangedSubviews: [leftStack, ratingStack, chevron])
        mainRow.axis = .horizontal
        mainRow.alignment = .center
        mainRow.spacing = 10
        mainRow.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(mainRow)

        NSLayoutConstraint.activate([
            cardView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 5),
            cardView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -5),
            cardView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 14),
            cardView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -14),

            mainRow.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 12),
            mainRow.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -12),
            mainRow.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 14),
            mainRow.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -14)
        ])
    }

    func fillWith(_ serviceProvider: ServiceProvider, _ serviceName: String?, _ indexPath: IndexPath) {
        setupAndroidCard()
        let num = "\(indexPath.row + 1). "
        let name = serviceProvider.name ?? ""
        let dist = Helper.KilometersFromMeters(serviceProvider.distance)
        nameLbl.text = dist.isEmpty ? "\(num)\(name)" : "\(num)\(name) (\(dist))"

        let count = serviceProvider.ratingsNumber ?? "0"
        opinionsLbl.text = "(\(count) \(ServiceAppI18n.tr("opinions_word")))"

        let addr = [serviceProvider.address?.street, serviceProvider.address?.postalCode, serviceProvider.address?.city]
            .compactMap { $0 }
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            .joined(separator: ", ")
        addressLbl.text = addr.isEmpty ? (serviceName ?? "") : addr

        let rateInt = Int(round(Double(serviceProvider.rating ?? "0") ?? 0))
        for (i, iv) in starViews.enumerated() {
            iv.image = UIImage(systemName: i < rateInt ? "star.fill" : "star")
            iv.tintColor = i < rateInt ? ServiceTheme.androidMain : ServiceTheme.androidStroke
        }
    }
}
