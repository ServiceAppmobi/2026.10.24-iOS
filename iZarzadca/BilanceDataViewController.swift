//
//  BilanceDataViewController.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 10.04.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//

import UIKit
import SwiftyJSON
import KeychainSwift
import Alamofire

class BilanceDataViewController: UIViewController {

    @IBOutlet weak var Balance: UILabel!
    @IBOutlet weak var Billed: UILabel!
    @IBOutlet weak var BillDateLabel: UILabel!
    @IBOutlet weak var PaymentDateLabel: UILabel!
    private let designContent = DKContentView()
    private var details: BalanceDetails?

    override func viewDidLoad() {
        super.viewDidLoad()
        designContent.install(in: view)
        render()
        getRentInfo();
    }

    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        // Dispose of any resources that can be recreated.
    }
    
    func getRentInfo()  {
        if let token = Helper.getToken(), let url = IZURL.getRentBalanceEndPoint {
            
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
                                
                                    let balanceDetails = BalanceDetails(object: data)
                                    self.setBalanceData(details: balanceDetails);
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
    func setBalanceData(details: BalanceDetails)  {
        self.details = details
        render()
    }

    private func render() {
        let balance = details?.balance ?? "—"
        let hero = DKGradientView(cornerRadius: 24)
        let caption = UILabel()
        caption.attributedText = NSAttributedString(
            string: DK.tr("Saldo lokalu", "Apartment balance").uppercased(),
            attributes: [.kern: 1.4, .font: DK.font(11, .bold), .foregroundColor: UIColor.white.withAlphaComponent(0.8)]
        )
        var heroViews: [UIView] = [caption, DK.label(balance, size: 34, weight: .bold, color: .white, lines: 1)]
        if balance.hasPrefix("-") {
            let badge = DKBadge(DK.tr("Niedopłata", "Amount due"), color: DK.red, background: .white)
            heroViews.append(DK.hstack([badge, DK.spacer()]))
        }
        let heroStack = DK.vstack(heroViews, spacing: 8)
        heroStack.translatesAutoresizingMaskIntoConstraints = false
        hero.addSubview(heroStack)
        NSLayoutConstraint.activate([
            heroStack.topAnchor.constraint(equalTo: hero.topAnchor, constant: 20),
            heroStack.bottomAnchor.constraint(equalTo: hero.bottomAnchor, constant: -20),
            heroStack.leadingAnchor.constraint(equalTo: hero.leadingAnchor, constant: 20),
            heroStack.trailingAnchor.constraint(equalTo: hero.trailingAnchor, constant: -20)
        ])

        func date(_ value: Date?) -> String {
            value.map { Helper.dateFormat(Constants.ShordDateFormat).string(from: $0) } ?? "—"
        }
        func tile(_ title: String, _ value: String) -> UIView {
            let box = DK.padded(DK.vstack([
                DK.label(title, size: 11, weight: .bold, color: DK.faint),
                DK.label(value, size: 13, weight: .bold)
            ], spacing: 4), UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12))
            box.backgroundColor = DK.soft
            box.layer.cornerRadius = 16
            return box
        }
        let lastRent = details?.lastRent
        let advance = DKCard([
            DK.hstack([
                DK.label(DK.tr("Ostatnie naliczenie", "Last advance pay"), size: 15, weight: .bold),
                DK.spacer(),
                DK.label(lastRent?.amount ?? "—", size: 17, weight: .bold, color: DK.blue, lines: 1)
            ]),
            DK.hstack([
                tile(NSLocalizedString("Wystawiona", comment: ""), date(lastRent?.createDate)),
                tile(NSLocalizedString("Termin płatności", comment: ""), date(lastRent?.paymentDate))
            ], spacing: 8, alignment: .fill, distribution: .fillEqually)
        ], spacing: 12)

        designContent.set([hero, advance])
    }
}
