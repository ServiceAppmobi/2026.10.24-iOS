//
//  FinanceViewController.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 10.04.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//

import UIKit

class InformationViewController: UIViewController {
    
    var currentViewController: UIViewController?
    enum TabIndex : Int {
        case failureData
        case anouncementData
    }
    var failureDataViewController : FailureDataViewController?;
    var anouncementDataViewController : AnouncementDataViewController?;
    
    @IBOutlet weak var rightMenuButton: UIBarButtonItem!
    @IBOutlet weak var contentView: UIView!
    
    @IBOutlet weak var informationSegmentsControl: UISegmentedControl!{
        didSet {
            var attributes: [AnyHashable: Any] = [NSForegroundColorAttributeName : UIColor.white]
            var attributesSelected: [AnyHashable: Any] = [NSForegroundColorAttributeName : UIColor.white]
            
            if let font = UIFont(name: Constants.DefaultSemiBoldFont, size : Constants.defaultSegmentFontSize) {
                attributes[NSFontAttributeName] = font
                attributesSelected[NSFontAttributeName] = font
            }
            
            informationSegmentsControl.setTitleTextAttributes(attributes, for: .normal)
            informationSegmentsControl.setTitleTextAttributes(attributesSelected, for: .selected)
            
            informationSegmentsControl.backgroundColor = Constants.BrandColor
            informationSegmentsControl.tintColor = Constants.SelectedBrandColor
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
        informationSegmentsControl.selectedSegmentIndex = TabIndex.failureData.rawValue
        displayCurrentTab(TabIndex.failureData.rawValue)
        
        Helper.AssignRevealMenuButton(self, menuButton: rightMenuButton, buttonBlueColor: true)
        DKPillTabs.replacing(informationSegmentsControl, fallbackTitles: [DK.tr("Awarie", "Reports"), DK.tr("Ogłoszenia", "Announcements")])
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
            
        case TabIndex.failureData.rawValue :
            if failureDataViewController == nil {
                failureDataViewController = self.storyboard?.instantiateViewController(withIdentifier: "FailureDataViewController") as? FailureDataViewController
                
            }
            vc = failureDataViewController
            
        case TabIndex.anouncementData.rawValue :
            if anouncementDataViewController == nil {
                anouncementDataViewController = self.storyboard?.instantiateViewController(withIdentifier: "AnouncementDataViewController") as? AnouncementDataViewController
            }
            vc = anouncementDataViewController
            
        default:
            return nil
        }
        
        return vc
    }
    
}
