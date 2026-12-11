//
//  EmailTableViewCell.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 15.05.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//

import UIKit
protocol EmailCellProtocol : class {
    func showEmail(_ email:Email)
}
class EmailTableViewCell: UITableViewCell {
    var delegate : EmailCellProtocol?
    var email : Email?
    @IBOutlet weak var Title: UILabel!
    @IBOutlet weak var From: UILabel!
    @IBOutlet weak var To: UILabel!
    @IBOutlet weak var CreatedAt: UILabel!
    @IBOutlet weak var EmailButton: UIButton! {
        didSet {
            EmailButton.titleLabel?.textAlignment = .center
            EmailButton.setTitle(NSLocalizedString("SZCZEGÓŁY", comment: ""), for: .normal)
            EmailButton.layer.borderColor = Constants.BrandColor.cgColor
            EmailButton.setTitleColor(Constants.BrandColor, for: .normal)
            EmailButton.layer.borderWidth = Constants.CellButtonBorderWidth
            EmailButton.contentEdgeInsets = Constants.DefaultUIEdgeInsets
            EmailButton.layer.cornerRadius = Constants.DefaultCornerRadius
        }

    }
    @IBAction func EmailDetailsClicke(_ sender: Any) {
        if let _email = email {
            delegate?.showEmail(_email)
        }
    }
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }
    func fillWith(_ email: Email)
    {
        self.email = email;
        
        self.Title.text = email.topic;
        var createAt = ""
        
        if let _createAt = email.createAt {
            createAt = Helper.dateFormat(Constants.DefaultDateTimeFormat).string(from: _createAt)
        }
        self.CreatedAt.text = "\(NSLocalizedString("Otrzymano: ", comment: "")): \(createAt)";
        self.From.text = "\(NSLocalizedString("Od: ", comment: "")): \(email.emailFrom ?? "")";
        self.To.text = "\(NSLocalizedString("Do: ", comment: "")): \(email.emailTo ?? "")";
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        //super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }

}
