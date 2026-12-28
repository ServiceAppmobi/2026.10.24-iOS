//
//  OrderServiceStep4.swift
//  iZarzadca
//
//  Created by Borowko, Lukasz on 22.06.2016.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import UIKit
import CoreLocation
import KeychainSwift

class OrderServiceStep4ViewController: UIViewController, CLLocationManagerDelegate, AddAddressViewControllerDelegate {
    
    var serviceId:String?
    var serviceName:String?
    var serviceGroupName:String?
    var GPSaddress:Address?
    var otherAddress:Address?
    var imageViews:ArraySlice<UIImageView>?
    var startDate:String?
    var endDate:String?
    var serviceAddress : Address?
    var placeType = PlaceType.MyAddress
    /// Explicitly selected address option. Defaults to "My address" to
    /// match the preselected card in the storyboard; Next requires the
    /// selected option to hold a real address (see goForward).
    private var selectedPlace: PlaceType = .MyAddress
    var issueDescription = ""
    
    let locationManager = CLLocationManager()
    var longitude:CLLocationDegrees?
    var latitude:CLLocationDegrees?
    var user:User?
    
    @IBOutlet private weak var rightMenuButton: UIBarButtonItem!
    
    @IBOutlet private weak var goForwardButton: UIButton! {
        didSet {
            goForwardButton.layer.cornerRadius = Constants.DefaultCornerRadius
            goForwardButton.contentEdgeInsets = Constants.DefaultUIEdgeInsets
        }
    }
    
    @IBAction private func goForward(_ sender: UIButton) {
        // An address selection with real data is required before Next.
        // (Previously selection was detected by CGColor identity, which
        // never matched, so the flow advanced with no address at all.)
        switch selectedPlace {
        case .GPS:
            guard let address = GPSaddress, address.coordinates != nil else {
                present(Helper.standardAlert(NSLocalizedString("Nie udało się pobrać adresu GPS. Wybierz inny.", comment: "")), animated: true, completion: nil)
                return
            }
            serviceAddress = address
            placeType = .GPS
        case .OtherAddress:
            guard let address = otherAddress,
                  !(address.city ?? "").trimmingCharacters(in: .whitespaces).isEmpty,
                  !(address.street ?? "").trimmingCharacters(in: .whitespaces).isEmpty else {
                present(Helper.standardAlert(NSLocalizedString("Nie został zdefiniowany adres. Wybierz inny.", comment: "")), animated: true, completion: nil)
                return
            }
            serviceAddress = address
            placeType = .OtherAddress
        case .MyAddress:
            // "My address" only works once the profile holds one; GPS and another address stay available.
            guard ProfileCompletion.requireCompleteProfile(from: self, onCompleted: { [weak self] in
                self?.loadUserAddress()
            }) else { return }
            loadUserAddress()
            guard let userData = user,
                  !userData.city.trimmingCharacters(in: .whitespaces).isEmpty,
                  !userData.street.trimmingCharacters(in: .whitespaces).isEmpty else {
                present(Helper.standardAlert(NSLocalizedString("Nie został zdefiniowany adres. Wybierz inny.", comment: "")), animated: true, completion: nil)
                return
            }
            serviceAddress = Address(street: userData.street, number: userData.number, city: userData.city, postalCode: userData.postalCode, country: userData.country, countryId: userData.countryId, coordinates: CLLocationCoordinate2D(latitude: userData.lat, longitude: userData.lng))
            placeType = .MyAddress
        }
        guard serviceAddress != nil else { return }
        performSegue(withIdentifier: SegueIdentifier.OrderServiceStep5.rawValue, sender: self)
    }
    
    @IBOutlet private weak var GPSTitleLabel: UILabel!
    @IBOutlet private weak var myAddressTitleLabel: UILabel!

    @IBOutlet private weak var currentLocationLabel: UILabel! {
        didSet {
            currentLocationLabel.textColor = Constants.InactiveSubtitleColor
        }
    }
    
    @IBOutlet private weak var GPSView: UIView! {
        didSet {
            
            GPSTitleLabel.textColor = Constants.InactiveTitleColor
            
            GPSView.layer.borderColor = Constants.InactiveBorderColor.cgColor
            GPSView.layer.cornerRadius = Constants.DefaultCornerRadius
            GPSView.layer.borderWidth = Constants.DefaultViewBorderWidth
            
        }
    }
    
    @IBOutlet private weak var myAddressLabel: UILabel! {
        didSet {
            myAddressLabel.textColor = Constants.InactiveSubtitleColor
        }
    }

    
    @IBOutlet private weak var myAddressView: UIView! {
        didSet {
            myAddressView.layer.borderColor = Constants.BrandColor.cgColor
            myAddressView.layer.borderWidth = Constants.MarkedViewBorderWidth
            myAddressTitleLabel.textColor = UIColor.black
            myAddressLabel.textColor = Constants.ActiveSubtitleColor
        }
    }
    
    @IBOutlet private weak var otherAddressLabel: UILabel! {
        didSet {
            otherAddressLabel.textColor = Constants.InactiveTitleColor
        }
    }

    @IBOutlet private weak var otherAddressView: UIView! {
        didSet {
            
            otherAddressView.layer.borderColor = Constants.InactiveBorderColor.cgColor
            otherAddressView.layer.cornerRadius = Constants.DefaultCornerRadius
            otherAddressView.layer.borderWidth = Constants.DefaultViewBorderWidth
        }
    }
    

    
    @IBAction private func selectGPSView(_ sender: UITapGestureRecognizer) {
        selectedPlace = .GPS
        
        GPSView.layer.borderColor = Constants.BrandColor.cgColor
        myAddressView.layer.borderColor = Constants.InactiveBorderColor.cgColor
        otherAddressView.layer.borderColor = Constants.InactiveBorderColor.cgColor
        
        GPSView.layer.borderWidth = Constants.MarkedViewBorderWidth
        myAddressView.layer.borderWidth = Constants.DefaultViewBorderWidth
        otherAddressView.layer.borderWidth = Constants.DefaultViewBorderWidth
        
        GPSTitleLabel.textColor = UIColor.black
        currentLocationLabel.textColor = Constants.ActiveSubtitleColor
        myAddressTitleLabel.textColor = Constants.InactiveTitleColor
        myAddressLabel.textColor = Constants.InactiveSubtitleColor
        otherAddressLabel.textColor = Constants.InactiveTitleColor
    }
    
    @IBAction private func selectMyAddressView(_ sender: UITapGestureRecognizer) {
        selectedPlace = .MyAddress
        
        myAddressView.layer.borderColor = Constants.BrandColor.cgColor
        GPSView.layer.borderColor = Constants.InactiveBorderColor.cgColor
        otherAddressView.layer.borderColor = Constants.InactiveBorderColor.cgColor
        
        myAddressView.layer.borderWidth = Constants.MarkedViewBorderWidth
        GPSView.layer.borderWidth = Constants.DefaultViewBorderWidth
        otherAddressView.layer.borderWidth = Constants.DefaultViewBorderWidth
        
        GPSTitleLabel.textColor = Constants.InactiveTitleColor
        currentLocationLabel.textColor = Constants.InactiveSubtitleColor
        myAddressTitleLabel.textColor = UIColor.black
        myAddressLabel.textColor = Constants.ActiveSubtitleColor
        otherAddressLabel.textColor = Constants.InactiveTitleColor
    }
    
    @IBAction private func selectOtherAddressView(_ sender: UITapGestureRecognizer) {
        selectedPlace = .OtherAddress
        
        otherAddressView.layer.borderColor = Constants.BrandColor.cgColor
        GPSView.layer.borderColor = Constants.InactiveBorderColor.cgColor
        myAddressView.layer.borderColor = Constants.InactiveBorderColor.cgColor
        
        otherAddressView.layer.borderWidth = Constants.MarkedViewBorderWidth
        GPSView.layer.borderWidth = Constants.DefaultViewBorderWidth
        myAddressView.layer.borderWidth = Constants.DefaultViewBorderWidth
        
        GPSTitleLabel.textColor = Constants.InactiveTitleColor
        currentLocationLabel.textColor = Constants.InactiveSubtitleColor
        myAddressTitleLabel.textColor = Constants.InactiveTitleColor
        myAddressLabel.textColor = Constants.InactiveSubtitleColor
        otherAddressLabel.textColor = UIColor.black
        
        performSegue(withIdentifier: SegueIdentifier.AddNewServiceAddress.rawValue, sender: self)
    }
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ServiceTheme.androidInputBg
        for card in [GPSView, myAddressView, otherAddressView] {
            card?.backgroundColor = ServiceTheme.m3Surface
            card?.layer.cornerRadius = 10
        }
        GPSTitleLabel?.font = ServiceTheme.semiboldFont(14)
        myAddressTitleLabel?.font = ServiceTheme.semiboldFont(14)
        otherAddressLabel?.font = ServiceTheme.semiboldFont(14)
        currentLocationLabel?.font = ServiceTheme.regularFont(12)
        myAddressLabel?.font = ServiceTheme.regularFont(12)
        installOrderPrimaryFooter(button: goForwardButton)

        Helper.AssignRevealMenuButton(self, menuButton: rightMenuButton, buttonBlueColor: true)

        // For use in foreground
        self.locationManager.requestWhenInUseAuthorization()
        
        if CLLocationManager.locationServicesEnabled() {
            self.locationManager.delegate = self
            self.locationManager.desiredAccuracy = kCLLocationAccuracyBest
            self.locationManager.startUpdatingLocation()
        }
        
        loadUserAddress()
        OrderServiceProgressHeader.install(on: self, step: 4)
    }

    private func loadUserAddress() {
        guard let userData = ProfileCompletion.cachedUser else { return }
        user = userData
        myAddressLabel.text = "\(userData.city) \(userData.postalCode) \(userData.street) \(userData.number) \(userData.country)"
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        navigationItem.title = NSLocalizedString("Zamówienie zlecenia", comment: "")
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        navigationItem.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: self, action: #selector(self.goBackToPreviousController(_:)))
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if let btn = goForwardButton {
            ServiceTheme.refreshAndroidGradientFrame(btn)
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let location = manager.location {
            CLGeocoder().reverseGeocodeLocation(location, completionHandler: {(placemarks, error) in
                
                let userLocation:CLLocation = locations[0]
                self.longitude = userLocation.coordinate.longitude;
                self.latitude = userLocation.coordinate.latitude;
                
                self.locationManager.stopUpdatingLocation()
                
                //print("locations = \(self.latitude) \(self.longitude)")
                
                if (error != nil) {
                    print("Reverse geocoder failed with error" + error!.localizedDescription)
                    return
                }
                
                if let placemarksArray = placemarks {
                
                    if placemarksArray.count > 0 {
                        let pm = placemarksArray[0] as CLPlacemark
                        self.displayLocationInfo(pm)
                    } else {
                        print("Problem with the data received from geocoder")
                    }
                }
            })
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        //print(error.localizedDescription)
        
        if let clErr = CLError.Code(rawValue: error._code) {
            switch clErr {
            case .locationUnknown:
                print("Error: location unknown")
            case .denied:
                print("Error: denied")
            default:
                print("Error: unknown Core Location error")
            }
        } else {
            print("other error")
        }
    }
    
    func displayLocationInfo(_ placemark: CLPlacemark) {
            //stop updating location to save battery life
            locationManager.stopUpdatingLocation()
        
            GPSaddress = Address(from: placemark)
            currentLocationLabel.text = GPSaddress?.description
        
//            print(placemark.subThoroughfare)
//            print(placemark.thoroughfare)
//            print(locality)
//            print(postalCode)
//            print(administrativeArea)
//            print(country)
//            print(streetName)

    }
    func controller(_ controller: AddAddressViewController, didAddAddress: Address) {
        
        otherAddress = didAddAddress
        selectedPlace = .OtherAddress
        otherAddressLabel.text = didAddAddress.description
        
        // Dismiss Add Item View Controller
        dismiss(animated: true, completion: nil)
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        
        if segue.identifier == SegueIdentifier.AddNewServiceAddress.rawValue {
            let navigationController = segue.destination as? UINavigationController
            if let aivc = navigationController?.topViewController as? AddAddressViewController {
                aivc.delegate = self
                aivc.user = user
            }
        }
        
        if segue.identifier == SegueIdentifier.OrderServiceStep5.rawValue {
            if let os5vc = segue.destination as? OrderServiceStep5ViewController {
                os5vc.serviceId = serviceId
                os5vc.imageViews = imageViews
                os5vc.startDate = startDate
                os5vc.endDate = endDate
                os5vc.placeType = placeType
                os5vc.serviceAddress = serviceAddress
                os5vc.serviceGroupName = serviceGroupName
                os5vc.serviceName = serviceName
                os5vc.issueDescription = issueDescription
            }
        }
    }
    
    deinit {
        print("deinit - OrderServiceStep4ViewController")
    }
    
}
