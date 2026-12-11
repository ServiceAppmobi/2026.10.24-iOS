//
//  FinishedServiceRequestsViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — Enquiry Completed Tab, Clean List without Refresh/Modify Service Area Buttons)
//

import UIKit
import KeychainSwift
import SwiftyJSON
import Alamofire
import MapKit

class FinishedServiceRequestsViewController: UIViewController, FinishedServiceRequestCellProtocol {

    var tableViewMessageText = TableViewMessage.EmptyFinishedServiceRequests
    var user: User?

    let refreshControl = UIRefreshControl()
    fileprivate var annotations = [CustomPointAnnotation]()
    fileprivate var finishedServiceRequests = [FinishedServiceRequest]()

    var serviceRequestId: String?

    private var emptyStateView: AndroidEmptyStateView!
    private var responsiveMapLayout: AndroidResponsiveMapLayout?

    @IBOutlet fileprivate weak var mapView: MKMapView! {
        didSet {
            mapView.delegate = self
        }
    }

    @IBOutlet private weak var tableView: UITableView! {
        didSet {
            tableView.delegate = self
            tableView.dataSource = self
            tableView.estimatedRowHeight = 100
            tableView.rowHeight = UITableView.automaticDimension
            tableView.tableFooterView = UIView()
            tableView.isHidden = true
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ServiceTheme.androidInputBg
        tableView.backgroundColor = ServiceTheme.androidInputBg
        tableView.separatorStyle = .none
        tableView.estimatedRowHeight = 100

        responsiveMapLayout = AndroidMapHelper.applyResponsiveMapProportions(
            mapView: mapView,
            tableView: tableView,
            in: view
        )
        AndroidMapHelper.installMapControls(
            on: mapView,
            in: self,
            title: "\(ServiceAppI18n.tr("tab_enquiry")) — \(ServiceAppI18n.tr("enquiry_completed"))"
        )

        refreshControl.tintColor = ServiceTheme.androidMain
        refreshControl.addTarget(self, action: #selector(self.getFinishedServiceRequests), for: .valueChanged)
        tableView.addSubview(refreshControl)

        if let userData = Helper.getUserData(),
           let decoded = try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(userData) as? User {
            user = decoded
        }

        setupCleanEmptyState()
        updateEmptyVisibility()
        getFinishedServiceRequests()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateEmptyVisibility()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        responsiveMapLayout?.update(for: view)
    }

    private func setupCleanEmptyState() {
        // Enquiry / Completed intentionally has NO "Refresh list" and NO "Modify service area" buttons
        emptyStateView = AndroidEmptyStateView(
            message: tableViewMessageText,
            showRefresh: false,
            showPromote: false,
            showModifyServiceArea: false,
            onRefresh: { [weak self] in self?.getFinishedServiceRequests() }
        )
        emptyStateView.isHidden = false
        view.addSubview(emptyStateView)

        NSLayoutConstraint.activate([
            emptyStateView.topAnchor.constraint(equalTo: tableView.topAnchor),
            emptyStateView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            emptyStateView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            emptyStateView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])

        tableView.contentInset = UIEdgeInsets(top: 6, left: 0, bottom: 16, right: 0)
    }

    private func updateEmptyVisibility() {
        guard emptyStateView != nil else { return }
        let isEmpty = finishedServiceRequests.isEmpty
        emptyStateView.setMessage(tableViewMessageText)
        emptyStateView.isHidden = !isEmpty
        tableView.isHidden = isEmpty
        if isEmpty {
            view.bringSubviewToFront(emptyStateView)
        }
    }

    func showServiceRequestDetails(_ serviceRequestId: String) {
        self.serviceRequestId = serviceRequestId
        performSegue(withIdentifier: SegueIdentifier.FinishedServiceRequestDetails.rawValue, sender: self)
    }

    @objc func getFinishedServiceRequests() {
        guard let token = Helper.getToken(), let url = IZURL.getFinishedServiceRequestsEndpoint else {
            refreshControl.endRefreshing()
            LoadingView.hide()
            updateEmptyVisibility()
            return
        }

        tableViewMessageText = TableViewMessage.EmptyFinishedServiceRequests
        LoadingView.cover()
        let headers = ["Authorization": token]

        AlamofireSessionManager.sharedInstance
            .request(url, method: .get, encoding: JSONEncoding.default, headers: headers)
            .responseData { [weak self] response in
                guard let self = self else { return }
                self.refreshControl.endRefreshing()
                LoadingView.hide()

                let statusCode = response.response?.statusCode ?? 0

                if statusCode == HTTPStatusCode.unAuthorized.rawValue {
                    let errorMessage = WSErrorDict[HTTPStatusCode.unAuthorized.rawValue] ?? ""
                    let alert = Helper.standardAlert(errorMessage) { [weak self] in
                        Helper.removeTokenInfo()
                        self?.presentingViewController?.dismiss(animated: true)
                    }
                    self.present(alert, animated: true)
                    self.updateEmptyVisibility()
                    return
                }

                if statusCode == HTTPStatusCode.badRequest.rawValue {
                    if let data = response.data, let json = try? JSON(data: data),
                       let errorMessage = json["message"].string ?? json["Message"].string {
                        self.present(Helper.standardAlert(errorMessage), animated: true)
                    }
                    self.updateEmptyVisibility()
                    return
                }

                if statusCode == HTTPStatusCode.noContent.rawValue {
                    self.finishedServiceRequests.removeAll()
                    self.mapView.removeAnnotations(self.annotations)
                    self.annotations.removeAll()
                    AndroidMapHelper.fitMap(self.mapView, to: [], fallbackUser: self.user)
                    self.tableView.reloadData()
                    self.updateEmptyVisibility()
                    return
                }

                if (200...299).contains(statusCode) {
                    var parsedArray: [JSON] = []
                    if let data = response.data, !data.isEmpty, let json = try? JSON(data: data) {
                        if let arr = json.array {
                            parsedArray = arr
                        } else if let nested = json["items"].array ?? json["data"].array ?? json["orders"].array {
                            parsedArray = nested
                        }
                    }

                    self.finishedServiceRequests.removeAll()
                    self.mapView.removeAnnotations(self.annotations)
                    self.annotations.removeAll()

                    var index = 1
                    for item in parsedArray {
                        let req = FinishedServiceRequest(item)
                        self.finishedServiceRequests.append(req)

                        if abs(req.lat) > 0.0001 || abs(req.lng) > 0.0001 {
                            let annotation = CustomPointAnnotation()
                            annotation.coordinate = CLLocationCoordinate2D(latitude: req.lat, longitude: req.lng)
                            annotation.nr = index
                            annotation.title = "\(index). \(req.serviceName)"
                            annotation.subtitle = req.opinion
                            self.annotations.append(annotation)
                        }
                        index += 1
                    }

                    if !self.annotations.isEmpty {
                        self.mapView.addAnnotations(self.annotations)
                    }
                    AndroidMapHelper.fitMap(self.mapView, to: self.annotations, fallbackUser: self.user)

                    self.tableView.reloadData()
                    self.updateEmptyVisibility()
                    return
                }

                self.finishedServiceRequests.removeAll()
                self.tableViewMessageText = response.result.error?.localizedDescription ?? TableViewMessage.EmptyFinishedServiceRequests
                self.tableView.reloadData()
                self.updateEmptyVisibility()
            }
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == SegueIdentifier.FinishedServiceRequestDetails.rawValue,
           let psrd = segue.destination as? FinishedServiceRequestDetailsViewController,
           let serviceRequestId = serviceRequestId {
            psrd.serviceRequestId = serviceRequestId
        }
    }
}

extension FinishedServiceRequestsViewController: MKMapViewDelegate {
    func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        return AndroidMapHelper.annotationView(for: annotation, in: mapView)
    }
}

extension FinishedServiceRequestsViewController: UITableViewDelegate, UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return finishedServiceRequests.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: CellIdentifier.FinishedServiceRequest.rawValue, for: indexPath) as? FinishedServiceRequestTableViewCell else {
            return UITableViewCell()
        }
        cell.delegate = self
        let finishedServiceRequest = finishedServiceRequests[indexPath.row]
        cell.fillWith(finishedServiceRequest, indexPath: indexPath)
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let req = finishedServiceRequests[indexPath.row]
        if abs(req.lat) > 0.0001 || abs(req.lng) > 0.0001 {
            let location = CLLocation(latitude: req.lat, longitude: req.lng)
            Helper.centerMapOnLocation(location, mapView)
        }
    }
}
