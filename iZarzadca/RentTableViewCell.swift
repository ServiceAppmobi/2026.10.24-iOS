//
//  RentTableViewCell.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 11.04.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//

import UIKit

class RentTableViewCell: UITableViewCell {

    @IBOutlet weak var creationDateLabel: UILabel!
    @IBOutlet weak var amountLabel: UILabel!
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
       // super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }
    func fillWith(rent: Rent) {
        var createDate = ""
       
        if let _createDate = rent.createDate {
            createDate = Helper.dateFormat(Constants.DefaultDateTimeFormat).string(from: _createDate)
        }

        self.creationDateLabel.text = createDate;
        self.amountLabel.text = "\(rent.amount ?? 0)";
    }
}
