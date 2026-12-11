//
//  FailureTableViewCell.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 11.04.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//

import UIKit
protocol FailureCellProtocol : class {
    func showFailureReport(_ failure:FailureReport)
}
class FailureTableViewCell: UITableViewCell {
    var delegate : FailureCellProtocol?
    var failureData : FailureReport?
    
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var createDateLabel: UILabel!
    @IBOutlet weak var statusLabel: UILabel!
    @IBOutlet weak var priorityLabel: UILabel!
    @IBOutlet weak var numberLabel: UILabel!
    @IBOutlet weak var showDetailsButton: UIButton!{
        didSet {
            showDetailsButton.titleLabel?.textAlignment = .center
            showDetailsButton.setTitle(NSLocalizedString("SZCZEGÓŁY", comment: ""), for: .normal)
            showDetailsButton.layer.borderColor = Constants.BrandColor.cgColor
            showDetailsButton.setTitleColor(Constants.BrandColor, for: .normal)
            showDetailsButton.layer.borderWidth = Constants.CellButtonBorderWidth
            showDetailsButton.contentEdgeInsets = Constants.DefaultUIEdgeInsets
            showDetailsButton.layer.cornerRadius = Constants.DefaultCornerRadius
        }
        
    }

    @IBAction func showDetails(_ sender: Any) {
        delegate?.showFailureReport(failureData!)
    }
    func fillWith(_ failure: FailureReport)
    {
        self.failureData = failure;
        
        self.titleLabel.text = failure.title;
        var createDate = ""
        
        if let _createDate = failure.createDate {
            createDate = Helper.dateFormat(Constants.DefaultDateTimeFormat).string(from: _createDate)
        }
        self.createDateLabel.text = "\(NSLocalizedString("Data utworzenia", comment: "")): \(createDate)";
        self.statusLabel.text = "\(NSLocalizedString("Status", comment: "")): \(failure.statusCode ?? "")";
        self.priorityLabel.text = "\(NSLocalizedString("Priorytet", comment: "")): \(failure.priority ?? "")";
        self.numberLabel.text = "\(NSLocalizedString("Numer", comment: "")): \(failure.ticket ?? "")";

    }
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }

}
