//
//  RegisterStep4ViewController.swift
//  iZarzadca
//
//  Created by Borowko, Lukasz on 19.03.2016.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import UIKit

class RegisterStep4ViewController: UIViewController {

    var phoneNumber:String = ""
    var login: String = ""
    var activatingCode: String = ""
    var password:String = ""
    
    @IBOutlet private weak var passwordField: UITextField!
    @IBOutlet private weak var confirmedPasswordField: UITextField!    
    @IBOutlet private weak var passwordConfirmationButton: UIButton! {
        didSet { passwordConfirmationButton.layer.cornerRadius = Constants.DefaultCornerRadius }
    }
    
    @IBAction private func savePassword(_ sender: UIButton) {

        password = passwordField.text ?? ""
        
        if let message = Validator.validateNewPasswordProcess(newPassword1:passwordField.text, newPassword2:confirmedPasswordField.text) {
            
            let alert = Helper.standardAlert(message)
            self.present(alert, animated: true, completion: nil)
        } else {
        
            performSegue(withIdentifier: SegueIdentifier.RegisterStep5.rawValue, sender: self)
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
        navigationItem.title = NSLocalizedString("Rejestracja użytkownika", comment: "Tytul okienka do rejestracji użytkownika. Krok 4")
        navigationItem.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: self, action: #selector(self.goBackToPreviousController(_:)))
    }

    //MARK: - Navigation

    //In a storyboard-based application, you will often want to do a little preparation before navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let identifier = segue.identifier , identifier == SegueIdentifier.RegisterStep5.rawValue {
            if let rs5vc = segue.destination as? RegisterStep5ViewController {
                rs5vc.login = login
                rs5vc.phoneNumber = phoneNumber
                rs5vc.password = password
                rs5vc.activatingCode = activatingCode
            }
        }
    }
    
    deinit {
        print("deinit - RegisterStep4ViewController")
    }
}

extension RegisterStep4ViewController : UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        
        return true
    }
}
