//
//  AnnouncementTableViewCell.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 19.04.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//

import UIKit
protocol AnnouncementCellProtocol : class {
    func showAnnouncement(_ announcement:Announcement)
}
class AnnouncementTableViewCell: UITableViewCell {

    var delegate : AnnouncementCellProtocol?
    var announcement : Announcement?
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var creationDateLabel: UILabel!
    @IBOutlet weak var validTillLabel: UILabel!
    @IBOutlet weak var communityLabel: UITextView!
    @IBOutlet weak var detailsButton: UIButton! {
        didSet {
            detailsButton.titleLabel?.textAlignment = .center
            detailsButton.setTitle(NSLocalizedString("SZCZEGÓŁY", comment: ""), for: .normal)
            detailsButton.layer.borderColor = Constants.BrandColor.cgColor
            detailsButton.setTitleColor(Constants.BrandColor, for: .normal)
            detailsButton.layer.borderWidth = Constants.CellButtonBorderWidth
            detailsButton.contentEdgeInsets = Constants.DefaultUIEdgeInsets
            detailsButton.layer.cornerRadius = Constants.DefaultCornerRadius
        }

    }
    @IBAction func detailsButtonSelected(_ sender: Any) {
        delegate?.showAnnouncement(announcement!)
    }
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }
    func fillWith(_ announcement: Announcement)
    {
        self.announcement = announcement;
        
        self.titleLabel.text = announcement.name;
        var createDate = ""
        
        if let _createDate = announcement.createDate {
            createDate = Helper.dateFormat(Constants.DefaultDateTimeFormat).string(from: _createDate)
        }
        self.creationDateLabel.text = "\(NSLocalizedString("Data utworzenia", comment: "")): \(createDate)";
        var validTo = ""
        
        if let _validToDate = announcement.validUntil {
            validTo = Helper.dateFormat(Constants.DefaultDateTimeFormat).string(from: _validToDate)
        }
        self.validTillLabel.text = "\(NSLocalizedString("Ważne do", comment: "")): \(validTo)";
        self.communityLabel.text = "\(NSLocalizedString("Wspólnota", comment: "")): \(announcement.community ?? "")";
    
        
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }

}
