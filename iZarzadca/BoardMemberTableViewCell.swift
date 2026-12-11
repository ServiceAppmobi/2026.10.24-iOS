//
//  BoardMemberTableViewCell.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 10.04.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//

import Foundation

protocol BoardMemberCellProtocol : class {
    func showBoardMemberDetails(_ boardMember:BoardMember)
}
class BoardMemberTableViewCell: UITableViewCell {
    var delegate : BoardMemberCellProtocol?
    var boardMember: BoardMember?
    
    
    @IBOutlet weak var Name: UILabel!
    @IBOutlet weak var Title: UILabel!
    @IBOutlet weak var Email: UILabel!
    @IBOutlet weak var Phone: UILabel!
    @IBOutlet weak var showDetailsButton: BlueOutlineButton!{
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
    @IBAction func showDetails(_ sender: UIButton) {
        delegate?.showBoardMemberDetails(boardMember!)
    }
    func fillWith(_ boardMember:BoardMember, indexPath:IndexPath) {
        self.boardMember = boardMember;
        
        self.Name.text = boardMember.fullName;
        self.Title.text = boardMember.position;
        self.Email.text = "\(NSLocalizedString("Email", comment: "")): \(boardMember.email ?? "")";
        self.Phone.text = "\(NSLocalizedString("Telefon", comment: "")): \(boardMember.phone ?? "")";
    }
    
}
