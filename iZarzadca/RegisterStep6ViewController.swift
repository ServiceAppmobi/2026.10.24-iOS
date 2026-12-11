
//
//  RegisterStep6ViewController.swift
//  iZarzadca
//
//  Created by Borowko, Lukasz on 30.03.2016.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import UIKit
import DropDown
import Alamofire
import SwiftyJSON
import KeychainSwift
import KMPlaceholderTextView

class RegisterStep6ViewController: UIViewController {

    let serviceTypeDropDown = DropDown()
    let distanceDropDown = DropDown()
    
    var services = [Service]()
    var selectedServices = [Service]()
    
    var distances = [String:String]()
    
    var phoneNumber:String = ""
    var login: String = ""
    var password: String = ""
    var activatingCode: String = ""
    var name: String = ""
    var surname:String = ""
    var streetName:String = ""
    var postalCode:String = ""
    var cityName:String = ""
    var officeNumber:String = ""
    var companyName:String = ""
    var companyNIP:String = ""
    var email:String = ""
    var companyDesc:String = ""
    var token:String?
    
    @IBOutlet fileprivate weak var servicesTableView: UITableView!

    @IBOutlet fileprivate weak var companyNameField: UITextField! {
        didSet {
            companyNameField.text = "\(name) \(surname)"
        }
    }
    @IBOutlet fileprivate weak var streetNameField: UITextField! {
        didSet {
            streetNameField.text = streetName
        }
    }
    @IBOutlet fileprivate weak var officeNumberField: UITextField! {
        didSet {
            officeNumberField.text = officeNumber
        }
    }
    @IBOutlet fileprivate weak var companyPostalCodeField: UITextField! {
        didSet {
            companyPostalCodeField.text = postalCode
        }
    }
    @IBOutlet fileprivate weak var companyCityField: UITextField! {
        didSet {
            companyCityField.text = cityName
        }
    }
    @IBOutlet fileprivate weak var nipField: UITextField!
    
    @IBOutlet fileprivate weak var emailField: UITextField! {
        didSet {
            emailField.text = email
        }
    }
    
    @IBOutlet fileprivate weak var companyDescriptionTextView: KMPlaceholderTextView! {
        didSet {
            companyDescriptionTextView.layer.borderWidth = 1
            companyDescriptionTextView.layer.borderColor = UIColor.lightGray .cgColor
            
            companyDescriptionTextView.layer.cornerRadius = Constants.DefaultCornerRadius
            companyDescriptionTextView.placeholder = NSLocalizedString("Opis firmy", comment: "")
        }
    }
    
    @IBOutlet fileprivate weak var distanceButton: UIButton! {
        didSet {
            distanceButton.layer.cornerRadius = Constants.DefaultCornerRadius
            distanceButton.contentEdgeInsets = Constants.DefaultUIEdgeInsets
        }
    }
    
    @IBOutlet private weak var registerServiceProviderButton: UIButton! {
        didSet { registerServiceProviderButton.layer.cornerRadius = Constants.DefaultCornerRadius }
    }
    
    @IBAction private func registerServiceProvider(_ sender: AnyObject) {

        companyNIP = Helper.trim(nipField.text)
        
        email = Helper.trim(emailField.text)
        
        companyDesc = Helper.trim(companyDescriptionTextView.text)
        
        companyName = Helper.trim(companyNameField.text)
        
        streetName = Helper.trim(streetNameField.text)

        officeNumber = Helper.trim(officeNumberField.text)
        
        postalCode = Helper.trim(companyPostalCodeField.text)

        cityName = Helper.trim(companyCityField.text)
        
        //companyBusinessArea
        let companyBusinessArea = self.distanceButton.titleLabel?.text ?? ""
    
        let servicesIdsJSON = JSON(selectedServices.map{JSON(["serviceId":$0.id])})
        
        print(self.phoneNumber)
        print(self.password)
        print(self.activatingCode)
        print(Helper.countryCode)
        print(self.login)
        print(self.name)
        print(self.surname)
        print(self.streetName)
        print(self.officeNumberField)
        print(self.postalCode)
        print(self.cityName)
        print(self.companyName)
        print(self.companyNIP)
        print(self.email)
        //print(companyBusinessAreaId)
        
        let result = Validator.validateUser(name: name, surname: surname, phoneNumber: phoneNumber, email: email, streetName: streetName, postalCode: postalCode, cityName: cityName, flatNumber: officeNumber, companyDesc:companyDesc, companyName:companyName, companyBusinessArea: companyBusinessArea, distances:distances, services:selectedServices)
        
        guard let companyBusinessAreaId = distances[companyBusinessArea] else {
            return
        }
        
        if let message = result {
            let alert = Helper.standardAlert(message)
            self.present(alert, animated: true, completion: nil)
        } else {
        
            if let registerUrl = IZURL.registerServiceProviderEndpoint {
            
                LoadingView.cover()
                
                let parameters = ["Phone" : phoneNumber, "password" : password, "code" : activatingCode, "login" : login, "name" :name, "surname" : surname, "street" : streetName, "number" : officeNumber, "postalCode" : postalCode, "city" : cityName, "accountType" : AccountType.ServiceProvider.rawValue, "companyName" : companyName, "companyNIP" : companyNIP, "email" : email, "companyDesc" : companyDesc, "companyBusinessArea": companyBusinessAreaId, "providedServices" : servicesIdsJSON.object ]
                
                let headers = ["Content-Type" : ContentType.json, "countryCode" : Helper.countryCode]
                
                print(parameters)
                
                AlamofireSessionManager.sharedInstance.request(registerUrl, method: .post, parameters: parameters, encoding: JSONEncoding.default, headers: headers)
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
                            
                            Helper.saveAccountTypeId(AccountType.ServiceProvider.rawValue)
                                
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
        }
    }
    
    @objc func loadLists() {
        loadServices()
        loadDistances()
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        NotificationCenter.default.addObserver(self, selector: #selector(loadLists), name: UIApplication.willEnterForegroundNotification, object: nil)
        
        let background = UIImage(named: "frmlDROP_DOWN")
        
        var imageView : UIImageView!
        imageView = UIImageView(frame: view.bounds)
        imageView.contentMode =  UIViewContentMode.scaleAspectFill
        imageView.clipsToBounds = true
        imageView.image = background
        imageView.center = view.center

        distanceButton.setBackgroundImage(background, for: .normal)
        
        distanceDropDown.selectionAction = { [unowned self] (index, item) in
            self.distanceButton.setTitle(item, for: .normal)
        }
        distanceDropDown.anchorView = distanceButton
        
        servicesTableView.dataSource = self
        servicesTableView.delegate = self
        servicesTableView.rowHeight = 30

        loadDistances()
        loadServices()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        view.backgroundColor = ServiceTheme.androidInputBg
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        navigationItem.title = NSLocalizedString("Rejestracja użytkownika", comment: "Tytul okienka do rejestracji użytkownika. Krok 6")
        navigationItem.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: self, action: #selector(self.goBackToPreviousController(_:)))
    }
    
    @IBAction func showDistanceOrDismiss(_ sender: AnyObject) {
        if distanceDropDown.isHidden {
            distanceDropDown.show()
        } else {
            distanceDropDown.hide()
        }
    }
    
    func loadServices() {
        
        if let url = IZURL.getAllTypesServicesEndpoint {
        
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
                                print(serviceType.stringValue)
                                
                                self.services.append(Service(serviceType["serviceId"].stringValue, serviceType["name"].stringValue))
                                
                                
                            }
                            
                            self.services.sort { $0.name < $1.name }
                            
                            self.servicesTableView.reloadData()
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
                }
                LoadingView.hide()
            }
        }
    }
    
    func loadDistances() {
        
        //MARK: TODO - add culture to header
        if let url = IZURL.getDistanceAreaEndpoint {

            LoadingView.cover()

            AlamofireSessionManager.sharedInstance.request(url, method: .get, encoding: JSONEncoding.default)
                .responseJSON { response in
                    
                    print(response)
                    if let statusCode = response.response?.statusCode {
                        if let httpCode = HTTPStatusCode(rawValue: statusCode) {
                            switch httpCode {
                            case .ok:

                        
                            if let data = response.result.value, let jsonResponse = JSON(data).array {
                                
                                var distanceValues = [String]()
                                for distance in jsonResponse {
                                    distanceValues.append(distance["value"].stringValue)
                                    self.distances[distance["value"].stringValue] = distance["id"].stringValue
                                }
                                
                                self.distanceDropDown.dataSource = distanceValues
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
                    }
            }
            LoadingView.hide()
        }
    }
    
    deinit {
        print("deinit - RegisterStep6ViewController")
    }
}

extension RegisterStep6ViewController : UITextFieldDelegate, UITextViewDelegate {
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
                
            case companyNameField:
                return text.characters.count < Constants.MaxCompanyNameLength
                
            case streetNameField:
                return text.characters.count < Constants.MaxStreetNameLength
                
            case officeNumberField:
                return text.characters.count < Constants.MaxAddressNumberLength
            
            case companyPostalCodeField:
                return text.characters.count < Constants.MaxPostalCodeLength
                
            case companyCityField:
                return text.characters.count < Constants.MaxCityNameLength
                
            case emailField:
                return text.characters.count < Constants.MaxEmailAddressLength
                
            case nipField:
                return text.characters.count < Constants.NIPLength

            default:
                print(text)
            }
            
        }
        
        return true
    }
}

extension RegisterStep6ViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        
        return services.count
    }
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        
        let cell = tableView.dequeueReusableCell(withIdentifier: CellIdentifier.ServiceCell.rawValue, for: indexPath)
        
        if services.indices.contains(indexPath.row) {
            
            let service = services[indexPath.row]
            
            
            if selectedServices.contains(where: {$0.id == service.id}) {
                cell.accessoryType = .checkmark
            } else {
                cell.accessoryType = .none
            }
            
            cell.textLabel?.text = service.name
            cell.textLabel?.font = UIFont(name: Constants.DefaultFont, size: 12)
            cell.textLabel?.textColor = Constants.BrandColor
            cell.tintColor = Constants.BrandColor
        }
        return cell
    }
}

extension RegisterStep6ViewController: UITableViewDelegate {
    
    func tableView(_ tableView: UITableView, didDeselectRowAt indexPath: IndexPath) {
        if let cell = tableView.cellForRow(at: indexPath) {
            cell.accessoryType = .none

            let service = services[indexPath.row]
            selectedServices = selectedServices.filter { $0.id != service.id }
        }
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if let cell = tableView.cellForRow(at: indexPath) {
            cell.accessoryType = .checkmark
        
            let service = services[indexPath.row]
            selectedServices.append(service)
            
        }
    }
}
