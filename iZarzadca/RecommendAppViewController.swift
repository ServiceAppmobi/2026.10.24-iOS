//
//  RegisterStep8ViewController.swift
//  iZarzadca
//
//  Created by Borowko, Lukasz on 11.04.2016.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import UIKit
import Contacts
import SwiftyJSON
import Alamofire
import KeychainSwift

class RecommendAppViewController: UIViewController {
    
    @IBOutlet private weak var SendSMSButton: UIButton! {
        didSet { SendSMSButton.layer.cornerRadius = Constants.DefaultCornerRadius
        }
    }
    
    @IBOutlet private weak var SendEmailButton: UIButton! {
        didSet { SendEmailButton.layer.cornerRadius = Constants.DefaultCornerRadius
        }
    }

    @IBOutlet private weak var ForwardButton: UIButton! {
        didSet { ForwardButton.layer.cornerRadius = Constants.DefaultCornerRadius
        }
    }
    
    @IBAction func goForward(_ sender: UIButton) {
        self.performSegue(withIdentifier: SegueIdentifier.Profile.rawValue, sender: self)
    }
    
    @IBAction func sendSMS(_ sender: UIButton) {
        let notificationType = 1
        LoadingView.cover()
        Helper.getContactsFromAddressBook(notificationType) { [weak weakSelf = self] (contacts) in
            weakSelf?.notifyContacts(contacts, notificationType)
        }
    }

    @IBAction func sendEmail(_ sender: UIButton) {
        let notificationType = 2
        LoadingView.cover()
        Helper.getContactsFromAddressBook(notificationType) { [weak weakSelf = self] (contacts) in
            weakSelf?.notifyContacts(contacts, notificationType)
        }
    }
    
    func notifyContacts(_ contacts:[NotificationContact], _ notificationType:Int)  {
        
        if let token = Helper.getToken(), let url = IZURL.requestContactsEndpoint {
            let notificationContacts = JSON(contacts.map{JSON(["name":$0.name, "surname":$0.surname, "phone":$0.phone, "email": $0.email, "notificationType":$0.notificationType])})
            
            if contacts.count > 0 {
                let headers:HTTPHeaders = ["Content-Type" : ContentType.json, "Authorization" : token]
                
                AlamofireSessionManager.sharedInstance.request(url, method: .post, parameters: ["contacts":notificationContacts.object], encoding: JSONEncoding.default, headers:headers)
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
                                    
                                    let alert = Helper.standardAlert(NSLocalizedString("Powiadomienia zostały wysłane", comment: ""))
                                    self.present(alert, animated: true, completion: nil)
                                    
                                case .badRequest :
                                    if let data = response.result.value {
                                        
                                        let jsonResponse = JSON(data)
                                        
                                        if let errorMessage = jsonResponse["message"].string {
                                            let alert = Helper.standardAlert(errorMessage)
                                            
                                            self.present(alert, animated: true, completion: nil)
                                        }
                                    }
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
                                    break
                                }
                            }
                        }
                        
                        LoadingView.hide()
                }
            } else {
                LoadingView.hide()
            }
        } else {
            LoadingView.hide()
        }
    }

    
    
    deinit {
        print("Controller left the heap")
    }
    

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        view.backgroundColor = ServiceTheme.androidInputBg
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        navigationItem.title = NSLocalizedString("Rejestracja użytkownika", comment: "Tytul okienka do rejestracji użytkownika. Krok 6")
        
        //hides back button
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "", style: UIBarButtonItemStyle.plain, target: navigationController, action: nil)
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        navigationItem.title = nil
//        navigationItem.leftBarButtonItem = nil
        super.viewWillDisappear(animated)
    }

    // MARK: - Navigation

    // In a storyboard-based application, you will often want to do a little preparation before navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let identifier = segue.identifier , identifier == SegueIdentifier.Login.rawValue {
            
        }
    }
}
