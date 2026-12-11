//
//  BoardInfoViewController.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 07.04.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//

import Foundation
import Alamofire
import SwiftyJSON
import KeychainSwift

class BoardContactDataViewController: UIViewController, BoardMemberCellProtocol {
    var tableViewMessageText = TableViewMessage.EmptyBoard
    
    fileprivate lazy var boardMembers = [BoardMember]()
    @IBOutlet weak var tableView: UITableView!
    
    private let designContent = DKContentView()
    private let countLabel = DK.label("", size: 12, color: DK.muted)
    private let searchField = DKSearchField(placeholder: DK.tr("Szukaj członków…", "Search members…"))
    private let roleChips = DKChipBar(titles: [DK.tr("Wszystkie role", "All roles")])
    private let listStack = DK.vstack([], spacing: 12)
    private var roles: [String] = []
    private var expanded = Set<Int>()

    override func viewDidLoad() {
        super.viewDidLoad()
        designContent.install(in: view)
        searchField.onChange = { [weak self] _ in self?.renderList() }
        roleChips.onChange = { [weak self] _ in self?.renderList() }
        // Search and filters stay in place while typing; only the list below is rebuilt.
        designContent.set([
            DK.vstack([DK.label(DK.tr("Członkowie zarządu", "Board members"), size: 20, weight: .bold), countLabel], spacing: 2),
            searchField,
            roleChips,
            listStack
        ])
        renderList()
        getBoardMembers()
    }

    private func reloadRoles() {
        var seen = Set<String>()
        roles = boardMembers.compactMap { $0.position }.filter { !$0.isEmpty && seen.insert($0).inserted }
        roleChips.setTitles([DK.tr("Wszystkie role", "All roles")] + roles)
        roleChips.isHidden = roles.count < 2
    }

    private func renderList() {
        let query = searchField.text.trimmingCharacters(in: .whitespaces).lowercased()
        let role = roleChips.selectedIndex > 0 && roleChips.selectedIndex <= roles.count ? roles[roleChips.selectedIndex - 1] : nil
        let visible = boardMembers.enumerated().filter { _, member in
            let haystack = [member.fullName, member.position, member.email, member.phone].compactMap { $0 }.joined(separator: " ").lowercased()
            return (query.isEmpty || haystack.contains(query)) && (role == nil || member.position == role)
        }
        countLabel.text = String(format: DK.tr("%d osób", "%d members"), visible.count)

        listStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        if visible.isEmpty {
            listStack.addArrangedSubview(DKEmptyState(
                symbol: "person.2",
                title: DK.tr("Nie znaleziono osób", "No members found"),
                subtitle: boardMembers.isEmpty ? nil : DK.tr("Spróbuj innego wyszukiwania lub roli.", "Try another search or role filter.")
            ))
            return
        }
        for (index, member) in visible {
            listStack.addArrangedSubview(memberCard(member, index: index))
        }
    }

    private func memberCard(_ member: BoardMember, index: Int) -> UIView {
        let isOpen = expanded.contains(index)
        let name = member.fullName ?? ""
        let toggle = DKButton(
            title: NSLocalizedString("Szczegóły", comment: "").uppercased(),
            symbol: isOpen ? "chevron.up" : "chevron.down",
            style: .soft(tint: DK.ink, background: DK.soft), height: 34, fontSize: 11
        )
        toggle.onTap = { [weak self] in
            guard let self = self else { return }
            if !self.expanded.insert(index).inserted { self.expanded.remove(index) }
            self.renderList()
        }
        toggle.setContentHuggingPriority(.required, for: .horizontal)
        toggle.setContentCompressionResistancePriority(.required, for: .horizontal)
        let labels = DK.vstack([
            DK.label(name, size: 14, weight: .bold, lines: 2),
            DK.label(member.position ?? "", size: 12, color: DK.muted, lines: 2)
        ], spacing: 1)
        let card = DKCard([DK.hstack([DKIconTile(initials: DK.initials(name)), labels, toggle], spacing: 12)])
        guard isOpen else { return card }

        let email = member.email ?? ""
        let phone = member.phone ?? ""
        let info = DK.vstack([
            DK.keyValue(NSLocalizedString("Email", comment: ""), email, keyWidth: 64),
            DK.keyValue(NSLocalizedString("Telefon", comment: ""), phone, keyWidth: 64)
        ], spacing: 6)
        let infoBox = DK.padded(info, UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12))
        infoBox.backgroundColor = DK.soft
        infoBox.layer.cornerRadius = 14
        card.add(infoBox)

        var actions: [UIView] = []
        if !phone.isEmpty {
            let call = DKButton(title: NSLocalizedString("Zadzwoń", comment: ""), symbol: "phone", style: .soft(tint: DK.blue, background: DK.blueSoft), height: 42, fontSize: 12)
            call.onTap = { [weak self] in
                guard let self = self else { return }
                ServiceAppContactHelper.callPhone(phone, from: self)
            }
            actions.append(call)
        }
        if !email.isEmpty, let url = URL(string: "mailto:\(email)") {
            let mail = DKButton(title: NSLocalizedString("Wyslij email", comment: ""), symbol: "envelope", style: .soft(tint: DK.ink, background: DK.tile), height: 42, fontSize: 12)
            mail.onTap = { UIApplication.shared.open(url) }
            actions.append(mail)
        }
        if !actions.isEmpty {
            card.add(DK.hstack(actions, spacing: 8, distribution: .fillEqually))
        }
        return card
    }
    func getBoardMembers(){
        if let token = Helper.getToken(), let url = IZURL.communityBoardMemebersEndPoint {
            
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
                                        let bm = BoardMember(json: bmJson)
                                        self.boardMembers.append(bm);
                                    }
                                    self.reloadRoles()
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
    func showBoardMemberDetails(_ boardMember:BoardMember){
        let alert = UIAlertController(title: NSLocalizedString("Komunikat", comment: ""), message: boardMember.fullName, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: NSLocalizedString("Wyslij email", comment: ""), style: .default, handler: { (action) in
            let url = URL(string: "mailto:\(boardMember.email ?? "")");
            UIApplication.shared.open(url!, options: [:], completionHandler: { (r) in
                
            })
        }))
        alert.addAction(UIAlertAction(title: NSLocalizedString("Zadzwoń", comment: ""), style: .default, handler: { [weak self] _ in
            guard let self = self else { return }
            ServiceAppContactHelper.callPhone(boardMember.phone ?? "", from: self)
        }))
        alert.addAction(UIAlertAction(title: NSLocalizedString("Anuluj", comment: ""), style: .cancel, handler: { (action) in
                 }))
        self.present(alert, animated: true, completion: nil)
    }
}
