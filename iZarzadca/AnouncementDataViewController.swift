//
//  AnouncementDataViewController.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 11.04.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//

import UIKit
import SwiftyJSON
import KeychainSwift
import Alamofire

class AnouncementDataViewController: UIViewController, AnnouncementCellProtocol {

    @IBOutlet weak var tableView: UITableView!
    var announcements = [Announcement]()
    
    private let designContent = DKContentView()
    private let searchField = DKSearchField(placeholder: DK.tr("Szukaj ogłoszeń…", "Search announcements…"))
    private let listStack = DK.vstack([], spacing: 12)
    private var expanded = Set<Int>()

    override func viewDidLoad() {
        super.viewDidLoad()
        designContent.install(in: view)
        searchField.onChange = { [weak self] _ in self?.renderList() }
        designContent.set([
            DK.label(DK.tr("Ogłoszenia", "Announcements"), size: 18, weight: .bold),
            searchField,
            listStack
        ])
        renderList()
        loadData()
    }

    private func renderList() {
        let query = searchField.text.trimmingCharacters(in: .whitespaces).lowercased()
        let visible = announcements.enumerated().filter { _, item in
            query.isEmpty || [item.name, item.messageBody].compactMap { $0 }.joined(separator: " ").lowercased().contains(query)
        }
        listStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        if visible.isEmpty {
            listStack.addArrangedSubview(DKEmptyState(symbol: "megaphone", title: DK.tr("Brak ogłoszeń", "No announcements")))
            return
        }
        for (index, item) in visible {
            listStack.addArrangedSubview(announcementCard(item, index: index))
        }
    }

    private func announcementCard(_ item: Announcement, index: Int) -> UIView {
        let isOpen = expanded.contains(index)
        func date(_ value: Date?) -> String {
            value.map { Helper.dateFormat(Constants.DefaultDateTimeFormat).string(from: $0) } ?? "—"
        }
        var meta = "\(NSLocalizedString("Data utworzenia", comment: "")): \(date(item.createDate)) · \(NSLocalizedString("Ważne do", comment: "")): \(date(item.validUntil))"
        if let community = item.community, !community.isEmpty {
            meta += "\n\(community)"
        }
        let toggle = DKButton(
            title: NSLocalizedString("Szczegóły", comment: "").uppercased(),
            symbol: isOpen ? "chevron.up" : "chevron.down",
            style: .soft(tint: DK.ink, background: DK.soft), height: 40, fontSize: 12
        )
        toggle.onTap = { [weak self] in
            guard let self = self else { return }
            if !self.expanded.insert(index).inserted { self.expanded.remove(index) }
            self.renderList()
        }
        var views: [UIView] = [
            DK.label(item.name ?? "", size: 14, weight: .bold),
            DK.label(meta, size: 11, color: DK.muted),
            toggle
        ]
        if isOpen {
            let body = DK.padded(DK.label(item.messageBody ?? "—", size: 12, color: DK.text),
                                 UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12))
            body.backgroundColor = DK.soft
            body.layer.cornerRadius = 14
            views.append(body)
        }
        return DKCard(views, spacing: 8)
    }

    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        // Dispose of any resources that can be recreated.
    }
    
    func showAnnouncement(_ announcement:Announcement)
    {
        let errorMessage = announcement.messageBody
        
        let action = UIAlertAction(title: "OK", style: .default)
        
        let alert = UIAlertController(title: announcement.name, message: errorMessage, preferredStyle: .alert)
        
        alert.addAction(action)
        
        self.present(alert, animated: true, completion: nil)

    }
    func loadData(){
        if let token = Helper.getToken(), let url = IZURL.getAnnouncements {
            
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
                                        let bm = Announcement(json: bmJson)
                                        self.announcements.append(bm);
                                        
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


}
