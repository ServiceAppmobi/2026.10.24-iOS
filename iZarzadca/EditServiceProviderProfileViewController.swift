//
//  EditServiceProviderProfileViewController.swift
//  iZarzadca
//
//  Created by Lukasz Borowko on 25/11/16.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import UIKit
import DropDown
import SwiftyJSON
import KeychainSwift
import Alamofire
import KMPlaceholderTextView

class EditServiceProviderProfileViewController: UIViewController {

    let serviceTypeDropDown = DropDown()
    let distanceDropDown = DropDown()
    
    var services = [Service]()
    var selectedServices = [Service]()
    
    var distances = [String:String]()
    
    var phoneNumber:String = ""
    var login: String = ""
    var password: String = ""
    var activatingCode: String = ""
    var countryId:String = ""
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
    
    
    var userData:User? {
        didSet {
            if let user = userData {
                selectedServices = user.providedServices.map(){
                    Service($0.serviceId, $0.name)
                }
                
                selectedServices.forEach { print($0.id)}
            }
        }
    }
    
    @IBOutlet private weak var nameField: UITextField!
    
    @IBOutlet private weak var surnameField: UITextField!

    @IBOutlet private weak var servicesTableView: UITableView!
    
    @IBOutlet fileprivate weak var companyNameField: UITextField!
    @IBOutlet private weak var phoneNumberField: UITextField!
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
    
    @IBOutlet private weak var companyDescriptionTextView: KMPlaceholderTextView! {
        didSet {
            companyDescriptionTextView.layer.borderWidth = 1
            companyDescriptionTextView.layer.borderColor = UIColor.lightGray .cgColor
            
            companyDescriptionTextView.layer.cornerRadius = Constants.DefaultCornerRadius
            companyDescriptionTextView.placeholder = NSLocalizedString("Opis firmy", comment: "")
        }
    }
    
    @IBOutlet private weak var distanceButton: UIButton! {
        didSet {
            distanceButton.layer.cornerRadius = Constants.DefaultCornerRadius
            distanceButton.contentEdgeInsets = Constants.DefaultUIEdgeInsets
        }
    }
    
    
    @IBAction func updateUserData(_ sender: UIButton) {
        updateServiceProvider()
    }
    
    func updateServiceProvider() {
        
        if let url = IZURL.updateUserDataEndpoint, let token = Helper.getToken() {
        
            name = Helper.trim(nameField.text)
            
            surname = Helper.trim(surnameField.text)
            
            phoneNumber = Helper.trim(phoneNumberField.text)
            
            companyNIP = Helper.trim(nipField.text)
            
            email = Helper.trim(emailField.text)
            
            companyDesc = Helper.trim(companyDescriptionTextView.text)
            
            companyName = Helper.trim(companyNameField.text)
            
            streetName = Helper.trim(streetNameField.text)
            
            officeNumber = Helper.trim(officeNumberField.text)
            
            postalCode = Helper.trim(companyPostalCodeField.text)
            
            cityName = Helper.trim(companyCityField.text)
            
            var seenServiceIds = Set<String>()
            let uniqueProvidedServices: [[String: String]] = selectedServices.compactMap { svc in
                let trimmedId = Helper.trim(svc.id)
                guard !trimmedId.isEmpty, !seenServiceIds.contains(trimmedId) else { return nil }
                seenServiceIds.insert(trimmedId)
                return ["serviceId": trimmedId]
            }
            
            //companyBusinessArea
            let companyBusinessArea = self.distanceButton.titleLabel?.text ?? ""
            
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
            print(self.countryId)
            print(self.companyName)
            print(self.companyNIP)
            print(self.email)
            print(companyBusinessArea)
            
            let resolvedAreaIdFromDict = distances[companyBusinessArea] ?? ""
            let fallbackAreaId = Helper.trim(self.userData?.companyBusinessAreaId)
            let resolvedAreaTitle: String
            if !resolvedAreaIdFromDict.isEmpty {
                resolvedAreaTitle = companyBusinessArea
            } else if !fallbackAreaId.isEmpty,
                      let matched = distances.first(where: { $0.value == fallbackAreaId }) {
                resolvedAreaTitle = matched.key
                self.distanceButton.setTitle(matched.key, for: .normal)
            } else {
                resolvedAreaTitle = companyBusinessArea
            }

            let result = Validator.validateUser(name: name, surname: surname, phoneNumber: phoneNumber, email: email, streetName: streetName, postalCode: postalCode, cityName: cityName, flatNumber: officeNumber, companyDesc:companyDesc, companyName:companyName, companyBusinessArea: resolvedAreaTitle, distances:distances, services:selectedServices)
            
            if let message = result {
                let alert = Helper.standardAlert(message)
                self.present(alert, animated: true, completion: nil)
            } else {

                let companyBusinessAreaId = distances[resolvedAreaTitle] ?? fallbackAreaId
                guard !companyBusinessAreaId.isEmpty else {
                    let alert = Helper.standardAlert(NSLocalizedString("Wybierz promień obszaru świadczenia usług", comment: ""))
                    self.present(alert, animated: true, completion: nil)
                    return
                }
                
                let userTypeId = AccountType.ServiceProvider.rawValue
                
                let headers = ["Authorization" : token, "Content-Type" : ContentType.json]
                let resolvedCountryId = !Helper.trim(self.countryId).isEmpty ? Helper.trim(self.countryId) : Helper.trim(self.userData?.countryId)
                var parameters: Parameters = [
                    "phone": phoneNumber,
                    "name": name,
                    "lastName": surname,
                    "email": email,
                    "street": streetName,
                    "number": officeNumber,
                    "postalCode": postalCode,
                    "city": cityName,
                    "companyName": companyName,
                    "nip": companyNIP,
                    "companyDescription": companyDesc,
                    "companyBusinessAreaId": Int64(companyBusinessAreaId) ?? companyBusinessAreaId,
                    "providedServices": uniqueProvidedServices,
                    "accountType": userTypeId
                ]
                if !resolvedCountryId.isEmpty {
                    parameters["countryId"] = resolvedCountryId
                }
                
                LoadingView.cover()
                
                AlamofireSessionManager.sharedInstance.request(url, method: .post, parameters: parameters, encoding: JSONEncoding.default, headers: headers)
                    .responseData { response in
                        
                        if let statusCode = response.response?.statusCode {
                            if let httpCode = HTTPStatusCode(rawValue: statusCode) {
                                switch httpCode {
                                case .noContent, .ok:
                                    if let u = self.userData {
                                        u.name = self.name
                                        u.lastname = self.surname
                                        u.phone = self.phoneNumber
                                        u.email = self.email
                                        u.street = self.streetName
                                        u.number = self.officeNumber
                                        u.postalCode = self.postalCode
                                        u.city = self.cityName
                                        u.companyName = self.companyName
                                        u.nip = self.companyNIP
                                        u.companyDescription = self.companyDesc
                                        u.companyBusinessAreaId = companyBusinessAreaId
                                        u.companyBusinessArea = resolvedAreaTitle
                                        u.providedServices = self.selectedServices.map { ProvidedService(serviceId: $0.id, name: $0.name) }
                                        if let archived = try? NSKeyedArchiver.archivedData(withRootObject: u, requiringSecureCoding: false) {
                                            Helper.saveUserData(archived)
                                        }
                                    }
                                    let alert = Helper.standardAlert(NSLocalizedString("Zapisano zmiany", comment: ""))
                                    self.present(alert, animated: true, completion: nil)
                                    
                                case .badRequest:
                                    if let data = response.data, let jsonResponse = try? JSON(data: data),
                                       let errorMessage = jsonResponse["message"].string ?? jsonResponse["Message"].string ?? jsonResponse["title"].string,
                                       !errorMessage.isEmpty {
                                        let alert = Helper.standardAlert(errorMessage)
                                        self.present(alert, animated: true, completion: nil)
                                    } else {
                                        let alert = Helper.standardAlert(Constants.defaultErrorMessage)
                                        self.present(alert, animated: true, completion: nil)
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
                                    let serverMsg = response.data.flatMap { try? JSON(data: $0) }.flatMap {
                                        $0["message"].string ?? $0["Message"].string ?? $0["title"].string
                                    }
                                    let alert = Helper.standardAlert(serverMsg ?? "\(Constants.defaultErrorMessage) (HTTP \(statusCode))")
                                    self.present(alert, animated: true, completion: nil)
                                }
                            } else {
                                let alert = Helper.standardAlert(Constants.defaultErrorMessage)
                                self.present(alert, animated: true, completion: nil)
                            }
                        } else {
                            let alert = Helper.standardAlert(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage)
                            self.present(alert, animated: true, completion: nil)
                        }
                        LoadingView.hide()
                }
            }
            
        }
        
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        
        //hideKeyboardWhenTappedAround() !!!! Powoduje, ze nie jest wylapywane tapniecie na komorce table view
        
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
        
        servicesTableView.rowHeight = 30
        servicesTableView.dataSource = self
        servicesTableView.delegate = self

        fillFormWith(data: userData)
        
        loadDistances()
        loadServices()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        view.backgroundColor = ServiceTheme.androidInputBg
        navigationItem.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: self, action: #selector(self.goBackToPreviousController(_:)))
    }
    
    @IBAction func showDistanceOrDismiss(_ sender: AnyObject) {
        if distanceDropDown.isHidden {
            distanceDropDown.show()
        } else {
            distanceDropDown.hide()
        }
    }
    
    func fillFormWith(data:User?) {
        if let user = data {
            nameField.text = user.name
            surnameField.text = user.lastname
            emailField.text = user.email
            phoneNumberField.text = user.phone
            nipField.text = user.nip
            companyNameField.text = user.companyName
            streetNameField.text = user.street
            officeNumberField.text = user.number
            companyPostalCodeField.text = user.postalCode
            companyCityField.text = user.city
            countryId = user.countryId
            companyDescriptionTextView.text = user.companyDescription
            if user.companyBusinessArea != "" {
                distanceButton.setTitle(user.companyBusinessArea, for: .normal)
            }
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
                                    print("services:")
                                    self.services.forEach { print($0.id) }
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
            
            LoadingView.hide()
            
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
                                        let val = distance["value"].stringValue
                                        let id = distance["id"].stringValue
                                        distanceValues.append(val)
                                        self.distances[val] = id
                                    }
                                    
                                    self.distanceDropDown.dataSource = distanceValues
                                    if let savedId = self.userData?.companyBusinessAreaId.trimmingCharacters(in: .whitespacesAndNewlines),
                                       !savedId.isEmpty,
                                       let matched = self.distances.first(where: { $0.value == savedId }) {
                                        self.distanceButton.setTitle(matched.key, for: .normal)
                                    }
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
            LoadingView.hide()
        }
    }
    
    deinit {
        print("deinit - EditServiceProviderProfileViewController")
    }
    
}

extension EditServiceProviderProfileViewController : UITextFieldDelegate, UITextViewDelegate {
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


extension EditServiceProviderProfileViewController: UITableViewDataSource {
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
            
            if selectedServices.contains(where: { $0.id == service.id }) {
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

extension EditServiceProviderProfileViewController: UITableViewDelegate {
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard services.indices.contains(indexPath.row) else { return }
        let service = services[indexPath.row]
        if selectedServices.contains(where: { $0.id == service.id }) {
            selectedServices = selectedServices.filter { $0.id != service.id }
            tableView.cellForRow(at: indexPath)?.accessoryType = .none
        } else {
            selectedServices.append(service)
            tableView.cellForRow(at: indexPath)?.accessoryType = .checkmark
        }
    }
}
