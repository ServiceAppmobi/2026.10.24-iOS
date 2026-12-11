//
//  ServiceProviderOpinionsTableViewCell.swift
//  ServiceApp (iOS 15+, Swift 5)
//

import UIKit

class ServiceProviderOpinionsTableViewCell: UITableViewCell {

    @IBOutlet private weak var customerNameLabel: UILabel!
    @IBOutlet private weak var opinionLabel: UILabel!
    @IBOutlet private weak var starImageView1: UIImageView!
    @IBOutlet private weak var starImageView2: UIImageView!
    @IBOutlet private weak var starImageView3: UIImageView!
    @IBOutlet private weak var starImageView4: UIImageView!
    @IBOutlet private weak var starImageView5: UIImageView!

    func fillWith(_ opinion: Opinion) {
        selectionStyle = .none
        customerNameLabel?.text = opinion.customerName
        customerNameLabel?.font = ServiceTheme.semiBoldFont(14)
        customerNameLabel?.textColor = ServiceTheme.androidText1

        opinionLabel?.text = opinion.description
        opinionLabel?.font = ServiceTheme.regularFont(13)
        opinionLabel?.textColor = ServiceTheme.androidGrey1

        let starImageViews = [starImageView1, starImageView2, starImageView3, starImageView4, starImageView5]
        let clampedRating = min(starImageViews.count, max(0, Int(round(Double(opinion.rating ?? 0)))))
        let filled = UIImage(named: "icoSTAR_SMLblue") ?? UIImage(systemName: "star.fill")
        let empty = UIImage(named: "icoSTAR_SMLgray") ?? UIImage(systemName: "star")

        for (index, iv) in starImageViews.enumerated() {
            iv?.image = index < clampedRating ? filled : empty
        }
    }
}
