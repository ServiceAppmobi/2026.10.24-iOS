//
//  CommunityInfoController.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 07.04.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//

import Foundation

class CommunityInfoViewController: UIViewController {
    var currentViewController: UIViewController?
    enum TabIndex : Int {
        case communityContactData
        case boardContactData
    }
    var communityContactDataViewController : CommunityContactDataViewController?;
    var boardContactDataViewController : BoardContactDataViewController?;
    
    @IBOutlet weak var rightMenuButton: UIBarButtonItem!
    @IBOutlet weak var contentView: UIView!
    
    @IBOutlet weak var communitySegmentsControl: UISegmentedControl!{
        didSet {
            var attributes: [AnyHashable: Any] = [NSForegroundColorAttributeName : UIColor.white]
            var attributesSelected: [AnyHashable: Any] = [NSForegroundColorAttributeName : UIColor.white]
            
            if let font = UIFont(name: Constants.DefaultSemiBoldFont, size : Constants.defaultSegmentFontSize) {
                attributes[NSFontAttributeName] = font
                attributesSelected[NSFontAttributeName] = font
            }
            
            communitySegmentsControl.setTitleTextAttributes(attributes, for: .normal)
            communitySegmentsControl.setTitleTextAttributes(attributesSelected, for: .selected)
            
            communitySegmentsControl.backgroundColor = Constants.BrandColor
            communitySegmentsControl.tintColor = Constants.SelectedBrandColor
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
        communitySegmentsControl.selectedSegmentIndex = TabIndex.communityContactData.rawValue
        displayCurrentTab(TabIndex.communityContactData.rawValue)
        
        Helper.AssignRevealMenuButton(self, menuButton: rightMenuButton, buttonBlueColor: true)
        DKPillTabs.replacing(communitySegmentsControl, fallbackTitles: [DK.tr("Wspólnota", "Condominium"), DK.tr("Zarząd", "Management")])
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
            
        case TabIndex.communityContactData.rawValue :
            if communityContactDataViewController == nil {
                communityContactDataViewController = self.storyboard?.instantiateViewController(withIdentifier: "CommunityContactDataViewController") as? CommunityContactDataViewController
                
            }
            vc = communityContactDataViewController
            
        case TabIndex.boardContactData.rawValue :
            if boardContactDataViewController == nil {
                boardContactDataViewController = self.storyboard?.instantiateViewController(withIdentifier: "BoardContactDataViewController") as? BoardContactDataViewController
            }
            vc = boardContactDataViewController
            
        default:
            return nil
        }
        
        return vc
    }

}
