//
//  ViewController.swift
//  iZarzadca
//
//  Created by Lukasz Borowko on 29/11/16.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import UIKit

class ResetPasswordViewController: UIViewController {

    @IBOutlet private weak var resetPasswordButton:UIButton! {
        didSet {
            resetPasswordButton.layer.borderColor = Constants.BrandColor.cgColor
            resetPasswordButton.setTitleColor(UIColor.white, for: .normal)
            resetPasswordButton.backgroundColor = Constants.BrandColor
            resetPasswordButton.contentEdgeInsets = Constants.DefaultUIEdgeInsets
            resetPasswordButton.layer.cornerRadius = Constants.DefaultCornerRadius
        }
    }
    
    @IBOutlet private weak var cancelButton:UIButton! {
        didSet {
            cancelButton.layer.borderColor = Constants.BrandColor.cgColor
            cancelButton.setTitleColor(Constants.BrandColor, for: .normal)
            cancelButton.layer.borderWidth = Constants.CellButtonBorderWidth
            cancelButton.contentEdgeInsets = Constants.DefaultUIEdgeInsets
            cancelButton.layer.cornerRadius = Constants.DefaultCornerRadius
        }
    }
    
    @IBOutlet fileprivate weak var emailTextField:UITextField!
    
    @IBAction private func resetPassword(_ sender: UIButton) {
        
        let email = Helper.trim(emailTextField.text)
        
        if let message = Validator.validate(email:email) {
            let alert = Helper.standardAlert(message)
            self.present(alert, animated: true, completion: nil)
        } else {
        
            //TODO sparawdzenie czy istnieje endpoint
            
            //let headers = ["Content-Type" : ContentType.json]
            //let parameters = ["email" : email]
        }
    }
    
    @IBAction private func cancel(_ sender: UIButton) {
        dismiss(animated: true, completion: nil)
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()

        hideKeyboardWhenTappedAround()
    }
}



extension ResetPasswordViewController : UITextFieldDelegate {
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
                
            case emailTextField:
                return text.characters.count < Constants.MaxEmailAddressLength
                
            default:
                break
            }
            
        } else { return false }
        
        return true
    }

}
