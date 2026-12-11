//
//  MessagesViewController.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 12.05.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//

import UIKit

class MessagesViewController: UIViewController {
    var currentViewController: UIViewController?
    enum TabIndex : Int {
        case email
        
    }
    var emailDataViewController : EmailViewController?;
    
    @IBOutlet weak var rightMenuButton: UIBarButtonItem!
    @IBOutlet weak var contentView: UIView!
    
    @IBOutlet weak var messagesSegmentsControl: UISegmentedControl!{
        didSet {
            var attributes: [AnyHashable: Any] = [NSForegroundColorAttributeName : UIColor.white]
            var attributesSelected: [AnyHashable: Any] = [NSForegroundColorAttributeName : UIColor.white]
            
            if let font = UIFont(name: Constants.DefaultSemiBoldFont, size : Constants.defaultSegmentFontSize) {
                attributes[NSFontAttributeName] = font
                attributesSelected[NSFontAttributeName] = font
            }
            
            messagesSegmentsControl.setTitleTextAttributes(attributes, for: .normal)
            messagesSegmentsControl.setTitleTextAttributes(attributesSelected, for: .selected)
            
            messagesSegmentsControl.backgroundColor = Constants.BrandColor
            messagesSegmentsControl.tintColor = Constants.SelectedBrandColor
        }
    }
    
    @IBAction func segmentChanged(_ sender: UISegmentedControl) {
        if self.currentViewController != nil {
            self.currentViewController!.view.removeFromSuperview()
            self.currentViewController!.removeFromParentViewController()
            
            displayCurrentTab(sender.selectedSegmentIndex)
        }
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        messagesSegmentsControl.selectedSegmentIndex = TabIndex.email.rawValue
        displayCurrentTab(TabIndex.email.rawValue)
        
        Helper.AssignRevealMenuButton(self, menuButton: rightMenuButton, buttonBlueColor: true)
        DKPillTabs.replacing(messagesSegmentsControl, fallbackTitles: [DK.tr("Wiadomości e-mail", "E-mail")])
    }
    
    func displayCurrentTab(_ tabIndex: Int){
        if let vc = viewControllerForSelectedSegmentIndex(tabIndex) {
            
            self.addChildViewController(vc)
            vc.didMove(toParentViewController: self)
            
            vc.view.frame = self.contentView.bounds
            self.contentView.addSubview(vc.view)
            self.currentViewController = vc
            vc.viewWillAppear(true)
        }
    }
    
    func viewControllerForSelectedSegmentIndex(_ index: Int) -> UIViewController?
    {
        var vc: UIViewController?
        switch index {
            
        case TabIndex.email.rawValue :
            if emailDataViewController == nil {
                emailDataViewController = self.storyboard?.instantiateViewController(withIdentifier: "EmailViewController") as? EmailViewController
                
            }
            vc = emailDataViewController
            
      
            
        default:
            return nil
        }
        
        return vc
    }
}
