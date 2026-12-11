//
//  PromoteSendAmountViewController.swift
//  iZarzadca - ServiceApp v103
//  Flow: 4/5 - Send to amount customers (from 4 Mobile Screen - Send to amount customers.png)
//

import UIKit
import Alamofire
import SwiftyJSON
import KeychainSwift

class PromoteSendAmountViewController: UIViewController {
    
    var token: String?
    var serviceId: String?
    var potentialCount: Int = 0
    var selectedAmount: Int = 0
    
    @IBOutlet weak var slider: UISlider!
    @IBOutlet weak var amountLabel: UILabel!
    @IBOutlet weak var potentialLabel: UILabel!
    @IBOutlet weak var priceLabel: UILabel!
    @IBOutlet weak var nextButton: UIButton! {
        didSet {
            nextButton.layer.cornerRadius = Constants.DefaultCornerRadius
            nextButton.backgroundColor = Constants.BrandColor
        }
    }
    
    let pricePerCustomer: Double = 0.50 // €0.50 per customer - same as Android
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupSlider()
        updateLabels()
    }
    
    func setupSlider() {
        slider.minimumValue = 10
        slider.maximumValue = Float(potentialCount)
        slider.value = Float(min(100, potentialCount))
        slider.tintColor = Constants.BrandColor
        selectedAmount = Int(slider.value)
        
        potentialLabel.text = "\(potentialCount) \(NSLocalizedString("available", comment: ""))"
    }
    
    @IBAction func sliderChanged(_ sender: UISlider) {
        selectedAmount = Int(sender.value)
        updateLabels()
    }
    
    func updateLabels() {
        amountLabel.text = "\(selectedAmount) \(NSLocalizedString("customers", comment: ""))"
        let totalPrice = Double(selectedAmount) * pricePerCustomer
        priceLabel.text = String(format: "€%.2f", totalPrice)
    }
    
    @IBAction func nextTapped(_ sender: UIButton) {
        performSegue(withIdentifier: "PromotePayment", sender: self)
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "PromotePayment" {
            if let vc = segue.destination as? PromotePaymentViewController {
                vc.token = token
                vc.serviceId = serviceId
                vc.customerAmount = selectedAmount
                vc.totalPrice = Double(selectedAmount) * pricePerCustomer
            }
        }
    }
}
