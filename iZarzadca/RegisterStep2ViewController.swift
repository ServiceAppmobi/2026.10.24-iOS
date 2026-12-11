//
//  RegisterStep1ViewController.swift
//  iZarzadca
//
//  Created by Borowko, Lukasz on 14.03.2016.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import UIKit
import DropDown
import Alamofire
import SwiftyJSON


class RegisterStep2ViewController: UIViewController {
    
    var wholePhoneNumber: String = ""
    var phoneNumber: String = ""
    var countryPhonePrefixes = [String:[String]]()
    var login: String = ""
    var chosenCountry : String = ""
    let dropDown = DropDown()
    
    @IBOutlet private weak var headerLabel: UILabel!
    @IBOutlet private weak var chooseCountryButton: UIButton! {
        didSet {
            chooseCountryButton.titleLabel?.textAlignment = .center
            chooseCountryButton.layer.cornerRadius = Constants.DefaultCornerRadius
        }
    }
    
    @IBOutlet private weak var getActivationCodeButton: UIButton! {
        didSet { getActivationCodeButton.layer.cornerRadius = Constants.DefaultCornerRadius }
    }
    @IBOutlet private weak var prefixLabel: UILabel!
    
    @IBOutlet private weak var phoneNumberField: UITextField! {
        didSet {
            phoneNumberField.isEnabled = false
        }
    }
    
    @IBAction func getActivationCode(_ sender: UIButton) {
        
        guard let prefix = prefixLabel.text else { return }
        
        phoneNumber = Helper.trim(phoneNumberField.text)
        
        print(String(format: "%@%@", arguments: [prefix, phoneNumber]))
        
        if let result = Validator.validate(phoneNumber:phoneNumber)  {
            let alert = Helper.standardAlert(result)
            
            self.present(alert, animated: true, completion: nil)
            
            return
        }

        wholePhoneNumber = String(format: "%@%@", arguments: [prefix, phoneNumber])
        print(Helper.countryCode)
        
        if let url = IZURL.accountVerificationSMSEndpoint {
            
            LoadingView.cover()
            
            let parameters = ["phone" : wholePhoneNumber]
            let headers = ["Content-Type" : ContentType.json]
            
            AlamofireSessionManager.sharedInstance.request(url, method: .post, parameters: parameters, encoding: JSONEncoding.default, headers: headers)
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
                    
                        self.performSegue(withIdentifier: SegueIdentifier.RegisterStep3.rawValue, sender: self)
                            
                            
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
                        LoadingView.hide()
                    }
                }
            }
        }
    }

    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        loadCountries()
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        NotificationCenter.default.addObserver(self, selector: #selector(loadCountries), name: UIApplication.willEnterForegroundNotification, object: nil)

        hideKeyboardWhenTappedAround()
        
        let background = UIImage(named: "frmlDROP_DOWN")
        var imageView : UIImageView!
        imageView = UIImageView(frame: view.bounds)
        imageView.contentMode =  UIViewContentMode.scaleAspectFill
        imageView.clipsToBounds = true
        imageView.image = background
        imageView.center = view.center
        chooseCountryButton.setBackgroundImage(background, for: .normal)
        
        dropDown.dataSource = Array(countryPhonePrefixes.keys)
        dropDown.selectionAction = { [unowned self] (index, item) in
            self.prefixLabel.text = self.countryPhonePrefixes[item]![1]
            self.chooseCountryButton.setTitle(item, for: .normal)
            self.chosenCountry = item
            self.phoneNumberField.isEnabled = true
        }
        
        dropDown.cancelAction = { [unowned self] in
            
            if self.chosenCountry != "" {
                self.chooseCountryButton.setTitle(self.chosenCountry, for: .normal)
            }
        }
        
        dropDown.anchorView = headerLabel
    }

    @objc func loadCountries() {
        
        if let url = IZURL.getCountriesEndpoint {

            LoadingView.cover()

            AlamofireSessionManager.sharedInstance.request(url, method: .get, encoding: JSONEncoding.default)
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
                        case .ok :
                            
                            if let data = response.result.value, let jsonResponse = JSON(data).array {
                                self.countryPhonePrefixes.removeAll()
                                var rows: [(display: String, name: String)] = []
                                for countries in jsonResponse {
                                    let name = countries["name"].stringValue
                                    let id = countries["id"].stringValue
                                    let areaCode = countries["areaCode"].stringValue
                                    let rawIso = countries["isoCode"].string ?? countries["countryCode"].string ?? countries["code"].string
                                    let display = CountryFlagHelper.displayTitle(name: name, areaCode: areaCode, explicitIso: rawIso)
                                    self.countryPhonePrefixes[display] = [id, areaCode]
                                    rows.append((display: display, name: name))
                                }
                                rows.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
                                self.dropDown.dataSource = rows.map { $0.display }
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

                        LoadingView.hide()
                        
                    }
                }
            }
        }
        
    }

    
    @IBAction func showOrDismiss(_ sender: AnyObject) {
        if dropDown.isHidden {
            dropDown.show()
        } else {
            dropDown.hide()
        }
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        view.backgroundColor = ServiceTheme.androidInputBg
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        navigationItem.title = NSLocalizedString("Rejestracja użytkownika", comment: "Tytul okienka do rejestracji użytkownika. Krok 2")
        navigationItem.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: self, action: #selector(self.goBackToPreviousController(_:)))
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let identifier = segue.identifier , identifier == SegueIdentifier.RegisterStep3.rawValue {
            if let rs3vc = segue.destination as? RegisterStep3ViewController {
                rs3vc.login = login
                rs3vc.phoneNumber = wholePhoneNumber
            }
        }
    }
    
    deinit {
        print("deinit - RegisterStep2ViewController")
    }
}

extension RegisterStep2ViewController : UITextFieldDelegate {
    func textField(_ textField: UITextField,
        shouldChangeCharactersIn range: NSRange,
        replacementString string: String) -> Bool {
        
        if let text = textField.text {
            let newCharacters = CharacterSet(charactersIn: string)
            return CharacterSet.decimalDigits.isSuperset(of: newCharacters) && text.characters.count <= Constants.MaxPhoneNumberLength
        } else {
            return false
        }
    }
    
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        
        return true
    }
}
