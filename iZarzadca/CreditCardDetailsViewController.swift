//
//  CreditCardDetailsViewController.swift
//  iZarzadca
//
//  Created by Lukasz Borowko on 28/11/16.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import UIKit
import KeychainSwift
import Alamofire
import SwiftyJSON

class CreditCardDetailsViewController: UIViewController {

    @IBOutlet private weak var cardNumberLabel: UILabel!
    @IBOutlet private weak var expirationDateLabel: UILabel!
    var creditCard: CreditCard?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        cardNumberLabel.text = creditCard?.number
        expirationDateLabel.text = creditCard?.expirationDate
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        view.backgroundColor = ServiceTheme.androidInputBg
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        navigationItem.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: self, action: #selector(self.goBackToPreviousController(_:)))
    }

    @IBAction private func deleteCreditCard(_ sender: UIButton) {
        
        if let token = Helper.getToken(), let url = IZURL.creditCardEndPoint {
            
            let headers:HTTPHeaders = ["Content-Type" : ContentType.json, "Authorization" : token]
            
            LoadingView.cover()
            
            AlamofireSessionManager.sharedInstance.request(url, method: .delete, encoding: JSONEncoding.default, headers:headers)
                .responseJSON { response in
                    
                guard response.result.isSuccess else {
                    let alert = Helper.standardAlert(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage)
                    
                    self.present(alert, animated: true, completion: nil)
                    
                    LoadingView.hide()
                    return
                }
                
                if let statusCode = response.response?.statusCode {
                    if let httpCode = HTTPStatusCode(rawValue: statusCode) {
                        switch httpCode {
                        case .noContent, .ok:
                            
                            let action = UIAlertAction(title: "OK", style: .default) { [weak weakSelf = self] (_: UIAlertAction!) in
                                _ = weakSelf?.navigationController?.popViewController(animated: true)
                            }
                            
                            let alert = UIAlertController(title: NSLocalizedString("Komunikat", comment: ""), message: NSLocalizedString("Karta została usunięta", comment: ""), preferredStyle: .alert)
                            
                            alert.addAction(action)
                            self.present(alert, animated: true, completion: nil)
                            LoadingView.hide()
                        case .badRequest :
                            if let data = response.result.value {
                                
                                let jsonResponse = JSON(data)
                                
                                if let errorMessage = jsonResponse["message"].string {
                                    let alert = Helper.standardAlert(errorMessage)
                                    
                                    self.present(alert, animated: true, completion: nil)
                                }
                            }
                            LoadingView.hide()
                        case .unAuthorized :
                            
                            let errorMessage = WSErrorDict[HTTPStatusCode.unAuthorized.rawValue] ?? ""
                            
                            let action = UIAlertAction(title: "OK", style: .default) { [weak weakSelf = self] (_: UIAlertAction!) in
                                
                                Helper.removeTokenInfo()
                                
                                weakSelf?.presentingViewController?.dismiss(animated: true, completion: nil)
                                
                                _ = weakSelf?.navigationController?.popToRootViewController(animated: true)
                            }
                            
                            let alert = UIAlertController(title: NSLocalizedString("Komunikat", comment: ""), message: errorMessage, preferredStyle: .alert)
                            
                            alert.addAction(action)
                            
                            self.present(alert, animated: true, completion: nil)
                            
                        default:
                            LoadingView.hide()
                            break
                        }
                    } else {
                        LoadingView.hide()
                    }
                } else {
                    LoadingView.hide()
                }
            }
        }
    }
    
    deinit {
        print("CreditCardDetailsViewController")
    }
    
}
