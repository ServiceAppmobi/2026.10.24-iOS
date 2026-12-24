
//  AddAddressViewController.swift
//  iZarzadca
//
//  Created by Borowko, Lukasz on 27.06.2016.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import UIKit
import Alamofire
import SwiftyJSON
import DropDown
import CoreLocation

protocol AddAddressViewControllerDelegate : class {
    func controller(_ controller: AddAddressViewController, didAddAddress: Address)
}

class AddAddressViewController: UIViewController, UITextViewDelegate {
    
    var chosenCountry : String?
    let dropDown = DropDown()
    var user:User?
    
    weak var delegate:AddAddressViewControllerDelegate?
    var countries = Dictionary<String, String>()
    
    @IBOutlet private weak var streetField: UITextField!
    @IBOutlet private weak var numberField: UITextField!
    @IBOutlet private weak var postalCodeField: UITextField!
    @IBOutlet private weak var cityField: UITextField!
    
    @IBAction private func cancel(_ sender: AnyObject) {
        
        self.presentingViewController?.dismiss(animated: true, completion: nil)
    }
    
    @IBOutlet private weak var chooseCountryButton: UIButton! {
        didSet {
            chooseCountryButton.titleLabel?.textAlignment = .center
            chooseCountryButton.layer.cornerRadius = Constants.DefaultCornerRadius
        }
    }
    @IBOutlet private weak var addAddressButton: UIButton! {
        didSet {
            addAddressButton.layer.cornerRadius = Constants.DefaultCornerRadius
            addAddressButton.contentEdgeInsets = Constants.DefaultUIEdgeInsets
        }
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        view.backgroundColor = ServiceTheme.androidInputBg
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        navigationItem.leftBarButtonItem?.tintColor = ServiceTheme.androidDarkText
    }
    
    @IBAction private func create(_ sender: AnyObject) {
        
        let streetName = Helper.trim(streetField.text)
        let postalCode = Helper.trim(postalCodeField.text)
        let cityName = Helper.trim(cityField.text)
        let flatNumber = Helper.trim(numberField.text)
        let country = chooseCountryButton.titleLabel?.text ?? ""
        
        if let message = Validator.validateServiceAddress(streetName: streetName, flatNumber: flatNumber, cityName: cityName, postalCode: postalCode, country:country, countries:countries) {
            let alert = Helper.standardAlert(message)
            self.present(alert, animated: true, completion: nil)
        } else {
            if let countryId = self.countries[country] {
                
                let address = Address(street: streetName, number: flatNumber, city: cityName, postalCode: postalCode, country: country, countryId: countryId)
                
                if let delegate = self.delegate {
                    delegate.controller(self, didAddAddress: address)
                }
            }
        }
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
        
        loadCountries()
        
        dropDown.dataSource = Array(countries.keys)
        dropDown.selectionAction = { [weak self] (_, item) in
            guard let self = self else { return }
            self.chooseCountryButton.setTitle(item, for: .normal)
            self.chosenCountry = item
        }
        
        dropDown.cancelAction = { [weak self] in
            guard let self = self else { return }
            if let chosenCountry = self.chosenCountry {
                self.chooseCountryButton.setTitle(chosenCountry, for: .normal)
            }
        }
        
        dropDown.anchorView = cityField
    }

    @objc func loadCountries() {
        
        if let url = IZURL.getCountriesEndpoint {
            
            LoadingView.cover()
            
            AlamofireSessionManager.sharedInstance.request(url, method: .get, encoding: JSONEncoding.default)
                .responseJSON { [weak self] response in
                    guard let self = self else { return }
                    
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
                                    self.countries.removeAll()
                                    var displayItems: [(display: String, name: String)] = []
                                    for item in jsonResponse {
                                        let name = item["name"].stringValue
                                        let id = item["id"].stringValue
                                        let rawIso = item["isoCode"].string ?? item["countryCode"].string ?? item["code"].string
                                        let display = CountryFlagHelper.displayNameOnly(name: name, explicitIso: rawIso)
                                        self.countries[display] = id
                                        displayItems.append((display: display, name: name))
                                    }
                                    displayItems.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
                                    self.dropDown.dataSource = displayItems.map { $0.display }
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
    
    @IBAction func showOrDismiss(_ sender: AnyObject) {
        if dropDown.isHidden {
            dropDown.show()
        } else {
            dropDown.hide()
        }
    }

    func textField(_ textField: UITextField, shouldChangeCharactersInRange range: NSRange, replacementString string: String) -> Bool {
        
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

                case streetField:
                    return text.characters.count < Constants.MaxStreetNameLength
                    
                case numberField:
                    return text.characters.count < Constants.MaxAddressNumberLength
                    
                case postalCodeField:
                    return text.characters.count < Constants.MaxPostalCodeLength
                    
                case cityField:
                    return text.characters.count < Constants.MaxCityNameLength
                    
                default:
                    break;
            }
        }
        
        return true
    }

    
    deinit {
        print("deinit - AddAddressViewController")
    }
}
