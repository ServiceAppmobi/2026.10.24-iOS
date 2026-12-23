//
//  PendingServiceRequestsViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 Enquiry Awaiting Tab Parity)
//
//  - Interactive Map with +/- zoom, 40x40 top-right Fullscreen expand, and crisp numbered service pins
//  - Android 1.4.50 Empty State & Action Bar: Refresh list, Promote my service, Modify service area
//  - AWS FIX7+FIX9 Order Acceptance payment (Stripe PaymentSheet + Brazil PIX CPF/CNPJ + QR)
//

import UIKit
import KeychainSwift
import SwiftyJSON
import MapKit
import Alamofire

class PendingServiceRequestsViewController: UIViewController, PendingServiceRequestCellProtocol {

    var acceptedServiceRequestId: String?
    var serviceRequestId: String?

    var tableViewMessageText = ServiceAppI18n.tr("empty_awaiting_enquiry")
    var user: User?
    let refreshControl = UIRefreshControl()
    fileprivate var annotations = [CustomPointAnnotation]()
    fileprivate var pendingServiceRequests = [PendingServiceRequest]()
    let payHelper = PaymentHelper()

    private var emptyStateView: AndroidEmptyStateView!
    private var bottomActionBar: AndroidEnquiryBottomBar!
    private var responsiveMapLayout: AndroidResponsiveMapLayout?
    private var hasActiveAcceptedServiceRequests = true

    @IBOutlet fileprivate weak var mapView: MKMapView! {
        didSet {
            mapView.delegate = self
        }
    }

    @IBOutlet private weak var tableView: UITableView! {
        didSet {
            tableView.delegate = self
            tableView.dataSource = self
            tableView.estimatedRowHeight = 180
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
        tableView.estimatedRowHeight = 180

        responsiveMapLayout = AndroidMapHelper.applyResponsiveMapProportions(
            mapView: mapView,
            tableView: tableView,
            in: view
        )
        AndroidMapHelper.installMapControls(
            on: mapView,
            in: self,
            title: "\(ServiceAppI18n.tr("tab_enquiry")) — \(ServiceAppI18n.tr("enquiry_awaiting"))"
        )

        refreshControl.tintColor = ServiceTheme.androidMain
        refreshControl.addTarget(self, action: #selector(self.getPendingServiceRequests), for: .valueChanged)
        tableView.addSubview(refreshControl)

        if let userData = Helper.getUserData(),
           let decoded = try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(userData) as? User {
            user = decoded
        }

        setupAndroidEmptyStateAndActionBar()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        responsiveMapLayout?.update(for: view)
    }

    private func setupAndroidEmptyStateAndActionBar() {
        // 1. Empty state matching Android 1.4.50 recycler_view_frame.xml (Refresh, Promote, Modify Service Area)
        emptyStateView = AndroidEmptyStateView(
            message: tableViewMessageText,
            showPromote: false,
            showModifyServiceArea: true,
            onRefresh: { [weak self] in self?.getPendingServiceRequests() },
            onPromote: { [weak self] in
                guard let self = self else { return }
                PromoteCoordinator.launchPromoteFlow(from: self)
            },
            onModifyArea: { [weak self] in self?.modifyServiceAreaTapped() }
        )
        emptyStateView.isHidden = true
        view.addSubview(emptyStateView)

        // 2. Docked bottom bar when list has items
        bottomActionBar = AndroidEnquiryBottomBar(
            showPromote: true,
            onRefresh: { [weak self] in self?.getPendingServiceRequests() },
            onModifyArea: { [weak self] in self?.modifyServiceAreaTapped() },
            onPromote: { [weak self] in
                guard let self = self else { return }
                PromoteCoordinator.launchPromoteFlow(from: self)
            }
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

        tableView.contentInset = UIEdgeInsets(top: 6, left: 0, bottom: 118, right: 0)
    }

    private func updateEmptyAndBarVisibility() {
        let isEmpty = pendingServiceRequests.isEmpty
        emptyStateView.setMessage(tableViewMessageText)
        emptyStateView.isHidden = !isEmpty
        tableView.isHidden = isEmpty
        bottomActionBar.isHidden = isEmpty
        let showPromotion = !hasActiveAcceptedServiceRequests
        emptyStateView.setPromotionVisible(showPromotion)
        bottomActionBar.setPromotionVisible(showPromotion)
    }

    /// Promotion is available only when the provider has no active accepted service requests.
    /// Uses the existing read-only EU WebService endpoint; no backend changes.
    private func refreshPromotionAvailability() {
        // Fail closed until the server confirms that there are no accepted orders.
        hasActiveAcceptedServiceRequests = true
        updateEmptyAndBarVisibility()
        guard let token = Helper.getToken(),
              let url = IZURL.getAcceptedServiceRequestsEndpoint else {
            return
        }

        AlamofireSessionManager.sharedInstance
            .request(url, method: .get, encoding: JSONEncoding.default, headers: ["Authorization": token])
            .responseData { [weak self] response in
                guard let self = self else { return }
                let statusCode = response.response?.statusCode ?? 0
                guard (200...299).contains(statusCode) else {
                    // Fail closed: don't offer promotion if order status cannot be verified.
                    self.hasActiveAcceptedServiceRequests = true
                    self.updateEmptyAndBarVisibility()
                    return
                }

                if statusCode == HTTPStatusCode.noContent.rawValue {
                    self.hasActiveAcceptedServiceRequests = false
                } else if let data = response.data, !data.isEmpty,
                          let json = try? JSON(data: data),
                          let orders = json.array
                            ?? json["items"].array
                            ?? json["data"].array
                            ?? json["orders"].array {
                    self.hasActiveAcceptedServiceRequests = !orders.isEmpty
                } else {
                    // Unknown or malformed payload is not proof that the provider is free.
                    self.hasActiveAcceptedServiceRequests = true
                }
                self.updateEmptyAndBarVisibility()
            }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // One shared refresh path updates both pending requests and promotion availability.
        getPendingServiceRequests()
    }

    private func modifyServiceAreaTapped() {
        AndroidServiceAreaDialog.present(from: self) { [weak self] in
            self?.getPendingServiceRequests()
        }
    }

    func showServiceRequestDetails(_ serviceRequestId: String) {
        self.serviceRequestId = serviceRequestId
        performSegue(withIdentifier: SegueIdentifier.PendingServiceRequestDetails.rawValue, sender: self)
    }

    func didButtonCliked(_ buttonName: ButtonName, cell: PendingServiceRequestTableViewCell) {
        switch buttonName {
        case .acceptServiceRequest:
            acceptServiceRequest(cell)
        case .rejectServiceRequest:
            rejectServiceRequest(cell)
        default:
            break
        }
    }

    @objc func getPendingServiceRequests() {
        refreshPromotionAvailability()
        guard let token = Helper.getToken() else {
            refreshControl.endRefreshing()
            updateEmptyAndBarVisibility()
            return
        }

        tableViewMessageText = ServiceAppI18n.tr("empty_awaiting_enquiry")

        guard let url = IZURL.getPendingServiceRequestsEndpoint else {
            refreshControl.endRefreshing()
            LoadingView.hide()
            return
        }

        LoadingView.cover()

        AlamofireSessionManager.sharedInstance
            .request(url, method: .get, encoding: JSONEncoding.default, headers: ["Authorization": token])
            .responseJSON { [weak self] response in
                guard let self = self else { return }

                guard response.result.isSuccess else {
                    self.pendingServiceRequests.removeAll()
                    self.tableViewMessageText = response.result.error?.localizedDescription ?? Constants.defaultErrorMessage
                    self.tableView.reloadData()
                    self.updateEmptyAndBarVisibility()
                    self.refreshControl.endRefreshing()
                    LoadingView.hide()
                    return
                }

                if let statusCode = response.response?.statusCode,
                   let httpCode = HTTPStatusCode(rawValue: statusCode) {
                    switch httpCode {
                    case .ok:
                        if let data = response.result.value, let jsonResponse = JSON(data).array {
                            self.pendingServiceRequests.removeAll()
                            self.mapView.removeAnnotations(self.annotations)
                            self.annotations.removeAll()

                            var index = 1
                            for item in jsonResponse {
                                let req = PendingServiceRequest(item)
                                self.pendingServiceRequests.append(req)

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
                        }
                    case .badRequest:
                        if let data = response.result.value, let errorMessage = JSON(data)["message"].string {
                            self.present(Helper.standardAlert(errorMessage), animated: true)
                        }
                        self.updateEmptyAndBarVisibility()
                    case .unAuthorized:
                        let errorMessage = WSErrorDict[HTTPStatusCode.unAuthorized.rawValue] ?? ""
                        let alert = Helper.standardAlert(errorMessage) { [weak self] in
                            Helper.removeTokenInfo()
                            self?.presentingViewController?.dismiss(animated: true)
                        }
                        self.present(alert, animated: true)
                    default:
                        self.updateEmptyAndBarVisibility()
                    }
                }
                self.refreshControl.endRefreshing()
                LoadingView.hide()
            }
    }

    func processAcceptServiceRequest(_ cell: PendingServiceRequestTableViewCell) {
        guard let serviceRequestId = cell.serviceRequestId,
              let token = Helper.getToken(),
              let url = IZURL.acceptServiceRequestEndpoint else { return }

        LoadingView.cover()

        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: ["Id": serviceRequestId], encoding: JSONEncoding.default, headers: ["Authorization": token, "Content-Type": ContentType.json])
            .responseJSON { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }

                guard response.result.isSuccess else {
                    self.present(Helper.standardAlert(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage), animated: true)
                    return
                }

                if let statusCode = response.response?.statusCode,
                   let httpCode = HTTPStatusCode(rawValue: statusCode) {
                    switch httpCode {
                    case .noContent, .ok:
                        self.handleAcceptanceCompleted(serviceRequestId: serviceRequestId)
                    case .badRequest:
                        if let data = response.result.value, let errorMessage = JSON(data)["message"].string {
                            self.present(Helper.standardAlert(errorMessage), animated: true)
                        }
                    case .unAuthorized:
                        let errorMessage = WSErrorDict[HTTPStatusCode.unAuthorized.rawValue] ?? ""
                        let alert = Helper.standardAlert(errorMessage) { [weak self] in
                            Helper.removeTokenInfo()
                            self?.presentingViewController?.dismiss(animated: true)
                        }
                        self.present(alert, animated: true)
                    default:
                        break
                    }
                }
            }
    }

    private func handleAcceptanceCompleted(serviceRequestId: String) {
        self.acceptedServiceRequestId = serviceRequestId
        ArrivalTrackingManager.shared.syncAndStartIfNeeded()
        let message = NSLocalizedString("Zlecenie zostało zaakceptowane", comment: "")
        let alert = Helper.standardAlert(message) { [weak self] in
            self?.performSegue(withIdentifier: SegueIdentifier.ContactWithCustomer.rawValue, sender: nil)
        }
        present(alert, animated: true)
    }

    func acceptServiceRequest(_ cell: PendingServiceRequestTableViewCell) {
        guard let orderId = cell.serviceRequestId else { return }

        if cell.isPaymentRequired == true {
            payHelper.startAcceptancePayment(
                orderId: orderId,
                user: self.user,
                from: self,
                onAccepted: { [weak self] in
                    self?.handleAcceptanceCompleted(serviceRequestId: orderId)
                },
                onError: { [weak self] message in
                    self?.present(Helper.standardAlert(message), animated: true)
                },
                onCancel: { [weak self] in
                    self?.present(Helper.standardAlert(NSLocalizedString("Płatność ANULOWANA", comment: "")), animated: true)
                }
            )
        } else {
            processAcceptServiceRequest(cell)
        }
    }

    func rejectServiceRequest(_ cell: PendingServiceRequestTableViewCell) {
        guard let orderId = cell.serviceRequestId,
              let token = Helper.getToken(),
              let url = IZURL.rejectServiceRequestEndpoint else { return }

        LoadingView.cover()

        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: ["Id": orderId], encoding: JSONEncoding.default, headers: ["Authorization": token, "Content-Type": ContentType.json])
            .responseJSON { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }

                guard response.result.isSuccess else {
                    self.present(Helper.standardAlert(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage), animated: true)
                    return
                }

                if let statusCode = response.response?.statusCode,
                   let httpCode = HTTPStatusCode(rawValue: statusCode) {
                    switch httpCode {
                    case .noContent, .ok:
                        let alert = Helper.standardAlert(NSLocalizedString("Zlecenie zostało odrzucone.", comment: "")) { [weak self] in
                            self?.getPendingServiceRequests()
                        }
                        self.present(alert, animated: true)
                    case .badRequest:
                        if let data = response.result.value, let errorMessage = JSON(data)["message"].string {
                            self.present(Helper.standardAlert(errorMessage), animated: true)
                        }
                    case .unAuthorized:
                        let errorMessage = WSErrorDict[HTTPStatusCode.unAuthorized.rawValue] ?? ""
                        let alert = Helper.standardAlert(errorMessage) { [weak self] in
                            Helper.removeTokenInfo()
                            self?.presentingViewController?.dismiss(animated: true)
                        }
                        self.present(alert, animated: true)
                    default:
                        break
                    }
                }
            }
    }

    @IBAction func unwindToVC(_ segue: UIStoryboardSegue) {
        getPendingServiceRequests()
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == SegueIdentifier.ContactWithCustomer.rawValue,
           let cwcvc = segue.destination as? ContactWithCustomerViewController {
            cwcvc.acceptedServiceRequestId = acceptedServiceRequestId
        }
        if segue.identifier == SegueIdentifier.PendingServiceRequestDetails.rawValue,
           let psrd = segue.destination as? PendingServiceRequestDetailsViewController,
           let serviceRequestId = serviceRequestId {
            psrd.serviceRequestId = serviceRequestId
        }
    }
}

extension PendingServiceRequestsViewController: MKMapViewDelegate {
    func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        return AndroidMapHelper.annotationView(for: annotation, in: mapView)
    }
}

extension PendingServiceRequestsViewController: UITableViewDelegate, UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return pendingServiceRequests.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: CellIdentifier.PendingServiceRequest.rawValue, for: indexPath) as? PendingServiceRequestTableViewCell else {
            return UITableViewCell()
        }
        let pendingServiceRequest = pendingServiceRequests[indexPath.row]
        cell.fillWith(pendingServiceRequest, indexPath: indexPath)
        cell.delegate = self
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let req = pendingServiceRequests[indexPath.row]
        if abs(req.lat) > 0.0001 || abs(req.lng) > 0.0001 {
            let location = CLLocation(latitude: req.lat, longitude: req.lng)
            Helper.centerMapOnLocation(location, mapView)
        }
    }
}
