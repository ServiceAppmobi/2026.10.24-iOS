//
//  CommunityContactDataVIewController.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 07.04.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//

import Foundation
import SwiftyJSON
import Alamofire
import KeychainSwift

class CommunityContactDataViewController: UIViewController{
    
    @IBOutlet weak var Name: UITextField!
    @IBOutlet weak var Address: UITextField!
   
    @IBOutlet weak var City: UITextField!
    @IBOutlet weak var PostalCode: UITextField!
    @IBOutlet weak var Region: UITextField!
    @IBOutlet weak var Country: UITextField!
    @IBOutlet weak var Phone: UITextField!
    @IBOutlet weak var Email: UITextField!
    @IBOutlet weak var Contact: UITextField!
    @IBOutlet weak var Skype: UITextField!
    @IBOutlet weak var Accountant: UITextField!

    private let designContent = DKContentView()
    private var captions: [String] = []
    private var details: CommunityContactDetails?

    private var legacyFields: [UITextField?] {
        [Name, Address, City, PostalCode, Region, Country, Phone, Email, Contact, Skype, Accountant]
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        captions = legacyCaptions()
        designContent.install(in: view)
        render()
        loadContactData()
    }

    /// The storyboard captions carry the translations for every app language, so reuse them:
    /// each field's caption is the label on its row in the legacy form.
    private func legacyCaptions() -> [String] {
        let fallback = [
            DK.tr("Nazwa", "Name"), DK.tr("Adres", "Address"), DK.tr("Miejscowość", "Town"),
            DK.tr("Kod pocztowy", "Post code"), DK.tr("Województwo", "Province"), DK.tr("Kraj", "Country"),
            DK.tr("Telefon", "Phone"), "E-mail", DK.tr("Kontakt", "Contact"), "Skype", DK.tr("Księgowość", "Accountant")
        ]
        return legacyFields.enumerated().map { index, field in
            guard let field = field, let container = field.superview else { return fallback[index] }
            let label = container.subviews
                .compactMap { $0 as? UILabel }
                .filter { abs($0.frame.midY - field.frame.midY) < 12 && $0.frame.minX < field.frame.minX }
                .first
            let text = (label?.text ?? "").trimmingCharacters(in: CharacterSet(charactersIn: ": ").union(.whitespacesAndNewlines))
            return text.isEmpty ? fallback[index] : text
        }
    }

    private func render() {
        let values = [details?.name, details?.address, details?.city, details?.postalCode, details?.region, details?.country,
                      details?.phone, details?.email, details?.contact, details?.skype, details?.accountant]
        var views: [UIView] = [
            DK.sectionTitle(DK.tr("Dane wspólnoty", "Condominium details"), subtitle: details?.name)
        ]
        for (caption, value) in zip(captions, values) {
            views.append(DKCard([DK.keyValue(caption, value ?? "")], padding: 14, cornerRadius: 16))
        }

        let email = details?.email ?? ""
        let phone = details?.phone ?? ""
        var actions: [UIView] = []
        if !email.isEmpty {
            let copy = DKButton(title: DK.tr("Kopiuj e-mail", "Copy e-mail"), symbol: "doc.on.doc", style: .soft(tint: DK.blue, background: DK.blueSoft), fontSize: 13)
            copy.onTap = { [weak self] in
                guard let self = self else { return }
                UIPasteboard.general.string = email
                DKToast.show(DK.tr("Skopiowano e-mail", "E-mail copied"), in: self)
            }
            actions.append(copy)
        }
        if !phone.isEmpty {
            let call = DKButton(title: NSLocalizedString("Zadzwoń", comment: ""), symbol: "phone", style: .soft(tint: DK.green, background: DK.greenSoft), fontSize: 13)
            call.onTap = { [weak self] in
                guard let self = self else { return }
                ServiceAppContactHelper.callPhone(phone, from: self)
            }
            actions.append(call)
        }
        if !actions.isEmpty {
            views.append(DK.hstack(actions, spacing: 8, distribution: .fillEqually))
        }
        designContent.set(views)
    }
    func loadContactData() {
        if let token = Helper.getToken(), let url = IZURL.communityContactDetailsEndPoint {
            
            LoadingView.cover()
            
            AlamofireSessionManager.sharedInstance.request(url, method: .get, encoding: JSONEncoding.default, headers: ["Authorization" : token, "Content-Type" : ContentType.json])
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
                                    let json = JSON(data)
                                    let contactDetails = CommunityContactDetails(json: json)
                                    self.setContactOnView(details: contactDetails);
                                }
                                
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
        }
    }
    func setContactOnView( details : CommunityContactDetails){
        self.details = details
        render()
    }

}
