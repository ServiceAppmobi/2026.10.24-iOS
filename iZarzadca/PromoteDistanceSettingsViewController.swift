//
//  PromoteDistanceSettingsViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — AWS FIX4 Service Area PUT /api/Account/service-area)
//

import UIKit
import Alamofire
import SwiftyJSON
import KeychainSwift

class PromoteDistanceSettingsViewController: UIViewController {

    var token: String?
    var currentRadius: Double = Constants.PromoteDefaultRadius

    @IBOutlet weak var slider: UISlider!
    @IBOutlet weak var radiusLabel: UILabel!
    @IBOutlet weak var descriptionLabel: UILabel!
    @IBOutlet weak var saveButton: UIButton! {
        didSet {
            saveButton.layer.cornerRadius = 10
            saveButton.backgroundColor = ServiceTheme.royalBlue
        }
    }
    @IBOutlet weak var increaseAreaButton: UIButton! {
        didSet {
            increaseAreaButton.layer.cornerRadius = 10
            increaseAreaButton.layer.borderWidth = 1
            increaseAreaButton.layer.borderColor = ServiceTheme.navCyan.cgColor
        }
    }

    let minRadius: Float = 1.0
    let maxRadius: Float = 100.0

    override func viewDidLoad() {
        super.viewDidLoad()
        if token == nil {
            token = Helper.getToken()
        }
        setupUI()
        loadCurrentSettings()
    }

    func setupUI() {
        slider.minimumValue = minRadius
        slider.maximumValue = maxRadius
        slider.value = Float(currentRadius)
        slider.tintColor = ServiceTheme.navCyan

        descriptionLabel.text = NSLocalizedString("Increase your service area to reach more potential customers. Larger area means more customers but higher travel costs.", comment: "")
        navigationItem.title = NSLocalizedString("Service Area", comment: "")
        updateLabels()
    }

    func loadCurrentSettings() {
        guard let url = IZURL.getDistanceAreaEndpoint, let token = token else { return }

        AlamofireSessionManager.sharedInstance
            .request(url, method: .get, encoding: URLEncoding.default, headers: ["Authorization": token])
            .responseJSON { [weak self] response in
                guard let self = self, let value = response.result.value else { return }
                let json = JSON(value)
                let dist = json["distance"].double ?? json["radiusKm"].double ?? self.currentRadius
                if dist > 0 {
                    self.currentRadius = min(Double(self.maxRadius), max(Double(self.minRadius), dist))
                    self.slider.value = Float(self.currentRadius)
                    self.updateLabels()
                }
            }
    }

    @IBAction func sliderChanged(_ sender: UISlider) {
        currentRadius = Double(sender.value)
        updateLabels()
    }

    func updateLabels() {
        radiusLabel.text = String(format: "%.0f km", currentRadius)
    }

    @IBAction func increaseAreaTapped(_ sender: UIButton) {
        currentRadius = min(Double(maxRadius), currentRadius + 5.0)
        slider.value = Float(currentRadius)
        updateLabels()
    }

    @IBAction func saveTapped(_ sender: UIButton) {
        guard let url = IZURL.updateServiceAreaEndpoint, let token = token else { return }

        LoadingView.cover()
        let headers = ["Authorization": token, "Content-Type": ContentType.json]
        let params: [String: Any] = ["distance": Int(round(currentRadius)), "radiusKm": Int(round(currentRadius))]

        AlamofireSessionManager.sharedInstance
            .request(url, method: .put, parameters: params, encoding: JSONEncoding.default, headers: headers)
            .responseJSON { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }

                guard response.result.isSuccess else {
                    self.present(Helper.standardAlert(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage), animated: true)
                    return
                }

                let code = response.response?.statusCode ?? 0
                if (200...299).contains(code) {
                    let msg = "\(ServiceAppI18n.tr("service_area_updated")) (\(Int(round(self.currentRadius))) km)"
                    let alert = Helper.standardAlert(msg) { [weak self] in
                        self?.navigationController?.popViewController(animated: true)
                    }
                    self.present(alert, animated: true)
                } else {
                    let msg = JSON(response.result.value ?? [:])["message"].string ?? Constants.defaultErrorMessage
                    self.present(Helper.standardAlert(msg), animated: true)
                }
            }
    }
}
