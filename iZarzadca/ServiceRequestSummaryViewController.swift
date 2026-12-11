//
//  ServiceRequestSummaryViewController.swift
//  iZarzadca
//
//  Created by Borowko, Lukasz on 07.07.2016.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import UIKit

class ServiceRequestSummaryViewController: UIViewController {

    @IBOutlet private weak var rightMenuButton: UIBarButtonItem!
    @IBOutlet private weak var issueDescriptionLabel: UILabel!
    @IBOutlet private weak var serviceTimeLabel: UILabel!
    @IBOutlet private weak var serviceGroupLabel: UILabel!
    @IBOutlet private weak var serviceLabel: UILabel!
    @IBOutlet private weak var serviceProviderLabel: UILabel!
    @IBOutlet private weak var imageView1: UIImageView!
    @IBOutlet private weak var imageView2: UIImageView!
    @IBOutlet private weak var imageView3: UIImageView!
    @IBOutlet private weak var myOrdersButton: UIButton! {
        didSet { myOrdersButton.layer.cornerRadius = Constants.DefaultCornerRadius
        }
    }
    
    var issueDescription:String?
    var serviceTime:String?
    var serviceName:String?
    var serviceGroupName:String?
    var imageViews:ArraySlice<UIImageView>?
    var serviceProvidersNames:String?
    

    @IBAction private func orderService(_ sender: UIButton) {
        _ = navigationController?.popViewController(animated: true)
    }
    
    @IBAction private func myOrders(_ sender: UIButton) {
        _ = navigationController?.popToRootViewController(animated: false)
        tabBarController?.selectedIndex = 1
    }
    
    @IBAction private func displayPhoto1(_ sender:UITapGestureRecognizer){
        if imageView1.image != nil {
            self.performSegue(withIdentifier: SegueIdentifier.AttachedServiceImage.rawValue, sender: imageView1)
        }
    }
    
    @IBAction private func displayPhoto2(_ sender:UITapGestureRecognizer){
        if imageView2.image != nil {
            self.performSegue(withIdentifier: SegueIdentifier.AttachedServiceImage.rawValue, sender: imageView2)
        }
    }
    
    @IBAction private func displayPhoto3(_ sender:UITapGestureRecognizer){
        if imageView3.image != nil {
            self.performSegue(withIdentifier: SegueIdentifier.AttachedServiceImage.rawValue, sender: imageView3)
        }
    }

    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ServiceTheme.androidInputBg
        ServiceTheme.styleAndroidGradientButton(myOrdersButton)
        issueDescriptionLabel?.font = ServiceTheme.regularFont(14)
        issueDescriptionLabel?.textColor = ServiceTheme.androidText1
        serviceTimeLabel?.font = ServiceTheme.mediumFont(13)
        serviceTimeLabel?.textColor = ServiceTheme.androidText1
        serviceLabel?.font = ServiceTheme.mediumFont(14)
        serviceLabel?.textColor = ServiceTheme.androidText1
        serviceGroupLabel?.font = ServiceTheme.mediumFont(14)
        serviceGroupLabel?.textColor = ServiceTheme.androidText1
        serviceProviderLabel?.font = ServiceTheme.semiboldFont(14)
        serviceProviderLabel?.textColor = ServiceTheme.androidMain

        Helper.AssignRevealMenuButton(self, menuButton: rightMenuButton, buttonBlueColor: true)
        
        issueDescriptionLabel.text = issueDescription
        serviceTimeLabel.text = serviceTime
        serviceLabel.text = (serviceLabel.text ?? "") + (serviceName ?? "")
        serviceGroupLabel.text = (serviceGroupLabel.text ?? "") + (serviceGroupName ?? "")
        serviceProviderLabel.text = serviceProvidersNames
        
        let photos:[UIImageView] = [imageView1, imageView2, imageView3]
        
        if let imgViews = imageViews {
            for i in 0..<imgViews.count {
                photos[i].image = imgViews[i].image
                photos[i].layer.cornerRadius = 10
                photos[i].clipsToBounds = true
            }
        }
        
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if let btn = myOrdersButton {
            ServiceTheme.refreshAndroidGradientFrame(btn)
        }
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)

        //hides back button
        let backButton = UIBarButtonItem(title: "", style: UIBarButtonItemStyle.plain, target: navigationController, action: nil)
        navigationItem.leftBarButtonItem = backButton
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let identifier = segue.identifier {
            
            switch identifier {
            case SegueIdentifier.AttachedServiceImage.rawValue:
                if let imagevc = segue.destination as? ImageViewController {
                    if let imageView = sender as? UIImageView {
                        imagevc.image = imageView.image
                    }
                }
            default:
                break
            }
        }
    }
    
    
    deinit {
        print("deinit - ServiceRequestSummaryViewController")
    }
}
