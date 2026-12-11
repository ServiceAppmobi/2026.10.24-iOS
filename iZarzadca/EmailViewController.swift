//
//  EmailViewController.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 12.05.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//

import UIKit
import KeychainSwift
import Alamofire
import SwiftyJSON

class EmailViewController: UIViewController, EmailCellProtocol {

    var emails = [Email]()
    
    @IBOutlet weak var tableView: UITableView!
    private let designContent = DKContentView()
    private let countLabel = DK.label("", size: 12, weight: .bold, color: DK.muted)
    private let searchField = DKSearchField(placeholder: DK.tr("Szukaj wiadomości…", "Search messages…"))
    private let listStack = DK.vstack([], spacing: 12)

    override func viewDidLoad() {
        super.viewDidLoad()
        designContent.install(in: view)
        searchField.onChange = { [weak self] _ in self?.renderList() }
        designContent.set([searchField, countLabel, listStack])
        renderList()
        loadData()
    }

    private func renderList() {
        let query = searchField.text.trimmingCharacters(in: .whitespaces).lowercased()
        let visible = emails.filter { mail in
            query.isEmpty || [mail.topic, mail.emailFrom, mail.emailTo].compactMap { $0 }.joined(separator: " ").lowercased().contains(query)
        }
        countLabel.text = String(format: DK.tr("%d wiadomości", "%d messages"), visible.count)
        listStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        if visible.isEmpty {
            listStack.addArrangedSubview(DKEmptyState(symbol: "tray", title: DK.tr("Brak wiadomości", "No messages")))
            return
        }
        for mail in visible {
            listStack.addArrangedSubview(mailCard(mail))
        }
    }

    private func mailCard(_ mail: Email) -> UIView {
        let received = mail.createAt.map { Helper.dateFormat(Constants.DefaultDateTimeFormat).string(from: $0) } ?? "—"
        func caption(_ key: String) -> String {
            NSLocalizedString(key, comment: "").trimmingCharacters(in: CharacterSet(charactersIn: ": "))
        }
        let row = DKRow(
            title: mail.topic ?? "",
            subtitle: "\(caption("Od: ")): \(mail.emailFrom ?? "")\n\(caption("Do: ")): \(mail.emailTo ?? "")",
            showsChevron: true
        )
        row.titleLabel.font = DK.font(13, .bold)
        row.subtitleLabel.font = DK.font(11)
        row.subtitleLabel.numberOfLines = 0
        row.onTap = { [weak self] in self?.showEmail(mail) }
        let footer = DK.label("\(caption("Otrzymano: ")): \(received)", size: 11, color: DK.faint)
        return DKCard([row, footer], padding: 14, spacing: 2)
    }

    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        // Dispose of any resources that can be recreated.
    }
    
    func loadData(){
        if let token = Helper.getToken(), let url = IZURL.getEmails {
            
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
                                    for var bmJson in json.array! {
                                        let bm = Email(json: bmJson)
                                        self.emails.append(bm);
                                        
                                    }
                                    self.renderList()
                                    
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
    var currentEmail : Email?
    func showEmail(_ email:Email) {
        currentEmail = email
        self.performSegue(withIdentifier: "showEmailMessage", sender: self)
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.destination is EmailMessageViewController {
            if let destVC  = segue.destination as? EmailMessageViewController {
                if let mail = self.currentEmail {
                    destVC.fillEmail(mail)
                }
            }
        }
    }
}
