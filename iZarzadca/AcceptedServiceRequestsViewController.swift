//
//  AcceptedServiceRequestsViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 Enquiry Pending/During Tab Parity)
//
//  - Refresh list and Modify service area buttons stacked vertically (one below the other)
//

import UIKit
import KeychainSwift
import SwiftyJSON
import MapKit
import Alamofire

class AcceptedServiceRequestsViewController: UIViewController, AcceptedServiceRequestCellProtocol {

    var serviceRequestId: String?
    var tableViewMessageText = TableViewMessage.EmptyAcceptedServiceRequests
    var user: User?

    let refreshControl = UIRefreshControl()
    fileprivate var annotations = [CustomPointAnnotation]()
    fileprivate var acceptedServiceRequests = [AcceptedServiceRequest]()

    private var emptyStateView: AndroidEmptyStateView!
    private var bottomActionBar: AndroidEnquiryBottomBar!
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
            tableView.estimatedRowHeight = 140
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
        tableView.estimatedRowHeight = 140

        responsiveMapLayout = AndroidMapHelper.applyResponsiveMapProportions(
            mapView: mapView,
            tableView: tableView,
            in: view
        )
        AndroidMapHelper.installMapControls(
            on: mapView,
            in: self,
            title: "\(ServiceAppI18n.tr("tab_enquiry")) — \(ServiceAppI18n.tr("enquiry_pending"))"
        )

        refreshControl.tintColor = ServiceTheme.androidMain
        refreshControl.addTarget(self, action: #selector(self.getAcceptedServiceRequests), for: .valueChanged)
        tableView.addSubview(refreshControl)

        if let userData = Helper.getUserData(),
           let decoded = try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(userData) as? User {
            user = decoded
        }

        setupAndroidEmptyStateAndActionBar()
        updateEmptyAndBarVisibility()
        getAcceptedServiceRequests()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateEmptyAndBarVisibility()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        responsiveMapLayout?.update(for: view)
    }

    private func setupAndroidEmptyStateAndActionBar() {
        // Vertically stacked: Refresh list -> Modify service area
        emptyStateView = AndroidEmptyStateView(
            message: tableViewMessageText,
            showRefresh: true,
            showPromote: false,
            showModifyServiceArea: true,
            onRefresh: { [weak self] in self?.getAcceptedServiceRequests() },
            onModifyArea: { [weak self] in self?.modifyServiceAreaTapped() }
        )
        emptyStateView.isHidden = false
        view.addSubview(emptyStateView)

        bottomActionBar = AndroidEnquiryBottomBar(
            showPromote: false,
            onRefresh: { [weak self] in self?.getAcceptedServiceRequests() },
            onModifyArea: { [weak self] in self?.modifyServiceAreaTapped() }
        )
        bottomActionBar.isHidden = true
        view.addSubview(bottomActionBar)

        NSLayoutConstraint.activate([
            emptyStateView.topAnchor.constraint(equalTo: tableView.topAnchor),
            emptyStateView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            emptyStateView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            emptyStateView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),

            bottomActionBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bottomActionBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bottomActionBar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])

        tableView.contentInset = UIEdgeInsets(top: 6, left: 0, bottom: 106, right: 0)
    }

    private func updateEmptyAndBarVisibility() {
        guard emptyStateView != nil, bottomActionBar != nil else { return }
        let isEmpty = acceptedServiceRequests.isEmpty
        emptyStateView.setMessage(tableViewMessageText)
        emptyStateView.isHidden = !isEmpty
        tableView.isHidden = isEmpty
        // Przyciski Refresh/Modify/Promote tylko gdy BRAK zleceń (na pustym ekranie)
        bottomActionBar.isHidden = true
        if isEmpty {
            view.bringSubviewToFront(emptyStateView)
        }
    }

    private func modifyServiceAreaTapped() {
        AndroidServiceAreaDialog.present(from: self) { [weak self] in
            self?.getAcceptedServiceRequests()
        }
    }

    @objc func getAcceptedServiceRequests() {
        guard let token = Helper.getToken(), let url = IZURL.getAcceptedServiceRequestsEndpoint else {
            refreshControl.endRefreshing()
            LoadingView.hide()
            updateEmptyAndBarVisibility()
            return
        }

        LoadingView.cover()
        tableViewMessageText = TableViewMessage.EmptyAcceptedServiceRequests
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
                    self.updateEmptyAndBarVisibility()
                    return
                }

                if statusCode == HTTPStatusCode.badRequest.rawValue {
                    if let data = response.data, let json = try? JSON(data: data),
                       let errorMessage = json["message"].string ?? json["Message"].string {
                        self.present(Helper.standardAlert(errorMessage), animated: true)
                    }
                    self.updateEmptyAndBarVisibility()
                    return
                }

                if statusCode == HTTPStatusCode.noContent.rawValue {
                    self.acceptedServiceRequests.removeAll()
                    self.mapView.removeAnnotations(self.annotations)
                    self.annotations.removeAll()
                    AndroidMapHelper.fitMap(self.mapView, to: [], fallbackUser: self.user)
                    self.tableView.reloadData()
                    self.updateEmptyAndBarVisibility()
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

                    self.acceptedServiceRequests.removeAll()
                    self.mapView.removeAnnotations(self.annotations)
                    self.annotations.removeAll()

                    var index = 1
                    for item in parsedArray {
                        let req = AcceptedServiceRequest(item)
                        self.acceptedServiceRequests.append(req)

                        if abs(req.lat) > 0.0001 || abs(req.lng) > 0.0001 {
                            let annotation = CustomPointAnnotation()
                            annotation.coordinate = CLLocationCoordinate2D(latitude: req.lat, longitude: req.lng)
                            annotation.nr = index
                            annotation.title = "\(index). \(req.serviceName)"
                            annotation.subtitle = [req.street, req.city].filter { !$0.isEmpty }.joined(separator: ", ")
                            self.annotations.append(annotation)
                        }
                        index += 1
                    }

                    if !self.annotations.isEmpty {
                        self.mapView.addAnnotations(self.annotations)
                    }
                    AndroidMapHelper.fitMap(self.mapView, to: self.annotations, fallbackUser: self.user)

                    self.tableView.reloadData()
                    self.updateEmptyAndBarVisibility()
                    return
                }

                self.acceptedServiceRequests.removeAll()
                self.tableViewMessageText = response.result.error?.localizedDescription ?? TableViewMessage.EmptyAcceptedServiceRequests
                self.tableView.reloadData()
                self.updateEmptyAndBarVisibility()
            }
    }

    func showServiceRequestDetails(_ serviceRequestId: String) {
        self.serviceRequestId = serviceRequestId
        performSegue(withIdentifier: SegueIdentifier.AcceptedServiceRequestDetails.rawValue, sender: self)
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == SegueIdentifier.AcceptedServiceRequestDetails.rawValue,
           let psrd = segue.destination as? AcceptedServiceRequestDetailsViewController,
           let serviceRequestId = serviceRequestId {
            psrd.serviceRequestId = serviceRequestId
        }
    }
}

extension AcceptedServiceRequestsViewController: MKMapViewDelegate {
    func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        return AndroidMapHelper.annotationView(for: annotation, in: mapView)
    }
}

extension AcceptedServiceRequestsViewController: UITableViewDelegate, UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return acceptedServiceRequests.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: CellIdentifier.AcceptedServiceRequest.rawValue, for: indexPath) as? AcceptedServiceRequestTableViewCell else {
            return UITableViewCell()
        }
        let acceptedServiceRequest = acceptedServiceRequests[indexPath.row]
        cell.fillWith(acceptedServiceRequest, indexPath: indexPath)
        cell.delegate = self
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let req = acceptedServiceRequests[indexPath.row]
        if abs(req.lat) > 0.0001 || abs(req.lng) > 0.0001 {
            let location = CLLocation(latitude: req.lat, longitude: req.lng)
            Helper.centerMapOnLocation(location, mapView)
        }
    }
}
