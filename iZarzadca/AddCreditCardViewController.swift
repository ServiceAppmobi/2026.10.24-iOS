//
//  AddCreditCardViewController.swift
//  iZarzadca
//
//  Created by Lukasz Borowko on 15/11/16.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import UIKit
import KeychainSwift
import Alamofire
import SwiftyJSON

class AddCreditCardViewController: UIViewController {

    @IBOutlet fileprivate weak var creditCardTextField: UITextField!
    @IBOutlet fileprivate weak var expiredMonthTextField: UITextField!
    @IBOutlet fileprivate weak var expiredYearTextField: UITextField!
    @IBOutlet fileprivate weak var CVVTextField: UITextField!
    @IBOutlet fileprivate weak var nameTextField: UITextField!
    @IBOutlet fileprivate weak var lastnameTextField: UITextField!
    
    @IBAction private func saveCreditCard(_ sender: UIButton) {
        if let url = IZURL.creditCardEndPoint, let token = Helper.getToken() {
        
            let creditCard = Helper.trim(creditCardTextField.text)
            let expiredMonth = Helper.trim(expiredMonthTextField.text)
            let expiredYear = Helper.trim(expiredYearTextField.text)
            let cvv = Helper.trim(CVVTextField.text)
            let name = Helper.trim(nameTextField.text)
            let surname = Helper.trim(lastnameTextField.text)

            let result = Validator.validateCreditCard(number: creditCard, month: expiredMonth, year: expiredYear, cvv: cvv, name: name, surname: surname)
            
            let creditCardType = Helper.creditCardType(creditCard)
            
            
            if let message = result {
                let alert = Helper.standardAlert(message)
                self.present(alert, animated: true, completion: nil)
            } else {
                
                guard let cardType = creditCardType else {
                    return
                }
                
                let headers = ["Authorization" : token, "Content-Type" : ContentType.json]
                let parameters = ["name" : name + " " + surname, "number" : creditCard, "expMonth" : expiredMonth, "expYear" : expiredYear, "cvv" : cvv, "type" : cardType]
                
                print(parameters)
                
                LoadingView.cover()
                
                AlamofireSessionManager.sharedInstance.request(url, method: .post, parameters: parameters, encoding: JSONEncoding.default, headers:headers)
                    .responseJSON { response in
                        if let statusCode = response.response?.statusCode {
                            if let httpCode = HTTPStatusCode(rawValue: statusCode) {
                                switch httpCode {
                                case .noContent, .ok:
                                    
                                    let alert = Helper.standardAlert(NSLocalizedString("Karta kredytowa dodana", comment: ""))
                                    self.present(alert, animated: true, completion: nil)
                                    
                                case .badRequest:
                                    if let data = response.result.value {
                                        
                                        let jsonResponse = JSON(data)
                                        
                                        if let errorMessage = jsonResponse["message"].string {
                                            let alert = Helper.standardAlert(errorMessage)
                                            
                                            self.present(alert, animated: true, completion: nil)
                                        }
                                        
                                    }
                                case .unAuthorized:
                                    let errorMessage = WSErrorDict[HTTPStatusCode.unAuthorized.rawValue] ?? ""
                                    
                                    let action = UIAlertAction(title: "OK", style: .default) { [weak weakSelf = self] (_: UIAlertAction!) in
                                        
                                        Helper.removeTokenInfo()
                                        
                                        weakSelf?.presentingViewController?.dismiss(animated: true, completion: nil)
                                    }
                                    
                                    
                                    let alert = UIAlertController(title: NSLocalizedString("Komunikat", comment: ""), message: errorMessage, preferredStyle: .alert)
                                    
                                    alert.addAction(action)
                                    
                                    self.present(alert, animated: true, completion: nil)
                                    
                                    
                                default:
                                    break;
                                }
                                
                            }
                            LoadingView.hide()
                        }
                }
            }
        }
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        view.backgroundColor = ServiceTheme.androidInputBg
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        navigationItem.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: self, action: #selector(self.goBackToPreviousController(_:)))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()

        hideKeyboardWhenTappedAround()
        // Do any additional setup after loading the view.
    }
}

extension AddCreditCardViewController : UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        
        return true
    }
    
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        
        if (string.characters.count==0) { //Delete any cases
            if(range.length > 1){
                //Delete whole word
                return true
            }
            else if(range.length == 1){
                //Delete single letter
                return true
            }
        }
        
        if let text = textField.text {
            
            switch textField {
                
            case creditCardTextField:
                return text.characters.count < Constants.MaxCreditCardNumberLength
                
            case expiredYearTextField:
                return text.characters.count < Constants.MaxExpiredYearLength
                
            case expiredMonthTextField:
                return text.characters.count < Constants.MaxExpiredMonthLength
                
            case CVVTextField:
                return text.characters.count < Constants.MaxCVVLength
                
            case nameTextField:
                return text.characters.count < Constants.MaxUsernameLength
                
            case lastnameTextField:
                return text.characters.count < Constants.MaxSurnameLength
                
            default:
                print(text)
            }
            
        } else { return false }
        
        return true
    }
    
}
