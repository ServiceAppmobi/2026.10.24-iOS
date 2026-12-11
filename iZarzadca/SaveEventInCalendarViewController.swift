//
//  SaveEventInCalendarViewController.swift
//  iZarzadca
//
//  Created by Borowko, Lukasz on 04.08.2016.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import UIKit
import EventKit

class SaveEventInCalendarViewController: UIViewController, UITextFieldDelegate {
    var acceptedServiceRequestDetails:AcceptedServiceRequestDetails?
    lazy var eventStore = EKEventStore()
    
    @IBOutlet private weak var serviceDayTextField: UITextField! {
        didSet {
            serviceDayTextField.layer.borderColor = Constants.BrandColor.cgColor
            serviceDayTextField.layer.borderWidth = Constants.DefaultViewBorderWidth
            serviceDayTextField.layer.cornerRadius = Constants.DefaultCornerRadius
            serviceDayTextField.font = UIFont(name: Constants.DefaultBoldFont, size: 12)
            serviceDayTextField.textColor = Constants.BrandColor
        }
    }
    @IBOutlet private weak var serviceHourTextField: UITextField! {
        didSet {
            serviceHourTextField.layer.borderColor = Constants.BrandColor.cgColor
            serviceHourTextField.layer.borderWidth = Constants.DefaultViewBorderWidth
            serviceHourTextField.layer.cornerRadius = Constants.DefaultCornerRadius
            serviceHourTextField.font = UIFont(name: Constants.DefaultBoldFont, size: 12)
            serviceHourTextField.textColor = Constants.BrandColor
        }
    }
    @IBOutlet private weak var serviceNameTextField: UITextField! {
        didSet {
            serviceNameTextField.font = UIFont(name: Constants.DefaultFont, size: 12)
            serviceNameTextField.textColor = UIColor.gray
            serviceNameTextField.text = acceptedServiceRequestDetails?.serviceName
        }
    }
    
    @IBOutlet private weak var reminderDateTextField: UITextField! {
        didSet {
            reminderDateTextField.layer.borderColor = Constants.BrandColor.cgColor
            reminderDateTextField.layer.borderWidth = Constants.DefaultViewBorderWidth
            reminderDateTextField.layer.cornerRadius = Constants.DefaultCornerRadius
            reminderDateTextField.font = UIFont(name: Constants.DefaultBoldFont, size: 12)
            reminderDateTextField.textColor = Constants.BrandColor
        }
    }
    @IBOutlet private weak var saveEventButton: UIButton!
    
    @IBAction private func saveEvent(_ sender: UIButton) {
        checkCalendarAuthorizationStatus()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        navigationController?.navigationBar.barTintColor = UIColor.white
        navigationItem.leftBarButtonItem = UIBarButtonItem(image: UIImage(named: "icoARROW_LEFTblue") , style: .plain, target: self, action: #selector(self.goBackToPreviousController(_:)))
        navigationItem.leftBarButtonItem?.tintColor = Constants.BrandColor

    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }
    
    func setupUI() {
        let serviceDayImageView = UIImageView();
        let serviceDayImage = UIImage(named: "icoDATEblue");
        
        serviceDayImageView.image = serviceDayImage;
        serviceDayTextField.rightView = serviceDayImageView;
        serviceDayTextField.rightViewMode = UITextFieldViewMode.always
        
        if let serviceDayImage = serviceDayImageView.image {
            serviceDayImageView.frame = CGRect(x: 0, y: 0, width: serviceDayImage.size.width+10, height: serviceDayImage.size.height)
        }
        
        serviceDayImageView.contentMode = UIViewContentMode.center
        
        view.addSubview(serviceDayImageView)
        
        if let startDateTime = acceptedServiceRequestDetails?.startDateTime {
            Helper.setDateForTextField(startDateTime, dateTimeField: serviceDayTextField)
            Helper.setTimeForTextField(startDateTime, dateTimeField: serviceHourTextField)
        }
        
        let serviceHourImageView = UIImageView();
        let serviceHourImage = UIImage(named: "icoTIMEblue");
        
        serviceHourImageView.image = serviceHourImage;
        serviceHourTextField.rightView = serviceHourImageView;
        serviceHourTextField.rightViewMode = UITextFieldViewMode.always
        
        if let serviceHourImage = serviceHourImageView.image {
            serviceHourImageView.frame = CGRect(x: 0, y: 0, width: serviceHourImage.size.width+10, height: serviceHourImage.size.height)
        }
        
        serviceHourImageView.contentMode = UIViewContentMode.center
        
        view.addSubview(serviceHourImageView)
        
        let reminderDateImageView = UIImageView();
        let reminderDateImage = UIImage(named: "icoREMINDERblue");
        
        reminderDateImageView.image = reminderDateImage;
        reminderDateTextField.rightView = reminderDateImageView;
        reminderDateTextField.rightViewMode = UITextFieldViewMode.always
        
        
        if let reminderDateImage = reminderDateImageView.image {
            reminderDateImageView.frame = CGRect(x: 0, y: 0, width: reminderDateImage.size.width+10, height: reminderDateImage.size.height)
        }
        reminderDateImageView.contentMode = UIViewContentMode.center
        
        view.addSubview(reminderDateImageView)
        
        Helper.setDateTimeForTextField(Date(), dateTimeField: reminderDateTextField)
        
        
        let datePickerServiceDay = UIDatePicker()
        datePickerServiceDay.datePickerMode = UIDatePickerMode.date
        datePickerServiceDay.backgroundColor = Constants.BrandColor
        
        let datePickerServiceHour = UIDatePicker()
        datePickerServiceHour.datePickerMode = UIDatePickerMode.time
        datePickerServiceHour.backgroundColor = Constants.BrandColor
        
        let datePickerReminderDate = UIDatePicker()
        datePickerReminderDate.datePickerMode = UIDatePickerMode.dateAndTime
        datePickerReminderDate.backgroundColor = Constants.BrandColor
        
        
        serviceDayTextField.inputView = datePickerServiceDay
        datePickerServiceDay.addTarget(self, action: #selector(setServiceDay(_:)), for: UIControlEvents.valueChanged)
        
        serviceHourTextField.inputView = datePickerServiceHour
        datePickerServiceHour.addTarget(self, action: #selector(setServiceHour(_:)), for: UIControlEvents.valueChanged)
        
        reminderDateTextField.inputView = datePickerReminderDate
        datePickerReminderDate.addTarget(self, action: #selector(setReminderDate(_:)), for: UIControlEvents.valueChanged)
        
        let gesture = UITapGestureRecognizer(target: self, action: #selector(dismissDate(_:)))
        
        view.addGestureRecognizer(gesture)
    }
    
    @objc func setServiceDay(_ sender:UIDatePicker) {
        Helper.setDateForTextField(sender.date, dateTimeField: serviceDayTextField)
    }
    
    @objc func setServiceHour(_ sender:UIDatePicker) {
        Helper.setTimeForTextField(sender.date, dateTimeField: serviceHourTextField)
    }
    
    @objc func setReminderDate(_ sender:UIDatePicker) {
        Helper.setDateTimeForTextField(sender.date, dateTimeField: reminderDateTextField)
    }
    
    @objc func dismissDate(_ gesture:UIGestureRecognizer) {
        serviceDayTextField.resignFirstResponder()
        serviceHourTextField.resignFirstResponder()
        reminderDateTextField.resignFirstResponder()
    }
    
    //prevent user from editing text fileds other than serviceNameTextField
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        
        if textField != serviceNameTextField {
            return false
        } else {
            return true
        }
    }
    
    func checkCalendarAuthorizationStatus() {
        let status = EKEventStore.authorizationStatus(for: EKEntityType.event)
        
        switch status {
        case .notDetermined:
            //This happens on the first run
            requestAccessToReminder()
        case .authorized:
            print("authorized")
            insertEvent(serviceDayTextField.text, hour: serviceHourTextField.text, reminder: reminderDateTextField.text, serviceName: serviceNameTextField.text, serviceRequestDetails: acceptedServiceRequestDetails)
        
        case EKAuthorizationStatus.restricted, EKAuthorizationStatus.denied:
            // We need to help them give us permission
            
            //let openSettingsUrl = NSURL(string: UIApplicationOpenSettingsURLString)
            //UIApplication.sharedApplication().openURL(openSettingsUrl!)
            
            print("restricted")
        @unknown default:
            insertEvent(serviceDayTextField.text, hour: serviceHourTextField.text, reminder: reminderDateTextField.text, serviceName: serviceNameTextField.text, serviceRequestDetails: acceptedServiceRequestDetails)
        }
    }
    
    func requestAccessToReminder() {
        
        let eventStore = EKEventStore()
        switch EKEventStore.authorizationStatus(for: .event) {
        case .authorized: break
        //access
        case .denied:
            print("Access denied")
        case .notDetermined:
            eventStore.requestAccess(to: .event, completion:
                {[weak weakSelf = self] (granted: Bool, error: Error?) -> Void in
                    if granted {
                        weakSelf?.insertEvent(weakSelf?.serviceDayTextField.text, hour: weakSelf?.serviceHourTextField.text, reminder: weakSelf?.reminderDateTextField.text, serviceName: weakSelf?.serviceNameTextField.text, serviceRequestDetails: weakSelf?.acceptedServiceRequestDetails)
                    } else {
                        print("Access denied")
                    }
            })
        default:
            print("Case Default")
        }
    }
    
    func insertEvent(_ day:String?, hour:String?, reminder:String?, serviceName:String?, serviceRequestDetails: AcceptedServiceRequestDetails?) {
        
        var dateString = ""
        if let day = day, let hour = hour {
            dateString = day + " " + hour
        }
        
        var title = ""
        
        let customerName = serviceRequestDetails?.name ?? ""
        let customerLastName = serviceRequestDetails?.lastname ?? ""

        title = (serviceName ?? "") + " " + customerName + " " + customerLastName
        
        let street = serviceRequestDetails?.street ?? ""
        let postalCode = serviceRequestDetails?.postalCode ?? ""
        let number = serviceRequestDetails?.number ?? ""
        let city = serviceRequestDetails?.city ?? ""
        
        let address = street + " " + number + ", " + postalCode + " " + city

        let startDate = Helper.dateFormat(Constants.LiteralDateTimeWithDotFormat).date(from: dateString)
        
        // Create Event
        let event = EKEvent(eventStore: eventStore)
        event.calendar = eventStore.defaultCalendarForNewEvents
        
        event.title = title
        event.startDate = startDate ?? Date().addingTimeInterval(60*60)
        event.endDate = (event.startDate.addingTimeInterval(60*60))
        
        event.location = address
        event.notes = serviceRequestDetails?.issueDescription
        
        var rDate = Date().addingTimeInterval(60*60)
        if let reminder = reminder {
            rDate = Helper.dateFormat(Constants.LiteralDateTimeFormat).date(from: reminder) ?? rDate
        }
        
        let alarm = EKAlarm(absoluteDate: rDate)
        
        event.addAlarm(alarm)
        
        do {
            try eventStore.save(event, span: EKSpan.thisEvent, commit: true)
            
            let title = NSLocalizedString("Komunikat", comment: "")
            let alert = UIAlertController(title: title, message: NSLocalizedString("Zapisano w kalendarzu", comment: ""), preferredStyle: .alert)
            let action = UIAlertAction(title: "OK", style: .default) { (UIAlertAction) in
                self.performSegue(withIdentifier: SegueIdentifier.PendingServiceRequests.rawValue, sender: self)
            }
            
            alert.addAction(action)
            present(alert, animated: true, completion: nil)
            
        } catch let error {
            print(error)
        }
    }
    deinit {
        print("deinit SaveEventInCalendarViewController")
    }
}
