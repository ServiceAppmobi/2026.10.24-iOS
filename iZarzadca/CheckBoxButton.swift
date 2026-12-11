//
//  CheckBoxButton.swift
//  iZarzadca
//
//  Created by Borowko, Lukasz on 15.03.2016.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import UIKit

class CheckBoxButton: UIButton {

    let checkedImage = UIImage(named: "icoCHECKBOXcheck")
    let uncheckedImage = UIImage(named: "icoCHECKBOXempty")
    
    var isChecked: Bool = false {
        didSet {
            
            if isChecked == false {
                self.setImage(uncheckedImage, for: .normal)
            } else {
                self.setImage(checkedImage, for: .normal)
            }
        }
    }
    
    override func awakeFromNib() {
        self.addTarget(self, action: #selector(self.buttonClicked(_:)), for: UIControlEvents.touchUpInside)
    }
    
    @objc func buttonClicked(_ sender: UIButton) {
        if sender == self {
            isChecked = !isChecked
        }
    }
    
    /*
    // Only override drawRect: if you perform custom drawing.
    // An empty implementation adversely affects performance during animation.
    override func drawRect(rect: CGRect) {
        // Drawing code
    }
    */

}
