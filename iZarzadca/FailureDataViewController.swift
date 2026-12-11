//
//  FailureDataViewController.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 11.04.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//

import UIKit
import KeychainSwift
import Alamofire
import SwiftyJSON
protocol ReloadDelegate : class {
    func reload()
}
class FailureDataViewController: UIViewController, ReloadDelegate, FailureCellProtocol {

 
    var failures = [FailureReport]()
    
    @IBOutlet weak var tableView: UITableView!
    @IBAction func newFilureButton(_ sender: Any) {
    }
    private let designContent = DKContentView()
    private let listStack = DK.vstack([], spacing: 12)
    private var expanded = Set<Int>()
    private weak var legacyNewReportButton: UIButton?

    override func viewDidLoad() {
        super.viewDidLoad()
        // The storyboard button owns the segue to the new-report form; the redesigned button triggers it.
        legacyNewReportButton = view.subviews.compactMap { $0 as? UIButton }.first
        designContent.install(in: view)

        let report = DKButton(title: DK.tr("Zgłoś awarię", "Report failure").uppercased(), symbol: "exclamationmark.triangle", height: 54)
        report.onTap = { [weak self] in self?.legacyNewReportButton?.sendActions(for: .touchUpInside) }
        report.isHidden = (legacyNewReportButton == nil)
        designContent.set([report, listStack])
        renderList()
        loadData();
    }

    private func renderList() {
        listStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        if failures.isEmpty {
            listStack.addArrangedSubview(DKEmptyState(symbol: "checkmark.seal", title: DK.tr("Brak zgłoszeń", "No reports")))
            return
        }
        for (index, failure) in failures.enumerated() {
            listStack.addArrangedSubview(reportCard(failure, index: index))
        }
    }

    private func reportCard(_ failure: FailureReport, index: Int) -> UIView {
        let isOpen = expanded.contains(index)
        var header: [UIView] = [DK.label(failure.title ?? "", size: 14, weight: .bold)]
        if let status = failure.statusCode, !status.isEmpty {
            header.append(DKBadge(status.uppercased(), color: DK.amber, background: DK.amberSoft))
        }
        let created = failure.createDate.map { Helper.dateFormat(Constants.DefaultDateTimeFormat).string(from: $0) } ?? ""
        let meta = [failure.ticket, created].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
        var views: [UIView] = [DK.hstack(header, spacing: 8, alignment: .top)]
        if !meta.isEmpty {
            let metaLabel = DK.label(meta, size: 11, color: DK.muted)
            metaLabel.font = UIFont.monospacedSystemFont(ofSize: 11, weight: .regular)
            views.append(metaLabel)
        }
        if let priority = failure.priority, !priority.isEmpty {
            views.append(DK.label("\(NSLocalizedString("Priorytet", comment: "")): \(priority)", size: 12, color: DK.muted))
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
        views.append(toggle)
        if isOpen {
            let body = DK.padded(DK.label(failure.descriptionValue ?? "—", size: 12, color: DK.text),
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
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if (segue.destination is NewFailureReportViewController)
        {
            let dest =  segue.destination as! NewFailureReportViewController
            dest.delegate = self;
        }
    }
    func showFailureReport(_ failure:FailureReport){
        let errorMessage = failure.descriptionValue
        
        let action = UIAlertAction(title: "OK", style: .default)
        
        let alert = UIAlertController(title: failure.title, message: errorMessage, preferredStyle: .alert)
        
        alert.addAction(action)
        
        self.present(alert, animated: true, completion: nil)
    }
    func reload() {
        loadData()
    }
    func loadData(){
        if let token = Helper.getToken(), let url = IZURL.getFailureReportsEndPoint {
            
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
                                    self.failures.removeAll()
                                    self.expanded.removeAll()
                                    for var bmJson in json.array! {
                                        let bm = FailureReport(json: bmJson)
                                        self.failures.append(bm);
                                        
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

    
    /*
    // MARK: - Navigation

    // In a storyboard-based application, you will often want to do a little preparation before navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        // Get the new view controller using segue.destinationViewController.
        // Pass the selected object to the new view controller.
    }
    */

}
