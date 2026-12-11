//
//  PromotePotentialCustomersViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — AWS FIX9 Promotion Audience)
//

import UIKit
import GoogleMaps
import Alamofire
import SwiftyJSON
import KeychainSwift

class PromotePotentialCustomersViewController: UIViewController {

    var token: String?
    var serviceId: String?
    var serviceName: String?
    var mapView: GMSMapView!
    var customerCount: Int = 0

    @IBOutlet weak var mapContainerView: UIView!
    @IBOutlet weak var countLabel: UILabel!
    @IBOutlet weak var descriptionLabel: UILabel!
    @IBOutlet weak var nextButton: UIButton! {
        didSet {
            nextButton.layer.cornerRadius = 10
            nextButton.backgroundColor = ServiceTheme.royalBlue
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        if token == nil {
            token = Helper.getToken()
        }
        setupMap()
        loadPotentialCustomers()
    }

    func setupMap() {
        let camera = GMSCameraPosition.camera(withLatitude: 52.2297, longitude: 21.0122, zoom: 10.0)
        mapView = GMSMapView.map(withFrame: mapContainerView.bounds, camera: camera)
        mapView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        mapContainerView.addSubview(mapView)
        mapView.isMyLocationEnabled = true
        mapView.settings.myLocationButton = true
    }

    func loadPotentialCustomers() {
        guard let url = IZURL.promotionAudienceEndpoint,
              let token = token else { return }

        LoadingView.cover()
        var params: Parameters = [:]
        if let serviceId = serviceId, !serviceId.isEmpty {
            params["serviceId"] = serviceId
        }
        let headers = ["Authorization": token]

        AlamofireSessionManager.sharedInstance
            .request(url, method: .get, parameters: params.isEmpty ? nil : params, encoding: URLEncoding.default, headers: headers)
            .responseJSON { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }

                guard response.result.isSuccess, let value = response.result.value else {
                    self.present(Helper.standardAlert(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage), animated: true)
                    return
                }

                let json = JSON(value)
                self.customerCount = json["eligibleCount"].int
                    ?? json["audienceCount"].int
                    ?? json["count"].int
                    ?? json["customers"].array?.count
                    ?? 0
                self.countLabel?.text = "\(self.customerCount) \(NSLocalizedString("potential customers", comment: ""))"

                let points = json["customers"].array ?? json["pins"].array ?? []
                if !points.isEmpty {
                    var bounds = GMSCoordinateBounds()
                    for pt in points {
                        let lat = pt["latitude"].double ?? pt["lat"].doubleValue
                        let lng = pt["longitude"].double ?? pt["lng"].doubleValue
                        guard lat != 0 || lng != 0 else { continue }
                        let coord = CLLocationCoordinate2D(latitude: lat, longitude: lng)
                        let marker = GMSMarker(position: coord)
                        marker.title = pt["serviceType"].string ?? pt["name"].string ?? self.serviceName
                        marker.icon = GMSMarker.markerImage(with: ServiceTheme.navCyan)
                        marker.map = self.mapView
                        bounds = bounds.includingCoordinate(coord)
                    }
                    self.mapView.animate(with: GMSCameraUpdate.fit(bounds, withPadding: 50.0))
                }
            }
    }

    @IBAction func nextTapped(_ sender: UIButton) {
        performSegue(withIdentifier: "PromoteSendAmount", sender: self)
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "PromoteSendAmount",
           let vc = segue.destination as? PromoteSendAmountViewController {
            vc.token = token
            vc.serviceId = serviceId
            vc.potentialCount = max(customerCount, Constants.PromoteMinCustomers)
        }
    }
}
