//
//  PromoteMyServiceViewController.swift
//  iZarzadca - ServiceApp v103
//  NEW: Matches Android v103-final-promoteflow-updates-release.apk
//  Flow: 1/5 - Promote My Service (from ServicePropmotion Screens)
//

import UIKit
import Alamofire
import SwiftyJSON
import KeychainSwift
import GoogleMaps

class PromoteMyServiceViewController: UIViewController {
    
    var token: String?
    var user: User?
    
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var descriptionLabel: UILabel!
    @IBOutlet weak var promoteButton: UIButton! {
        didSet {
            promoteButton.layer.cornerRadius = Constants.DefaultCornerRadius
            promoteButton.backgroundColor = Constants.BrandColor
        }
    }
    @IBOutlet weak var distanceSettingsButton: UIButton!
    @IBOutlet weak var bannerImageView: UIImageView!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        loadUserData()
    }
    
    func setupUI() {
        titleLabel.text = NSLocalizedString("Promote My Service", comment: "")
        descriptionLabel.text = NSLocalizedString("Reach more customers by promoting your service to potential clients in your area. Choose your service, set your audience, and pay securely with Stripe.", comment: "")
        navigationItem.title = NSLocalizedString("Promote Service", comment: "")
        navigationController?.navigationBar.titleTextAttributes = [.foregroundColor: UIColor.white, .font: UIFont(name: Constants.DefaultFont, size: 16)!]
    }
    
    func loadUserData() {
        token = Helper.getToken()
        if let userData = Helper.getUserData() {
            user = (try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(userData)) as? User
        }
    }
    
    @IBAction func promoteTapped(_ sender: UIButton) {
        // Go to step 2: Choose Service
        performSegue(withIdentifier: "PromoteChooseService", sender: self)
    }
    
    @IBAction func distanceSettingsTapped(_ sender: UIButton) {
        // From screenshot: Mobile Screen - Service delivery distance settings
        performSegue(withIdentifier: "PromoteDistanceSettings", sender: self)
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "PromoteChooseService" {
            if let vc = segue.destination as? PromoteChooseServiceViewController {
                vc.token = token
                vc.user = user
            }
        }
    }
}
