//
//  NewFailureReportViewController.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 12.04.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//

import UIKit
import SwiftyJSON
import Alamofire
import KeychainSwift

class NewFailureReportViewController: UIViewController {

    var failureSubjects = [FailureSubject]();
    var delegate : ReloadDelegate?;
    @IBOutlet weak var titleText: UITextField!
    @IBOutlet weak var categoryPicker: UIPickerView!
    @IBOutlet weak var contentText: UITextView!
    @IBOutlet weak var createFailureReportButton: UIButton!
    private let designContent = DKContentView()
    @IBAction func cancelButton(_ sender: Any) {
        self.dismiss(animated: true, completion: nil )
    }
    @IBOutlet weak var scrollFromBottomConstraint: NSLayoutConstraint!
    @IBAction func unwindBack(segue: UIStoryboardSegue) {}
    @IBAction func createFailureReport(_ sender: Any) {
        
        var title = Helper.trim(titleText.text)
        let description = Helper.trim(contentText.text)
        let selectedIdx  = categoryPicker.selectedRow(inComponent: 0)
        let subject = failureSubjects[selectedIdx];
        
        guard description.characters.count >= Constants.MinDescriptionLength else {
            let desscriptionMessage = NSLocalizedString("Opis awarii musi mieć co najmniej %d znaków.", comment: "")
            let message =  String.localizedStringWithFormat(desscriptionMessage, Constants.MinDescriptionLength)
            let alert = Helper.standardAlert(message)
            self.present(alert, animated: true, completion: nil)
            return
        }
        
        if title.characters.count == 0 {
            title = subject.title!;
        }
        
        let report = FailureReport()
        report.title = title;
        report.descriptionValue = description;
        report.id = subject.id;
        self.createReport(report);
    }
    
    func registerForKeyboardNotifications() {
        NotificationCenter.default.addObserver(self, selector: #selector(self.keyboardWasShown), name: UIResponder.keyboardDidShowNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(self.keyboardWillBeHidden), name: UIResponder.keyboardWillHideNotification, object: nil)
    }
  
    @objc func keyboardWasShown(_ aNotification: Notification) {
        
        if let keyboardSize = (aNotification.userInfo?[UIResponder.keyboardFrameBeginUserInfoKey] as? NSValue)?.cgRectValue {
            
            UIView.animate(withDuration: 0.3, animations: {
                self.scrollFromBottomConstraint.constant = keyboardSize.height-50 //-banner heigh
            })
        }
    }
    @objc func keyboardWillBeHidden(_ aNotification: Notification) {
        if let keyboardSize = (aNotification.userInfo?[UIResponder.keyboardFrameBeginUserInfoKey] as? NSValue)?.cgRectValue {
            scrollFromBottomConstraint.constant=0
        }
    }
    override func viewDidLoad() {
        super.viewDidLoad()
        registerForKeyboardNotifications()
        buildDesign()
        loadCategories()
        // Do any additional setup after loading the view.
    }

    // MARK: - Design (white rounded cards + gradient REPORT, like Meters/Finances)
    // Presentation only: the storyboard inputs, picker and actions are reused
    // unchanged, so validation and submission behave exactly as before.

    private func buildDesign() {
        overrideUserInterfaceStyle = .light
        // Keep the storyboard's (already localised) captions and button titles.
        let captions = allLabels(in: view).compactMap { $0.text }.filter { !$0.isEmpty }
        let reportTitle = createFailureReportButton.title(for: .normal)
            ?? DK.tr("Zgłoś", "Report").uppercased()
        let cancelTitle = allButtons(in: view)
            .first { $0 !== createFailureReportButton }?.title(for: .normal)
            ?? DK.tr("Anuluj", "Cancel").uppercased()

        designContent.install(in: view)

        styleSubjectField()
        styleCategoryPicker()
        styleContentField()

        let cancel = DKButton(title: cancelTitle,
                              style: .soft(tint: DK.blue, background: .white), height: 54)
        cancel.layer.borderWidth = 1
        cancel.layer.borderColor = DK.blue.cgColor
        cancel.onTap = { [weak self] in self?.cancelButton(self as Any) }

        let report = DKButton(title: reportTitle, height: 54)
        report.onTap = { [weak self] in self?.createFailureReport(self as Any) }

        designContent.set([
            DKCard([DK.field(captions[safe: 0] ?? DK.tr("Tytuł", "Subject"), titleText)]),
            DKCard([DK.field(captions[safe: 1] ?? DK.tr("Kategoria", "Category"), categoryPicker)]),
            DKCard([DK.field(captions[safe: 2] ?? DK.tr("Treść", "Content"), contentText)]),
            DK.hstack([cancel, report], spacing: 10, distribution: .fillEqually)
        ])
    }

    /// Moves a storyboard input into the redesigned layout, dropping its
    /// storyboard constraints (the card stack positions it now).
    private func adopt(_ input: UIView, height: CGFloat) {
        input.removeFromSuperview()
        input.isHidden = false
        NSLayoutConstraint.deactivate(input.constraints)
        input.translatesAutoresizingMaskIntoConstraints = false
        input.heightAnchor.constraint(equalToConstant: height).isActive = true
    }

    private func styleSubjectField() {
        adopt(titleText, height: 48)
        titleText.font = DK.font(14, .semibold)
        titleText.textColor = DK.ink
        titleText.backgroundColor = .white
        titleText.layer.cornerRadius = 16
        titleText.layer.borderWidth = 1
        titleText.layer.borderColor = DK.line.cgColor
        titleText.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: 1))
        titleText.leftViewMode = .always
        titleText.rightView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: 1))
        titleText.rightViewMode = .always
    }

    private func styleCategoryPicker() {
        adopt(categoryPicker, height: 126)
        categoryPicker.backgroundColor = DK.soft
        categoryPicker.layer.cornerRadius = 16
        categoryPicker.layer.borderWidth = 1
        categoryPicker.layer.borderColor = DK.line.cgColor
        categoryPicker.clipsToBounds = true
    }

    private func styleContentField() {
        adopt(contentText, height: 160)
        contentText.font = DK.font(14, .medium)
        contentText.textColor = DK.ink
        contentText.backgroundColor = .white
        contentText.layer.cornerRadius = 16
        contentText.layer.borderWidth = 1
        contentText.layer.borderColor = DK.line.cgColor
        contentText.textContainerInset = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
    }

    private func allLabels(in root: UIView) -> [UILabel] {
        root.subviews.flatMap { view -> [UILabel] in
            (view as? UILabel).map { [$0] } ?? allLabels(in: view)
        }
    }

    private func allButtons(in root: UIView) -> [UIButton] {
        root.subviews.flatMap { view -> [UIButton] in
            (view as? UIButton).map { [$0] } ?? allButtons(in: view)
        }
    }
    
    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        // Dispose of any resources that can be recreated.
    }
    
   
        
    
    func createReport(_ report:FailureReport) {
        
        
        if let token = Helper.getToken(),
            let url = IZURL.newFailureReport {
            
            LoadingView.cover()
            let id : String? = report.id;
            let title : String? = report.title;
            let descr : String? = report.descriptionValue;
            
            let headers = ["Authorization" : token, "Content-Type" : ContentType.xwwwForm,"Culture": "pl-PL"]
            let parameters = ["subjectId" : id!, "title" : title!, "description": descr!]
            ////TODO: works only with pl-PL culture
            AlamofireSessionManager.sharedInstance.request(url, method: .post, parameters: parameters,  headers: headers)
                
                .responseString { response in
                    debugPrint(response)
                    guard response.result.isSuccess else {
                        let alert = Helper.standardAlert(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage)
                        
                        self.present(alert, animated: true, completion: nil)
                        
                        LoadingView.hide()
                        return
                    }
                    
                    
                    if let statusCode = response.response?.statusCode {
                        
                        if let httpCode = HTTPStatusCode(rawValue: statusCode) {
                            switch httpCode {
                            case .ok, .noContent :
                                
                                LoadingView.hide()
                                
                                let action = UIAlertAction(title: "OK", style: .default) { [weak weakSelf = self] (_: UIAlertAction!) in
                                    //weakSelf?.performSegue(withIdentifier: SegueIdentifier.RateFinishedOrder.rawValue, sender: cell)
                                 
                                    self.dismiss(animated: true, completion: {
                                        self.delegate!.reload();
                                    } )
                                }
                                
                                let alert = UIAlertController(title: NSLocalizedString("Komunikat", comment: ""), message: NSLocalizedString("Zgłoszenie zostało przyjęte", comment: ""), preferredStyle: .alert)
                                
                                alert.addAction(action)
                                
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
    func loadCategories()
    {
        if let token = Helper.getToken(), let url = IZURL.getFailureSubjects {
            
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
                                        let bm = FailureSubject(json: bmJson)
                                        self.failureSubjects.append(bm);
                                        
                                    }
                                    self.categoryPicker.dataSource = self;
                                    self.categoryPicker.delegate = self;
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
extension NewFailureReportViewController : UIPickerViewDataSource,UIPickerViewDelegate {
    
    func numberOfComponents(in pickerView: UIPickerView) -> Int {
        return 1;
    }
    
    func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
        return failureSubjects.count;
    }
    func pickerView(_ pickerView: UIPickerView, titleForRow row: Int, forComponent component: Int) -> String? {
        return failureSubjects[row].title;
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
