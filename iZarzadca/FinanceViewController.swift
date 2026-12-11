//
//  FinanceViewController.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 10.04.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//

import UIKit

class FinanceViewController: UIViewController {

    var currentViewController: UIViewController?
    enum TabIndex : Int {
        case bilanceData
        case paymentData
    }
    var bilanceDataViewController : BilanceDataViewController?;
    var paymentDataViewController : PaymentDataViewController?;
    
    @IBOutlet weak var rightMenuButton: UIBarButtonItem!
    @IBOutlet weak var contentView: UIView!
    
    @IBOutlet weak var financeSegmentsControl: UISegmentedControl!{
        didSet {
            var attributes: [AnyHashable: Any] = [NSForegroundColorAttributeName : UIColor.white]
            var attributesSelected: [AnyHashable: Any] = [NSForegroundColorAttributeName : UIColor.white]
            
            if let font = UIFont(name: Constants.DefaultSemiBoldFont, size : Constants.defaultSegmentFontSize) {
                attributes[NSFontAttributeName] = font
                attributesSelected[NSFontAttributeName] = font
            }
            
            financeSegmentsControl.setTitleTextAttributes(attributes, for: .normal)
            financeSegmentsControl.setTitleTextAttributes(attributesSelected, for: .selected)
            
            financeSegmentsControl.backgroundColor = Constants.BrandColor
            financeSegmentsControl.tintColor = Constants.SelectedBrandColor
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
        financeSegmentsControl.selectedSegmentIndex = TabIndex.bilanceData.rawValue
        displayCurrentTab(TabIndex.bilanceData.rawValue)
        
        Helper.AssignRevealMenuButton(self, menuButton: rightMenuButton, buttonBlueColor: true)
        DKPillTabs.replacing(financeSegmentsControl, fallbackTitles: [DK.tr("Saldo", "Balance"), DK.tr("Wpłaty", "Payments")])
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
            
        case TabIndex.bilanceData.rawValue :
            if bilanceDataViewController == nil {
                bilanceDataViewController = self.storyboard?.instantiateViewController(withIdentifier: "BilanceDataViewController") as? BilanceDataViewController
                
            }
            vc = bilanceDataViewController
            
        case TabIndex.paymentData.rawValue :
            if paymentDataViewController == nil {
                paymentDataViewController = self.storyboard?.instantiateViewController(withIdentifier: "PaymentDataViewController") as? PaymentDataViewController
            }
            vc = paymentDataViewController
            
        default:
            return nil
        }
        
        return vc
    }

}
