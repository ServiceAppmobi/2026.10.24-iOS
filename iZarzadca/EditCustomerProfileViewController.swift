//
//  EditCustomerProfileViewController.swift
//  iZarzadca
//
//  Created by Lukasz Borowko on 21/11/16.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import Foundation
import DropDown
import Alamofire
import SwiftyJSON
import KeychainSwift

enum EditCustomerProfileReason {
    case userAction
    case missingAddress
}

class EditCustomerProfileViewController: UIViewController {
    var userData:User?
    var accountTypes = [String:String]()
    var reason = EditCustomerProfileReason.userAction
    
    let dropDown = DropDown()
    
    @IBOutlet fileprivate weak var nameField: UITextField!
    @IBOutlet fileprivate weak var surnameField: UITextField!
    @IBOutlet fileprivate weak var phoneNumberField: UITextField!
    @IBOutlet fileprivate weak var emailField: UITextField!
    @IBOutlet fileprivate weak var postalCodeField: UITextField!
    @IBOutlet fileprivate weak var cityField: UITextField!
    @IBOutlet fileprivate weak var streetField: UITextField!
    @IBOutlet fileprivate weak var flatNumberField: UITextField!     
    @IBOutlet private weak var userTypeButton: UIButton! {
        didSet {
            userTypeButton.layer.cornerRadius = Constants.DefaultCornerRadius
        }
    }
    @IBOutlet private weak var reasonLabel: UILabel!
    
    @IBOutlet private weak var saveUserDataButton: UIButton! { didSet {
        saveUserDataButton.layer.cornerRadius = Constants.DefaultCornerRadius } }

    @IBAction private func saveUserData(_ sender: UIButton) {
        updateCustomer()
    }
    
    @IBAction private func showOrDismiss(_ sender: AnyObject) {
        if dropDown.isHidden {
            dropDown.show()
        } else {
            dropDown.hide()
        }
    }
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
      
        NotificationCenter.default.addObserver(self, selector: #selector(loadAccountTypes), name: UIApplication.willEnterForegroundNotification, object: nil)
        
        reasonLabel.text = ""
        if reason == .missingAddress {
            reasonLabel.text = NSLocalizedString("Aby zamówić usługę, musisz podać swoje dane adresowe", comment: "")
            userTypeButton.isHidden = true
        }
        
        let background = UIImage(named: "frmlDROP_DOWN")
        
        var imageView : UIImageView!
        imageView = UIImageView(frame: view.bounds)
        imageView.contentMode =  UIViewContentMode.scaleAspectFill
        imageView.clipsToBounds = true
        imageView.image = background
        imageView.center = view.center
        userTypeButton.setBackgroundImage(background, for: .normal)
        
        dropDown.selectionAction = { [unowned self] (index, item) in
            self.userTypeButton.setTitle(item, for: .normal)
            
            if let userTypeId = self.accountTypes[item], AccountType.ServiceProvider == AccountType(rawValue:userTypeId)  {
                self.performSegue(withIdentifier: SegueIdentifier.EditServiceProviderProfile.rawValue, sender: nil)
            }
            
            //TODO - przypisac do zmiennej - typ uzytkownika
        }
        
        dropDown.anchorView = userTypeButton
        
        fillFormWith(data: userData)
        loadAccountTypes()
        hideKeyboardWhenTappedAround()
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        
        if let identifier = segue.identifier, identifier == SegueIdentifier.EditServiceProviderProfile.rawValue {
            if let espp =  segue.destination as? EditServiceProviderProfileViewController {
                
                espp.userData = userData
            }
        }
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        view.backgroundColor = ServiceTheme.androidInputBg
        navigationItem.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: self, action: #selector(self.goBackToPreviousController(_:)))
        
        if reason == .missingAddress {
            navigationItem.leftBarButtonItem?.isEnabled = false
            navigationItem.leftBarButtonItem?.tintColor = UIColor.clear
        }
    }
    
    func fillFormWith(data:User?) {
        if let user = data {
            nameField.text = user.name
            surnameField.text = user.lastname
            emailField.text = user.email
            phoneNumberField.text = user.phone
            streetField.text = user.street
            flatNumberField.text = user.number
            postalCodeField.text = user.postalCode
            cityField.text = user.city
        }
    }

    @objc func loadAccountTypes() {
        
        if let url = IZURL.getAccountTypeEndpoint {
            LoadingView.cover()
            
            AlamofireSessionManager.sharedInstance.request(url, method: .get, encoding: JSONEncoding.default)
                .responseJSON { response in
                    LoadingView.hide()
                    
                    guard response.result.isSuccess else {
                        let alert = Helper.standardAlert(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage)
                        self.present(alert, animated: true, completion: nil)
                        return
                    }
                    
                    if let statusCode = response.response?.statusCode {
                        if let httpCode = HTTPStatusCode(rawValue: statusCode) {
                            switch httpCode {
                            case .ok:
                                
                                if let data = response.result.value, let jsonResponse = JSON(data).array {
                                    
                                    for serviceType in jsonResponse {
                                        self.accountTypes[serviceType["name"].stringValue] = serviceType["id"].stringValue
                                    }
                                    
                                    self.dropDown.dataSource = Array(self.accountTypes.keys)
                                    let accountName = self.accountTypes.filter { $1 == self.userData?.accountType }.map{ $0.0 }.first ?? self.userData?.accountName ?? ""
                                    self.userTypeButton.setTitle(accountName, for: .normal)
                                }
                                
                                
                                
                            case .badRequest:
                                
                                if let data = response.result.value {
                                    
                                    let jsonResponse = JSON(data)
                                    
                                    if let errorMessage = jsonResponse["message"].string {
                                        let alert = Helper.standardAlert(errorMessage)
                                        
                                        self.present(alert, animated: true, completion: nil)
                                    }
                                    
                                }
                                
                            default:
                                break;
                                
                                
                                
                            }
                        }
                    } else {
                        
                        if let data = response.result.value {
                            
                            let jsonResponse = JSON(data)
                            
                            if let errorMessage = jsonResponse["message"].string {
                                let alert = Helper.standardAlert(errorMessage)
                                
                                self.present(alert, animated: true, completion: nil)
                            }
                            
                        }
                    }
            }
        }
    }
    
    func updateCustomer() {
        if let url = IZURL.updateUserDataEndpoint, let token = Helper.getToken() {

            let name = Helper.trim(nameField.text)
            let surname = Helper.trim(surnameField.text)
            let phoneNumber = Helper.trim(phoneNumberField.text)
            let email = Helper.trim(emailField.text)
            let streetName = Helper.trim(streetField.text)
            let postalCode = Helper.trim(postalCodeField.text)
            let cityName = Helper.trim(cityField.text)
            let flatNumber = Helper.trim(flatNumberField.text)
            let userTypeName = userTypeButton.titleLabel?.text ?? ""
            
            let result = Validator.validateUser(name: name, surname: surname, phoneNumber:phoneNumber, email: email, streetName: streetName, postalCode: postalCode, cityName: cityName, flatNumber: flatNumber, accountTypes: accountTypes, userTypeName: userTypeName)
            
            if let message = result {
                let alert = Helper.standardAlert(message)
                self.present(alert, animated: true, completion: nil)
            } else {
                
                guard let userTypeId = accountTypes[userTypeName], let userType = AccountType(rawValue:userTypeId) else {
                    return
                }
                
                
                let headers = ["Authorization" : token, "Content-Type" : ContentType.json]
                let parameters = ["phone" : phoneNumber, "name" :name, "lastname" : surname, "street" : streetName, "number" : flatNumber, "postalCode" : postalCode, "city" : cityName, "email" : email, "accountType" : userType.rawValue]//, "countryId":countryId]
            
                LoadingView.cover()
            
                AlamofireSessionManager.sharedInstance.request(url, method: .post, parameters: parameters, encoding: JSONEncoding.default, headers:headers)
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
                                    
                                    if self.reason == .missingAddress {
                                        if !streetName.isEmpty && !flatNumber.isEmpty && !postalCode.isEmpty && !cityName.isEmpty {
                                            self.navigationController?.popViewController(animated: false)
                                        }
                                    }
                                    let alert = Helper.standardAlert(NSLocalizedString("Zapisano zmiany", comment: ""))
                                    self.navigationController?.present(alert, animated: true, completion: nil)
                                    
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
                        }
                        LoadingView.hide()
                }
            }
        }
    }
    
    deinit {
        print("deinit - EditCustomerProfileViewController")
    }
}

extension EditCustomerProfileViewController : UITextFieldDelegate {

    //NIP
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        
        if string.isEmpty { //Delete any cases
            if range.length > 1 {
                //Delete whole word
                return true
            }
            else if range.length == 1 {
                //Delete single letter
                return true
            }
        }
        
        if let text = textField.text {
            
            switch textField {
                
            case nameField:
                return text.count <= Constants.MaxUsernameLength
                
            case surnameField:
                return text.count <= Constants.MaxSurnameLength
                
            case phoneNumberField:
                return text.count <= Constants.MaxPhoneNumberLength
                
            case emailField:
                return text.count <= Constants.MaxEmailAddressLength
                
            case streetField:
                return text.count <= Constants.MaxStreetNameLength
                
            case flatNumberField:
                return text.count <= Constants.MaxAddressNumberLength
                
            case postalCodeField:
                return text.count <= Constants.MaxPostalCodeLength
                
            case cityField:
                return text.count <= Constants.MaxCityNameLength
                
            default:
                print(text)
            }
            
        } else { return false }
        
        return true
    }
}
