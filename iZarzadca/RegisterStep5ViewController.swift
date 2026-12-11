//
//  RegisterStep5ViewController.swift
//  iZarzadca
//
//  Created by Borowko, Lukasz on 22.03.2016.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import UIKit
import DropDown
import Alamofire
import SwiftyJSON
import KeychainSwift
import CoreLocation

class RegisterStep5ViewController: UIViewController {

    var phoneNumber:String = ""
    var login: String = ""
    var password: String = ""
    var activatingCode: String = ""
    let dropDown = DropDown()
    
    var name: String = ""
    var surname:String = ""
    var email:String = ""
    var streetName:String = ""
    var postalCode:String = ""
    var cityName:String = ""
    var flatNumber:String = ""
    var token:String = ""
    
    var accountTypes = [String:String]()
    private var userType: AccountType? {
        didSet {
            hideAddreesIfNeeded()
            displayLocationAddressIfNeeded()
        }
    }
    fileprivate var locationAddress: Address?
    
    // Used to start getting the users location
    let locationManager = CLLocationManager()
    fileprivate var location: CLLocation?
    
    @IBOutlet fileprivate weak var address1StackView: UIStackView!
    @IBOutlet fileprivate weak var address2StackView: UIStackView!
    @IBOutlet fileprivate weak var nameField: UITextField!
    @IBOutlet fileprivate weak var surnameField: UITextField!
    @IBOutlet fileprivate weak var emailField: UITextField!
    @IBOutlet fileprivate weak var postalCodeField: UITextField!
    @IBOutlet fileprivate weak var cityField: UITextField!
    @IBOutlet fileprivate weak var streetField: UITextField!
    @IBOutlet fileprivate weak var flatNumberField: UITextField!
    @IBOutlet fileprivate weak var userTypeButton: UIButton! {
        didSet {
            userTypeButton.layer.cornerRadius = Constants.DefaultCornerRadius
        }
    }
    
    @IBOutlet fileprivate weak var saveUserDataButton: UIButton! {
        didSet {
            saveUserDataButton.layer.cornerRadius = Constants.DefaultCornerRadius
        }
    }
    
    @IBAction private func saveUserData(_ sender: UIButton) {
        
        name = Helper.trim(nameField.text)
        surname = Helper.trim(surnameField.text)
        email = Helper.trim(emailField.text)
        streetName = Helper.trim(streetField.text)
        postalCode = Helper.trim(postalCodeField.text)
        cityName = Helper.trim(cityField.text)
        flatNumber = Helper.trim(flatNumberField.text)
        let userTypeName = userTypeButton.titleLabel?.text ?? ""
        
        
        let result = Validator.validateUser(name: name, surname: surname, phoneNumber:phoneNumber, email: email, streetName: streetName, postalCode: postalCode, cityName: cityName, flatNumber: flatNumber, accountTypes: accountTypes, userTypeName: userTypeName)
        
        if let message = result {
            let alert = Helper.standardAlert(message)
            self.present(alert, animated: true, completion: nil)
        } else {
            
            guard let userType = userType else {
                return
            }
            
            if (userType == AccountType.Customer) {
            
                if let registerCustomerUrl = IZURL.registerCustomerEndpoint {
                    
                    LoadingView.cover()

                    var registerCustomerParameters:Parameters = ["phone" : phoneNumber, "password" : password, "code" : activatingCode, "login" : login, "name" :name, "surname" : surname, "street" : streetName, "number" : flatNumber, "postalCode" : postalCode, "city" : cityName, "email" : email, "accountType" : userType.rawValue]
                    
                    if let providedLocation = location {
                        registerCustomerParameters["lat"] = providedLocation.coordinate.latitude
                        registerCustomerParameters["lng"] = providedLocation.coordinate.longitude
                    }
                    
                    let registerCustomerHeaders:HTTPHeaders = ["Content-Type" : ContentType.json]
                    
                    AlamofireSessionManager.sharedInstance.request(registerCustomerUrl, method: .post, parameters: registerCustomerParameters, encoding: JSONEncoding.default, headers:registerCustomerHeaders)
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
                                case .ok:
                                    
                                    if let data = response.result.value {
                                        let jsonResponse = JSON(data)
                                        let access_token = jsonResponse["access_token"].stringValue
                                        Helper.saveToken(access_token)
                                    }
                                            
                                    Helper.saveAccountTypeId(userType.rawValue)
                                    
                                    let message = NSLocalizedString("Użytkownik został zarejestrowany", comment: "")
                                    let title = NSLocalizedString("Komunikat", comment: "")
                                    let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
                                    let action = UIAlertAction(title: "OK", style: .default, handler:
                                        {(alert: UIAlertAction!) in

                                        LoadingView.hide()
                                        self.performSegue(withIdentifier: SegueIdentifier.RecommendApp.rawValue, sender: self)
                                        }
                                    )
                                    
                                    alert.addAction(action)
                                    self.present(alert, animated: true, completion: nil)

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
                        }
                        LoadingView.hide()
                    }
                }
            
                //company
            } else if case .ServiceProvider = userType {
                LoadingView.hide()
                self.performSegue(withIdentifier: SegueIdentifier.RegisterStep6.rawValue, sender: self)
            }
        }
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        NotificationCenter.default.addObserver(self, selector: #selector(loadAccountTypes), name: UIApplication.willEnterForegroundNotification, object: nil)
        
        hideKeyboardWhenTappedAround()
        
        let background = UIImage(named: "frmlDROP_DOWN")
        
        var imageView : UIImageView!
        imageView = UIImageView(frame: view.bounds)
        imageView.contentMode =  UIViewContentMode.scaleAspectFill
        imageView.clipsToBounds = true
        imageView.image = background
        imageView.center = view.center
        userTypeButton.setBackgroundImage(background, for: .normal)
        
        
        
        dropDown.selectionAction = { [unowned self] (index, userTypeName) in
            self.userTypeButton.setTitle(userTypeName, for: .normal)
            
            if let userTypeId = self.accountTypes[userTypeName] {
                self.userType = AccountType(rawValue: userTypeId)
            }
        }
        
        dropDown.anchorView = userTypeButton
        
        determineMyCurrentLocation()
        hideAddreesIfNeeded()
    }

    func determineMyCurrentLocation() {
        
        // For use in foreground
        self.locationManager.requestWhenInUseAuthorization()
        
        if CLLocationManager.locationServicesEnabled() {
            self.locationManager.delegate = self
            self.locationManager.desiredAccuracy = kCLLocationAccuracyBest
            self.locationManager.startUpdatingLocation()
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
        navigationItem.title = NSLocalizedString("Rejestracja użytkownika", comment: "Tytul okienka do rejestracji użytkownika. Krok 5")
        navigationItem.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: self, action: #selector(self.goBackToPreviousController(_:)))
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)

        loadAccountTypes()
    }

    private func hideAddreesIfNeeded() {
        address1StackView.isHidden = shouldHideAddress()
        address2StackView.isHidden = shouldHideAddress()
    }
    
    private func shouldHideAddress() -> Bool {
        guard let userType = userType else {
            return true
        }
        
        switch userType {
        case .Customer:
            return true
        case .ServiceProvider:
            return false
        }
    }
    
    
    fileprivate func displayLocationAddressIfNeeded() {
        guard let address = locationAddress, userType == .ServiceProvider else {
            return
        }
        changeIfEmpty(field: streetField, value: address.street)
        changeIfEmpty(field: flatNumberField, value: address.number)
        changeIfEmpty(field: postalCodeField, value: address.postalCode)
        changeIfEmpty(field: cityField, value: address.city)
    }
    
    private func changeIfEmpty(field: UITextField, value: String?) {
        if (field.text?.isEmpty ?? true) == true {
            field.text = value
        }
    }
    
    // MARK: - Navigation

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let identifier = segue.identifier , identifier == SegueIdentifier.RegisterStep6.rawValue {
            if let rs6vc = segue.destination as? RegisterStep6ViewController {

                rs6vc.phoneNumber = phoneNumber
                rs6vc.login = login
                rs6vc.password = password
                rs6vc.activatingCode = activatingCode
                rs6vc.name = name
                rs6vc.surname = surname
                rs6vc.email = email
                rs6vc.streetName = streetName
                rs6vc.postalCode = postalCode
                rs6vc.cityName = cityName
                rs6vc.officeNumber = flatNumber
                rs6vc.activatingCode = activatingCode
                
            }
        }
    }
    
    @objc func loadAccountTypes() {

        if let url = IZURL.getAccountTypeEndpoint {
            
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
                            case .ok:
                                
                                if let data = response.result.value, let jsonResponse = JSON(data).array {
                                    
                                    for serviceType in jsonResponse {
                                        self.accountTypes[serviceType["name"].stringValue] = serviceType["id"].stringValue
                                    }
                                    
                                    self.dropDown.dataSource = Array(self.accountTypes.keys)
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
            
            //self.saveUserDataButton.isEnabled = true
            LoadingView.hide()
        }
    }
    
    deinit {
        print("deinit - RegisterStep5ViewController")
    }

}

extension RegisterStep5ViewController : UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        
        return true
    }
    //NIP
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        
        if string.isEmpty { //Delete any cases
            if range.length > 1 {
                //Delete whole word
                return true
            }
            else if range.length == 1{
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

extension RegisterStep5ViewController: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let userLocation:CLLocation = locations[0] as CLLocation
        location = userLocation
        
        manager.stopUpdatingLocation()
        CLGeocoder().reverseGeocodeLocation(userLocation, completionHandler: {(placemarks, error) in
            if let placemark = placemarks?.first {
                self.locationAddress = Address(from: placemark)
                self.displayLocationAddressIfNeeded()
            }
        })
        
        print("user latitude = \(userLocation.coordinate.latitude)")
        print("user longitude = \(userLocation.coordinate.longitude)")
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error)
    {
        print("Error \(error)")
    }
    
}
