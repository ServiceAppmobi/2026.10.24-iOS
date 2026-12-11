//
//  RegisterStep3ViewController.swift
//  iZarzadca
//
//  Created by Borowko, Lukasz on 17.03.2016.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import UIKit
import Alamofire
import SwiftyJSON

class RegisterStep3ViewController: UIViewController {
    
    var phoneNumber:String = ""
    var login: String = ""
    var activatingCode:String = ""
    
    @IBOutlet private weak var activatingCodeField: UITextField!    
    @IBOutlet private weak var messageLabel: UILabel! {
        didSet {
            let smsSentMessage = NSLocalizedString("Na nr %@ został wysłany kod. Proszę wpisać kod w poniższym polu.", comment: "")
            messageLabel.text = String.localizedStringWithFormat(smsSentMessage, phoneNumber)
        }
    }
    
    @IBOutlet private weak var activateAccountButton: UIButton! {
        didSet { activateAccountButton.layer.cornerRadius = Constants.DefaultCornerRadius }
    }
    
    @IBAction private func activateAccount(_ sender: UIButton) {
        
        activatingCode = Helper.trim(activatingCodeField.text)
        
        guard activatingCode.characters.count != 0 else {
                
            let alert = Helper.standardAlert(NSLocalizedString("Kod aktywacyjny nie może być pusty.", comment: ""))
                
            present(alert, animated: true, completion: nil)
            return
        }
            
        
        
        if let url = IZURL.checkVerificationCodeEndpoint {
        
            LoadingView.cover()
            
            AlamofireSessionManager.sharedInstance.request(url, method: .post, parameters: ["code" : activatingCode], encoding : JSONEncoding.default, headers: ["Content-Type" : ContentType.json])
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

                                self.performSegue(withIdentifier:SegueIdentifier.RegisterStep4.rawValue, sender: self)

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
                    LoadingView.hide()
            }
        }
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        hideKeyboardWhenTappedAround()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        view.backgroundColor = ServiceTheme.androidInputBg
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        navigationItem.title = NSLocalizedString("Rejestracja użytkownika", comment: "Tytul okienka do rejestracji użytkownika. Krok 3")
        navigationItem.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: self, action: #selector(self.goBackToPreviousController(_:)))
    }
    

    //MARK: - Navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let identifier = segue.identifier , identifier == SegueIdentifier.RegisterStep4.rawValue {
            if let rs4vc = segue.destination as? RegisterStep4ViewController {
                rs4vc.login = login
                rs4vc.phoneNumber = phoneNumber
                rs4vc.activatingCode = activatingCode
            }
        }
    }
    
    deinit {
        print("deinit - RegisterStep3ViewController")
    }
}

extension RegisterStep3ViewController: UITextFieldDelegate {
    
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        
        return (range.location <= Constants.MaxActivatingCodeLength)
    }
    
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        
        return true
    }
}

