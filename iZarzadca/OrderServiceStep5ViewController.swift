//
//  OrderServiceStep5ViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 order_service_company_choice.xml Parity)
//
//  - Interactive Map with +/- zoom, 40x40 top-right Expand Fullscreen button, and numbered provider pins
//  - Robust coordinate parsing (Double / String / comma-decimal) + auto-fit camera bounds
//  - Android 1.4.50 Empty State with 52pt outlined Refresh list button
//

import UIKit
import Alamofire
import SwiftyJSON
import KeychainSwift
import MapKit

class OrderServiceStep5ViewController: UIViewController, MKMapViewDelegate {
    var serviceId: String?
    var serviceName: String?
    var serviceGroupName: String?
    var serviceProvidersNames = [String]()
    var imageViews: ArraySlice<UIImageView>?
    var startDate: String?
    var endDate: String?
    var serviceAddress: Address?
    var placeType: PlaceType = PlaceType.MyAddress
    private let serviceAddressGeocoder = CLGeocoder()
    var serviceProviders = [ServiceProvider]()
    var issueDescription = ""
    var selectedIndexPath: IndexPath?

    var tableViewMessageText = TableViewMessage.NoServiceProvidersFound

    lazy var token: String? = {
        return Helper.getToken()
    }()

    let refreshControl = UIRefreshControl()
    var annotations = [CustomPointAnnotation]()
    var coordinate: CLLocationCoordinate2D?

    private var emptyStateView: AndroidEmptyStateView!

    @IBOutlet private weak var rightMenuButton: UIBarButtonItem!

    @IBOutlet fileprivate weak var tableView: UITableView! {
        didSet {
            tableView.isHidden = true
        }
    }

    @IBOutlet fileprivate weak var mapView: MKMapView! {
        didSet {
            mapView.delegate = self
        }
    }

    @IBOutlet fileprivate weak var sendServiceRequestButton: UIButton! {
        didSet {
            sendServiceRequestButton.layer.cornerRadius = Constants.DefaultCornerRadius
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ServiceTheme.androidInputBg
        tableView.backgroundColor = ServiceTheme.androidInputBg
        tableView.separatorStyle = .none
        tableView.contentInset = UIEdgeInsets(top: 6, left: 0, bottom: ResponsiveMetrics.forView(view).primaryButtonHeight + 36, right: 0)
        installOrderPrimaryFooter(button: sendServiceRequestButton)

        AndroidMapHelper.installMapControls(
            on: mapView,
            in: self,
            title: serviceName ?? NSLocalizedString("Wykonawcy", comment: "")
        )

        refreshControl.tintColor = ServiceTheme.androidMain
        refreshControl.addTarget(self, action: #selector(loadServiceProviders), for: .valueChanged)
        tableView.addSubview(refreshControl)

        Helper.AssignRevealMenuButton(self, menuButton: rightMenuButton, buttonBlueColor: true)

        tableView.delegate = self
        tableView.dataSource = self
        tableView.estimatedRowHeight = 96
        tableView.rowHeight = UITableView.automaticDimension
        tableView.tableFooterView = UIView()

        setupEmptyState()
        OrderServiceProgressHeader.install(on: self, step: 5)
        loadServiceProviders()
    }

    private func setupEmptyState() {
        emptyStateView = AndroidEmptyStateView(
            message: tableViewMessageText,
            showPromote: false,
            showModifyServiceArea: false,
            onRefresh: { [weak self] in self?.loadServiceProviders() }
        )
        emptyStateView.isHidden = true
        view.addSubview(emptyStateView)
        NSLayoutConstraint.activate([
            emptyStateView.topAnchor.constraint(equalTo: tableView.topAnchor),
            emptyStateView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            emptyStateView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            emptyStateView.bottomAnchor.constraint(equalTo: tableView.bottomAnchor)
        ])
    }

    private func updateEmptyState() {
        let isEmpty = serviceProviders.isEmpty
        emptyStateView.setMessage(tableViewMessageText)
        emptyStateView.isHidden = !isEmpty
        tableView.isHidden = isEmpty
        sendServiceRequestButton.isEnabled = !isEmpty
        sendServiceRequestButton.alpha = isEmpty ? 0.5 : 1.0
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        ServiceTheme.refreshAndroidGradientFrame(sendServiceRequestButton)
    }

    /// Step 5 must never load/send an order without the address chosen
    /// in Step 4 (GPS coordinates, other address, or profile address).
    private var hasValidAddress: Bool {
        switch placeType {
        case .GPS:
            return serviceAddress?.coordinates != nil
        case .OtherAddress, .MyAddress:
            return !(serviceAddress?.city ?? "").trimmingCharacters(in: .whitespaces).isEmpty
                && !(serviceAddress?.street ?? "").trimmingCharacters(in: .whitespaces).isEmpty
        }
    }

    @objc func loadServiceProviders() {
        // The manually entered address has no coordinates yet. Resolve it on
        // device and send lat/lng to the API so provider-radius filtering uses
        // the selected service address, not the user's saved home location.
        if placeType == .OtherAddress, serviceAddress?.coordinates == nil {
            let address = [
                [serviceAddress?.street, serviceAddress?.number].compactMap { $0 }.joined(separator: " "),
                serviceAddress?.postalCode,
                serviceAddress?.city,
                serviceAddress?.country
            ].compactMap { $0 }.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
             .joined(separator: ", ")
            guard !address.isEmpty else {
                refreshControl.endRefreshing()
                tableViewMessageText = NSLocalizedString("Nie udało się ustalić współrzędnych adresu.", comment: "")
                updateEmptyState()
                return
            }
            LoadingView.cover()
            serviceAddressGeocoder.geocodeAddressString(address) { [weak self] placemarks, _ in
                DispatchQueue.main.async {
                    guard let self = self else { return }
                    LoadingView.hide()
                    guard let coordinate = placemarks?.first?.location?.coordinate else {
                        self.refreshControl.endRefreshing()
                        self.tableViewMessageText = NSLocalizedString("Nie udało się ustalić współrzędnych adresu.", comment: "")
                        self.updateEmptyState()
                        return
                    }
                    self.serviceAddress?.coordinates = coordinate
                    self.loadServiceProviders()
                }
            }
            return
        }

        guard hasValidAddress else {
            refreshControl.endRefreshing()
            tableViewMessageText = NSLocalizedString("Nie został zdefiniowany adres. Wybierz inny.", comment: "")
            updateEmptyState()
            return
        }
        guard let token = token, let serviceId = serviceId, let url = IZURL.getServiceProvidersEndpoint else {
            refreshControl.endRefreshing()
            updateEmptyState()
            return
        }

        LoadingView.cover()

        var parameters: Parameters = [String: AnyObject]()
        parameters["serviceId"] = serviceId
        parameters["placeType"] = placeType.rawValue
        switch placeType {
        case .GPS:
            if let lat = serviceAddress?.coordinates?.latitude {
                parameters["lat"] = String(lat)
            }
            if let lng = serviceAddress?.coordinates?.longitude {
                parameters["lng"] = String(lng)
            }
        case .OtherAddress:
            parameters["countryId"] = serviceAddress?.countryId
            parameters["city"] = serviceAddress?.city
            parameters["street"] = serviceAddress?.street
            parameters["number"] = serviceAddress?.number
            parameters["postalCode"] = serviceAddress?.postalCode
            if let coordinate = serviceAddress?.coordinates {
                parameters["lat"] = String(coordinate.latitude)
                parameters["lng"] = String(coordinate.longitude)
            }
        default:
            break
        }

        let headers = ["Content-Type": ContentType.json, "Authorization": token]

        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: parameters, encoding: JSONEncoding.default, headers: headers)
            .responseJSON { [weak self] response in
                guard let self = self else { return }

                self.serviceProviders.removeAll()
                self.serviceProvidersNames.removeAll()
                self.mapView.removeAnnotations(self.annotations)
                self.annotations.removeAll()

                guard response.result.isSuccess else {
                    self.tableViewMessageText = response.result.error?.localizedDescription ?? Constants.defaultErrorMessage
                    self.tableView.reloadData()
                    self.updateEmptyState()
                    self.refreshControl.endRefreshing()
                    LoadingView.hide()
                    return
                }

                if let statusCode = response.response?.statusCode,
                   let httpCode = HTTPStatusCode(rawValue: statusCode) {
                    switch httpCode {
                    case .ok:
                        if let data = response.result.value, let jsonArray = JSON(data).array {
                            var index = 1
                            for serviceProvider in jsonArray {
                                let latitude = AndroidMapHelper.parseCoordinate(serviceProvider, keys: ["lat", "latitude", "Lat", "Latitude"])
                                let longitude = AndroidMapHelper.parseCoordinate(serviceProvider, keys: ["lng", "longitude", "Lng", "Longitude"])
                                let coordinates = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)

                                let address = Address(
                                    street: serviceProvider["street"].stringValue,
                                    number: serviceProvider["streetNr"].stringValue,
                                    city: serviceProvider["city"].stringValue,
                                    postalCode: serviceProvider["postalCode"].stringValue,
                                    country: serviceProvider["country"].stringValue,
                                    countryId: nil,
                                    coordinates: coordinates
                                )

                                let providerName = serviceProvider["name"].stringValue
                                let distanceMeters = serviceProvider["distance"].intValue
                                let sProvider = ServiceProvider(
                                    name: providerName,
                                    id: serviceProvider["id"].stringValue,
                                    service: self.serviceName,
                                    distance: distanceMeters,
                                    rating: serviceProvider["rating"].stringValue,
                                    ratingsNumber: serviceProvider["ratingsNumber"].stringValue,
                                    address: address
                                )

                                self.serviceProviders.append(sProvider)
                                self.serviceProvidersNames.append(providerName)

                                if abs(latitude) > 0.0001 || abs(longitude) > 0.0001 {
                                    self.coordinate = coordinates
                                    let annotation = CustomPointAnnotation()
                                    annotation.coordinate = coordinates
                                    annotation.nr = index
                                    annotation.title = "\(index). \(providerName)"
                                    annotation.subtitle = Helper.KilometersFromMeters(distanceMeters)
                                    self.annotations.append(annotation)
                                }
                                index += 1
                            }

                            if !self.annotations.isEmpty {
                                self.mapView.addAnnotations(self.annotations)
                            }
                            let fallbackUser: User? = Helper.getUserData().flatMap {
                                try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData($0) as? User
                            }
                            AndroidMapHelper.fitMap(self.mapView, to: self.annotations, fallbackUser: fallbackUser)

                            self.tableView.reloadData()
                            self.updateEmptyState()
                        }
                    case .badRequest:
                        if let data = response.result.value, let errorMessage = JSON(data)["message"].string {
                            self.present(Helper.standardAlert(errorMessage), animated: true)
                        }
                        self.updateEmptyState()
                    case .unAuthorized:
                        let errorMessage = WSErrorDict[HTTPStatusCode.unAuthorized.rawValue] ?? ""
                        let alert = Helper.standardAlert(errorMessage) { [weak self] in
                            Helper.removeTokenInfo()
                            self?.presentingViewController?.dismiss(animated: true)
                        }
                        self.present(alert, animated: true)
                    default:
                        self.updateEmptyState()
                    }
                }
                self.refreshControl.endRefreshing()
                LoadingView.hide()
            }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationItem.title = NSLocalizedString("Zamówienie zlecenia", comment: "")
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        navigationItem.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: self, action: #selector(self.goBackToPreviousController(_:)))
    }

    func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        return AndroidMapHelper.annotationView(for: annotation, in: mapView)
    }

    @objc(tableView:accessoryButtonTappedForRowWithIndexPath:)
    func tableView(_ tableView: UITableView, accessoryButtonTappedForRowWith indexPath: IndexPath) {
        selectedIndexPath = indexPath
        performSegue(withIdentifier: SegueIdentifier.ServiceProviderDescription.rawValue, sender: self)
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let identifier = segue.identifier {
            switch identifier {
            case SegueIdentifier.ServiceProviderDescription.rawValue:
                if let spdvc = segue.destination as? ServiceProviderOpinionsViewController {
                    spdvc.preferredContentSize = CGSize(
                        width: min(view.bounds.width - 32, 340),
                        height: min(view.bounds.height * 0.65, 440)
                    )
                    if let ppc = spdvc.popoverPresentationController,
                       let indexPath = selectedIndexPath,
                       let cell = tableView.cellForRow(at: indexPath) {
                        ppc.sourceView = tableView
                        ppc.sourceRect = cell.frame
                        ppc.delegate = self
                    }
                    if let indexPath = selectedIndexPath, indexPath.row < serviceProviders.count {
                        spdvc.serviceProviderId = serviceProviders[indexPath.row].id
                        spdvc.serviceProviderName = serviceProviders[indexPath.row].name
                    }
                }
            case SegueIdentifier.ServiceRequestSummary.rawValue:
                if let srsvc = segue.destination as? ServiceRequestSummaryViewController {
                    srsvc.issueDescription = issueDescription
                    let sDate = startDate ?? ""
                    let eDate = endDate ?? ""
                    srsvc.serviceTime = sDate + " " + eDate
                    srsvc.serviceName = serviceName
                    srsvc.serviceGroupName = serviceGroupName
                    srsvc.imageViews = imageViews

                    if let index = tableView.indexPathForSelectedRow?.row {
                        srsvc.serviceProvidersNames = serviceProvidersNames[index]
                    } else {
                        srsvc.serviceProvidersNames = serviceProvidersNames.joined(separator: ", ")
                    }
                }
            default:
                break
            }
        }
    }

    @IBAction func sendServiceRequest(_ sender: UIButton) {
        guard hasValidAddress else {
            present(Helper.standardAlert(NSLocalizedString("Nie został zdefiniowany adres. Wybierz inny.", comment: "")), animated: true, completion: nil)
            return
        }
        guard !serviceProviders.isEmpty, IZURL.registerServiceRequestEndpoint != nil, token != nil else { return }
        // Browsing is open to everyone; ordering needs a complete profile.
        guard ProfileCompletion.requireCompleteProfile(from: self, onCompleted: {}) else { return }

        // 1:1 Android 1.4.50 DemandConsentDialog before sending service request
        let consentDialog = DemandConsentDialogViewController { [weak self] allowDemandSharing in
            self?.performSendServiceRequest(allowDemandSharing: allowDemandSharing)
        }
        present(consentDialog, animated: true)
    }

    private func performSendServiceRequest(allowDemandSharing: Bool) {
        guard hasValidAddress, !serviceProviders.isEmpty, let url = IZURL.registerServiceRequestEndpoint, let token = token else { return }

        tableViewMessageText = TableViewMessage.NoServiceProvidersFound
        LoadingView.cover()

        var encodedImages = [String]()
        if let imageViews = imageViews {
            for imv in imageViews {
                if let image = imv.image,
                   let imageData = image.jpegData(compressionQuality: 1.0) {
                    encodedImages.append(imageData.base64EncodedString())
                }
            }
        }

        var parameters: Parameters = [String: AnyObject]()
        parameters["serviceId"] = serviceId
        parameters["placeType"] = placeType.rawValue
        switch placeType {
        case .GPS:
            if let lat = serviceAddress?.coordinates?.latitude {
                parameters["lat"] = String(lat)
            }
            if let lng = serviceAddress?.coordinates?.longitude {
                parameters["lng"] = String(lng)
            }
        case .OtherAddress:
            parameters["countryId"] = serviceAddress?.countryId
            parameters["city"] = serviceAddress?.city
            parameters["street"] = serviceAddress?.street
            parameters["number"] = serviceAddress?.number
            parameters["postalCode"] = serviceAddress?.postalCode
        default:
            break
        }

        if let startDate = startDate, let startDateDate = Helper.dateFormat(Constants.LiteralDateTimeFormat).date(from: startDate) {
            parameters["startDateTime"] = Helper.dateFormat(Constants.DefaultDateTimeFormat2).string(from: startDateDate)
        }
        if let endDate = endDate, let endDateDate = Helper.dateFormat(Constants.LiteralDateTimeFormat).date(from: endDate) {
            parameters["endDateTime"] = Helper.dateFormat(Constants.DefaultDateTimeFormat2).string(from: endDateDate)
        }
        parameters["photos"] = encodedImages
        parameters["issueDescription"] = issueDescription
        parameters["serviceProviders"] = Helper.ServiceProvidersIds(tableView.indexPathForSelectedRow?.row, serviceProviders: serviceProviders)
        parameters["allowDemandSharing"] = allowDemandSharing
        parameters["shareWithOtherProviders"] = allowDemandSharing

        let headers = ["Content-Type": ContentType.json, "Authorization": token]

        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: parameters, encoding: JSONEncoding.default, headers: headers)
            .responseJSON { [weak self] response in
                guard let self = self else { return }

                guard response.result.isSuccess else {
                    self.serviceProviders.removeAll()
                    self.tableViewMessageText = response.result.error?.localizedDescription ?? Constants.defaultErrorMessage
                    self.tableView.reloadData()
                    self.updateEmptyState()
                    self.refreshControl.endRefreshing()
                    LoadingView.hide()
                    return
                }

                if let statusCode = response.response?.statusCode,
                   let httpCode = HTTPStatusCode(rawValue: statusCode) {
                    switch httpCode {
                    case .ok:
                        LoadingView.hide()
                        let alert = Helper.standardAlert(NSLocalizedString("Zlecenie zostało wysłane", comment: "")) { [weak self] in
                            self?.performSegue(withIdentifier: SegueIdentifier.ServiceRequestSummary.rawValue, sender: self)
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
                self.refreshControl.endRefreshing()
                LoadingView.hide()
            }
    }
}

extension OrderServiceStep5ViewController: UIPopoverPresentationControllerDelegate {
    func adaptivePresentationStyle(for controller: UIPresentationController, traitCollection: UITraitCollection) -> UIModalPresentationStyle {
        return .none
    }
}

extension OrderServiceStep5ViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return serviceProviders.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: CellIdentifier.ServiceProvider.rawValue, for: indexPath) as? ServiceProviderTableViewCell else {
            return UITableViewCell()
        }
        cell.fillWith(serviceProviders[indexPath.row], serviceName, indexPath)
        return cell
    }

    func tableView(_ tableView: UITableView, willSelectRowAt indexPath: IndexPath) -> IndexPath? {
        if indexPath == tableView.indexPathForSelectedRow {
            tableView.deselectRow(at: indexPath, animated: true)
            sendServiceRequestButton.setTitle(NSLocalizedString("Zapytaj wszystkich", comment: ""), for: .normal)
            return nil
        }
        sendServiceRequestButton.setTitle(NSLocalizedString("Zapytaj", comment: ""), for: .normal)
        return indexPath
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let serviceProvider = serviceProviders[indexPath.row]
        if let lat = serviceProvider.address?.coordinates?.latitude,
           let lng = serviceProvider.address?.coordinates?.longitude,
           (abs(lat) > 0.0001 || abs(lng) > 0.0001) {
            let location = CLLocation(latitude: lat, longitude: lng)
            Helper.centerMapOnLocation(location, mapView)
        }
    }
}
