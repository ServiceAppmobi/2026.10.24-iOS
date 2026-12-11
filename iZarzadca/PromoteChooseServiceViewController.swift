//
//  PromoteChooseServiceViewController.swift
//  iZarzadca - ServiceApp v103
//  Flow: 2/5 - Choose Service (from 2 Mobile Screen - Chose Service.png)
//

import UIKit
import Alamofire
import SwiftyJSON
import KeychainSwift
import DropDown

class PromoteChooseServiceViewController: UIViewController {
    
    var token: String?
    var user: User?
    var selectedServiceId: String?
    var selectedServiceName: String?
    
    var services = [String: String]() // name: id
    var serviceDropDown = DropDown()
    
    @IBOutlet weak var serviceButton: UIButton! {
        didSet {
            serviceButton.layer.cornerRadius = Constants.DefaultCornerRadius
            serviceButton.contentEdgeInsets = Constants.DefaultUIEdgeInsets
        }
    }
    @IBOutlet weak var nextButton: UIButton! {
        didSet {
            nextButton.layer.cornerRadius = Constants.DefaultCornerRadius
            nextButton.backgroundColor = Constants.BrandColor
        }
    }
    @IBOutlet weak var tableView: UITableView!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupDropdown()
        loadServices()
    }
    
    func setupDropdown() {
        serviceDropDown.anchorView = serviceButton
        serviceDropDown.selectionAction = { [unowned self] (index, item) in
            self.serviceButton.setTitle(item, for: .normal)
            self.selectedServiceName = item
            self.selectedServiceId = self.services[item]
        }
    }
    
    @IBAction func chooseServiceTapped(_ sender: UIButton) {
        serviceDropDown.show()
    }
    
    @IBAction func nextTapped(_ sender: UIButton) {
        guard let serviceId = selectedServiceId else {
            let alert = Helper.standardAlert(NSLocalizedString("Choose a service to promote", comment: ""))
            present(alert, animated: true)
            return
        }
        performSegue(withIdentifier: "PromotePotentialCustomers", sender: self)
    }
    
    func loadServices() {
        guard let url = IZURL.getAllTypesServicesEndpoint, let token = token else { return }
        LoadingView.cover()
        let headers: HTTPHeaders = ["authorization": token]
        
        AF.request(url, method: .get, headers: headers).responseJSON { response in
            LoadingView.hide()
            if let data = response.value, let jsonArray = JSON(data).array {
                for service in jsonArray {
                    self.services[service["name"].stringValue] = service["serviceId"].stringValue
                }
                self.serviceDropDown.dataSource = Array(self.services.keys.sorted())
                self.tableView.reloadData()
            }
        }
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "PromotePotentialCustomers" {
            if let vc = segue.destination as? PromotePotentialCustomersViewController {
                vc.token = token
                vc.serviceId = selectedServiceId
                vc.serviceName = selectedServiceName
            }
        }
    }
}

// MARK: - Table for service list (like Android)
extension PromoteChooseServiceViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return services.count
    }
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "ServiceCell", for: indexPath)
        let key = Array(services.keys.sorted())[indexPath.row]
        cell.textLabel?.text = key
        return cell
    }
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let key = Array(services.keys.sorted())[indexPath.row]
        selectedServiceName = key
        selectedServiceId = services[key]
        serviceButton.setTitle(key, for: .normal)
    }
}
