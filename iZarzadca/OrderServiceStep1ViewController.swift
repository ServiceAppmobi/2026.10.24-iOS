    //
//  OrderServiceStep1.swift
//  iZarzadca
//
//  Created by Borowko, Lukasz on 13.06.2016.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import UIKit
import Alamofire
import SwiftyJSON
import DropDown
import KeychainSwift
import AVKit
import AVFoundation

class OrderServiceStep1ViewController: UIViewController  {
    
    var token:String?
    
    var serviceDropDown = DropDown()
    let serviceGroupDropDown = DropDown()
    var serviceId:String?
    var serviceGroupName:String?
    var serviceName:String?
    
    var services = [String:String]()
    var serviceGroups = [String:String]()
    
    
    
    @IBOutlet private weak var bannerView: UIView!

    @IBOutlet private weak var rightMenuButton: UIBarButtonItem!
    
    @IBOutlet private weak var serviceGroupButton: UIButton! {
        didSet {
            serviceGroupButton.layer.cornerRadius = Constants.DefaultCornerRadius
            serviceGroupButton.contentEdgeInsets = Constants.DefaultUIEdgeInsets
        }
    }

    @IBOutlet private weak var serviceButton: UIButton! {
        didSet {
            serviceButton.layer.cornerRadius = Constants.DefaultCornerRadius
            serviceButton.contentEdgeInsets = Constants.DefaultUIEdgeInsets
        }
    }

    @IBOutlet private weak var goForwardButton: UIButton! {
        didSet { goForwardButton.layer.cornerRadius = Constants.DefaultCornerRadius }
    }
    
    
    @IBAction func goForward(_ sender: UIButton) {
        //serviceGroup
        serviceGroupName = serviceGroupButton.titleLabel?.text ?? ""
        
        guard serviceGroups.keys.contains(serviceGroupName!) else {
            
            let alert = Helper.standardAlert(NSLocalizedString("Wybierz grupę usług", comment: ""))
            present(alert, animated: true, completion: nil)
            //self.present(alert, animated: true, completion: nil)

            return
        }
    
        
        //service
        serviceName = serviceButton.titleLabel?.text ?? ""
        
        guard services.keys.contains(serviceName!) else {
            
            let alert = Helper.standardAlert(NSLocalizedString("Wybierz rodzaj usług", comment: ""))
            present(alert, animated: true, completion: nil)
            
            return
        }
        
        serviceId = services[serviceName!]

        performSegue(withIdentifier:SegueIdentifier.OrderServiceStep2.rawValue, sender: self)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationItem.title = NSLocalizedString("Zamówienie zlecenia", comment: "Tytul okienka do zamówienia zlecenia. Krok 1")
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        view.backgroundColor = ServiceTheme.androidInputBg
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if let btn = goForwardButton {
            ServiceTheme.refreshAndroidGradientFrame(btn)
        }
        let m = ResponsiveMetrics.forView(view)
        if m != lastMetrics {
            lastMetrics = m
            groupHeightConstraint?.constant = m.inputHeight
            serviceHeightConstraint?.constant = m.inputHeight
            nextHeightConstraint?.constant = m.primaryButtonHeight
            modernNextButton.layer.cornerRadius = m.buttonCornerRadius
            for c in horizontalLeadingConstraints { c.constant = m.horizontalMargin }
            for c in horizontalTrailingConstraints { c.constant = -m.horizontalMargin }
            serviceGroupDropDown.bottomOffset = CGPoint(x: 0, y: m.inputHeight + 2)
            serviceDropDown.bottomOffset = CGPoint(x: 0, y: m.inputHeight + 2)
            renderSelectedProductCard()
        }
    }
    
    private let modernGroupButton = UIButton(type: .system)
    private let modernServiceButton = UIButton(type: .system)
    private let modernNextButton = ServiceTheme.makeAndroidGradientButton(title: NSLocalizedString("Dalej", comment: ""), height: 50)
    private var selectedProductCard: ProductCard!
    private var lastMetrics: ResponsiveMetrics?
    private var nextHeightConstraint: NSLayoutConstraint?
    private var groupHeightConstraint: NSLayoutConstraint?
    private var serviceHeightConstraint: NSLayoutConstraint?
    private var horizontalLeadingConstraints: [NSLayoutConstraint] = []
    private var horizontalTrailingConstraints: [NSLayoutConstraint] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ServiceTheme.androidInputBg

        NotificationCenter.default.addObserver(self, selector: #selector(LoadServiceGroups), name: UIApplication.willEnterForegroundNotification, object: nil)

        buildAndroidStep1UI()
        Helper.AssignRevealMenuButton(self, menuButton: rightMenuButton, buttonBlueColor: true)

        if let token = Helper.getToken() {
            self.token = token
            
            serviceGroupDropDown.selectionAction = { [unowned self] (index, item) in
                self.serviceGroupButton.setTitle(item, for: .normal)
                self.modernGroupButton.setTitle(item, for: .normal)
                self.modernGroupButton.setTitleColor(ServiceTheme.androidText1, for: .normal)
                let servicePlaceholder = NSLocalizedString("Rodzaj usługi", comment: "")
                self.serviceButton.setTitle(servicePlaceholder, for: .normal)
                self.modernServiceButton.setTitle(servicePlaceholder, for: .normal)
                self.modernServiceButton.setTitleColor(ServiceTheme.androidGrey1, for: .normal)
                self.serviceGroupName = item
                self.serviceName = nil
                self.renderSelectedProductCard()

                let serviceGroup = item
                
                guard self.serviceGroups.keys.contains(item) else {
                    print("Selected value doesn't exist in table")
                    return
                }
                
                if let serviceGroupId = self.serviceGroups[serviceGroup] {
                    self.LoadServices(serviceGroupId)
                }
            }
            
            serviceGroupDropDown.anchorView = modernGroupButton
            serviceGroupDropDown.bottomOffset = CGPoint(x: 0, y: 56)
            serviceGroupDropDown.textFont = ServiceTheme.regularFont(14)
            serviceGroupDropDown.textColor = ServiceTheme.androidText1
            serviceGroupDropDown.backgroundColor = ServiceTheme.m3Surface
            serviceGroupDropDown.cornerRadius = 10

            serviceDropDown.selectionAction = { [unowned self] (index, item) in
                self.serviceButton.setTitle(item, for: .normal)
                self.modernServiceButton.setTitle(item, for: .normal)
                self.modernServiceButton.setTitleColor(ServiceTheme.androidText1, for: .normal)
                self.serviceName = item
                self.renderSelectedProductCard()
            }
            serviceDropDown.anchorView = modernServiceButton
            serviceDropDown.bottomOffset = CGPoint(x: 0, y: 56)
            serviceDropDown.textFont = ServiceTheme.regularFont(14)
            serviceDropDown.textColor = ServiceTheme.androidText1
            serviceDropDown.backgroundColor = ServiceTheme.m3Surface
            serviceDropDown.cornerRadius = 10

            LoadServiceGroups()
        }
    }

    private func renderSelectedProductCard() {
        guard let card = selectedProductCard else { return }
        let m = ResponsiveMetrics.forView(view)
        if let name = serviceName, !name.isEmpty, services.keys.contains(name) {
            card.isHidden = false
            card.render(state: ProductCard.State(
                id: services[name] ?? name,
                title: name,
                subtitle: serviceGroupName,
                badgeText: NSLocalizedString("WYBRANA USŁUGA", comment: ""),
                leadingSymbolName: "checkmark.seal.fill",
                isSelected: true,
                showsSelectionIndicator: true,
                accentColor: ServiceTheme.androidMain,
                metrics: m
            ))
        } else {
            card.isHidden = true
        }
    }

    private func buildAndroidStep1UI() {
        let m = ResponsiveMetrics.forView(view)
        // Hide legacy storyboard subviews while preserving all IBOutlets & segues
        view.subviews.forEach { $0.isHidden = true }
        view.backgroundColor = ServiceTheme.androidInputBg

        let stepTitle = UILabel()
        stepTitle.text = NSLocalizedString("Krok 1 z 5", comment: "")
        stepTitle.font = ServiceTheme.boldFont(m.fontSize(20))
        stepTitle.textColor = ServiceTheme.androidText1
        stepTitle.translatesAutoresizingMaskIntoConstraints = false

        let stepSubtitle = UILabel()
        stepSubtitle.text = NSLocalizedString("Wybierz grupę i rodzaj usługi", comment: "")
        stepSubtitle.font = ServiceTheme.boldFont(m.fontSize(15))
        stepSubtitle.textColor = ServiceTheme.androidText1
        stepSubtitle.numberOfLines = 0
        stepSubtitle.translatesAutoresizingMaskIntoConstraints = false

        configureAndroidDropdownButton(modernGroupButton, placeholder: NSLocalizedString("Grupa usług", comment: ""))
        modernGroupButton.addTarget(self, action: #selector(showServiceGroupOrDismiss(_:)), for: .touchUpInside)

        configureAndroidDropdownButton(modernServiceButton, placeholder: NSLocalizedString("Rodzaj usługi", comment: ""))
        modernServiceButton.addTarget(self, action: #selector(showServiceOrDismiss(_:)), for: .touchUpInside)

        selectedProductCard = ProductCard(
            state: ProductCard.State(
                id: "empty",
                title: "",
                accentColor: ServiceTheme.androidMain,
                metrics: m
            ),
            actions: ProductCard.Actions(onSelect: { [weak self] in
                guard let self = self else { return }
                self.goForward(self.modernNextButton)
            })
        )
        selectedProductCard.isHidden = true

        modernNextButton.addTarget(self, action: #selector(goForward(_:)), for: .touchUpInside)
        nextHeightConstraint = modernNextButton.constraints.first(where: { $0.firstAttribute == .height })
        nextHeightConstraint?.constant = m.primaryButtonHeight
        modernNextButton.layer.cornerRadius = m.buttonCornerRadius

        view.addSubview(stepTitle)
        view.addSubview(stepSubtitle)
        view.addSubview(modernGroupButton)
        view.addSubview(modernServiceButton)
        view.addSubview(selectedProductCard)
        view.addSubview(modernNextButton)

        let gh = modernGroupButton.heightAnchor.constraint(equalToConstant: m.inputHeight)
        let sh = modernServiceButton.heightAnchor.constraint(equalToConstant: m.inputHeight)
        groupHeightConstraint = gh
        serviceHeightConstraint = sh

        let leadViews: [UIView] = [stepTitle, stepSubtitle, modernGroupButton, modernServiceButton, selectedProductCard]
        for v in leadViews {
            let l = v.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: m.horizontalMargin)
            let t = v.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -m.horizontalMargin)
            horizontalLeadingConstraints.append(l)
            horizontalTrailingConstraints.append(t)
        }

        NSLayoutConstraint.activate(horizontalLeadingConstraints + horizontalTrailingConstraints + [
            stepTitle.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: m.sectionSpacing + 4),
            stepSubtitle.topAnchor.constraint(equalTo: stepTitle.bottomAnchor, constant: 4),

            modernGroupButton.topAnchor.constraint(equalTo: stepSubtitle.bottomAnchor, constant: m.sectionSpacing + 8),
            gh,

            modernServiceButton.topAnchor.constraint(equalTo: modernGroupButton.bottomAnchor, constant: m.itemSpacing + 2),
            sh,

            selectedProductCard.topAnchor.constraint(equalTo: modernServiceButton.bottomAnchor, constant: m.sectionSpacing + 2),

            modernNextButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: m.wideHorizontalMargin),
            modernNextButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -m.wideHorizontalMargin),
            modernNextButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -m.sectionSpacing)
        ])
    }

    private func configureAndroidDropdownButton(_ button: UIButton, placeholder: String) {
        button.setTitle(placeholder, for: .normal)
        button.setTitleColor(ServiceTheme.androidGrey1, for: .normal)
        button.titleLabel?.font = ServiceTheme.regularFont(14)
        button.contentHorizontalAlignment = .left
        button.contentEdgeInsets = UIEdgeInsets(top: 14, left: 16, bottom: 14, right: 42)
        button.backgroundColor = ServiceTheme.m3Surface
        button.layer.cornerRadius = 10
        button.layer.shadowColor = ServiceTheme.m3OnSurface.cgColor
        button.layer.shadowOpacity = 0.06
        button.layer.shadowRadius = 6
        button.layer.shadowOffset = CGSize(width: 0, height: 2)
        button.translatesAutoresizingMaskIntoConstraints = false

        let chevron = UIImageView(image: UIImage(systemName: "chevron.down"))
        chevron.tintColor = ServiceTheme.androidMain
        chevron.contentMode = .scaleAspectFit
        chevron.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(chevron)
        NSLayoutConstraint.activate([
            chevron.centerYAnchor.constraint(equalTo: button.centerYAnchor),
            chevron.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -16),
            chevron.widthAnchor.constraint(equalToConstant: 16),
            chevron.heightAnchor.constraint(equalToConstant: 16)
        ])
    }
    
//    fileprivate func playVideo() throws {
//        guard let path = Bundle.main.path(forResource: "concBANNER01_3", ofType:"mp4") else {
//            throw AppError.invalidResource("concBANNER01_3", "mp4")
//        }
//        let player = AVPlayer(url: Foundation.URL(fileURLWithPath: path))
//        let playerController = AVPlayerViewController()
//        playerController.showsPlaybackControls = false
//        playerController.player = player
//        
//        
//        //self.presentViewController(playerController, animated: true) {
//            //player.play()
//        //}
//    }
    
    @IBAction func showServiceGroupOrDismiss(_ sender: AnyObject) {
        if serviceGroupDropDown.isHidden {
            serviceGroupDropDown.show()
        } else {
            serviceGroupDropDown.hide()
        }
    }
    
    @IBAction func showServiceOrDismiss(_ sender: AnyObject) {
        if serviceDropDown.isHidden {
            //to prevent issue when previosly selected item on the list was at index that is higher than the number of items in current list
            if serviceDropDown.dataSource.count > 0 {
                self.serviceDropDown.selectRow(at: 0)
                serviceDropDown.show()
            }
        } else {
            serviceDropDown.hide()
        }
    }

    @objc func LoadServiceGroups() {
        
        if let url = IZURL.getServicesGroupsEndpoint, let token = self.token {
        
            LoadingView.cover()

            //MARK: - TODO - remove this header
            let headers:HTTPHeaders = ["authorization" : token]
            
            AlamofireSessionManager.sharedInstance.request(url, method: .get, encoding: JSONEncoding.default, headers: headers)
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
                            
                            if let data = response.result.value, let jsonArray = JSON(data).array {

                                for serviceGroup in jsonArray {
                                    //print(serviceGroup.stringValue)
                                    
                                    self.serviceGroups[serviceGroup["name"].stringValue] = serviceGroup["serviceGroupId"].stringValue
                                }
                                
                                //print(self.serviceGroups)
                                
                                self.serviceGroupDropDown.dataSource = Array(self.serviceGroups.keys.sorted(by: <))
                                
                            }
                        case .badRequest:
                            
                            if let data = response.result.value {
                                
                                let jsonResponse = JSON(data)
                                
                                if let errorMessage = jsonResponse["message"].string {
                                    let alert = Helper.standardAlert(errorMessage)
                                    
                                    self.present(alert, animated: true, completion: nil)
                                }
                                
                            }
                        
                        case .unAuthorized:
                            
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
    
    func LoadServices(_ serviceGroupId:String) {
        
        if let url = IZURL.getServicesEndpoint, let token = self.token {
        
            LoadingView.cover()

            self.services.removeAll()
            
            let parameters = ["serviceGroupId" : serviceGroupId]
            //MARK: - TODO - remove this header
            let headers = ["authorization" : token]
            
            AlamofireSessionManager.sharedInstance.request(url, method: .post, parameters: parameters, encoding: JSONEncoding.default, headers: headers)
                
                .responseJSON { response in
                    
                guard response.result.isSuccess else {
                    let alert = Helper.standardAlert(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage)
                    
                    self.present(alert, animated: true, completion: nil)
                    
                    LoadingView.hide()
                    return
                }
                    
                if let statusCode = response.response?.statusCode {
                    
                    if let httpCode = HTTPStatusCode(rawValue: statusCode) {

                        if response.result.isFailure {
                            let alert = Helper.standardAlert(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage)
                            
                            self.present(alert, animated: true, completion: nil)
                            
                            LoadingView.hide()
                            return
                        }
                        
                        switch httpCode {
                        case .ok:
                    
                            if let data = response.result.value, let jsonArray = JSON(data).array {
                            

                                for service in jsonArray {
                                    //print(service.stringValue)
                                    
                                    self.services[service["name"].stringValue] = service["serviceId"].stringValue
                                }
                                
                                self.serviceDropDown.dataSource = Array(self.services.keys.sorted(by: <))
                        
                            }
                        case .badRequest:
                            if let data = response.result.value {
                                
                                let jsonResponse = JSON(data)
                                
                                if let errorMessage = jsonResponse["message"].string {
                                    let alert = Helper.standardAlert(errorMessage)
                                    
                                    self.present(alert, animated: true, completion: nil)
                                }
                                
                            }
                        case .unAuthorized:
                        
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

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == SegueIdentifier.OrderServiceStep2.rawValue {
            if let os2vc = segue.destination as? OrderServiceStep2ViewController {
                os2vc.serviceId = serviceId
                os2vc.serviceName = serviceName
                os2vc.serviceGroupName = serviceGroupName
            }
        }
    }
    
    deinit {
        print("deinit - OrderServiceStep1ViewController")
    }
    
}
