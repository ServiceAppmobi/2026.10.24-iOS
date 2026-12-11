//
//  DynamicMapViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — Open Requests Map with Stateless TopBar & Responsive Controls)
//

import UIKit
import MapKit
import Alamofire
import SwiftyJSON
import KeychainSwift

class DynamicMapViewController: UIViewController, MKMapViewDelegate {

    var token: String?
    private let mapView = MKMapView()
    private var annotations: [CustomPointAnnotation] = []
    private var topBar: TopBar!
    private var controlsTrailingConstraint: NSLayoutConstraint?
    private var controlsBottomConstraint: NSLayoutConstraint?
    private var lastMetrics: ResponsiveMetrics?

    // Preserve optional storyboard outlets if loaded from Promote.storyboard
    @IBOutlet weak var mapContainerView: UIView?
    @IBOutlet weak var filterButton: UIButton?
    @IBOutlet weak var myLocationButton: UIButton?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ServiceTheme.androidInputBg

        if token == nil {
            token = Helper.getToken()
        }
        setupTopBarAndMap()
        loadDynamicPins()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    override func viewWillDisappear(_ animated: Bool) {
        navigationController?.setNavigationBarHidden(false, animated: animated)
        super.viewWillDisappear(animated)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let m = ResponsiveMetrics.forView(view)
        guard m != lastMetrics else { return }
        lastMetrics = m
        topBar.render(state: makeTopBarState(metrics: m), animated: false)
        controlsTrailingConstraint?.constant = -m.horizontalMargin
        controlsBottomConstraint?.constant = -(m.sectionSpacing + 8)
    }

    private func makeTopBarState(metrics: ResponsiveMetrics) -> TopBar.State {
        TopBar.State(
            title: ServiceAppI18n.tr("open_requests_map"),
            showsBackButton: true,
            trailing: .iconButton(
                symbolName: "arrow.clockwise",
                tintColor: ServiceTheme.androidMain,
                accessibilityLabel: ServiceAppI18n.tr("refresh_list")
            ),
            stepProgress: nil,
            backgroundColor: ServiceTheme.m3Surface,
            titleColor: ServiceTheme.androidDarkText,
            accentColor: ServiceTheme.androidMain,
            borderColor: ServiceTheme.androidLineColor,
            metrics: metrics
        )
    }

    @objc private func closeTapped() {
        if let nav = navigationController, nav.viewControllers.count > 1 {
            nav.popViewController(animated: true)
        } else {
            dismiss(animated: true)
        }
    }

    func setupTopBarAndMap() {
        let m = ResponsiveMetrics.forView(view)

        topBar = TopBar(
            state: makeTopBarState(metrics: m),
            actions: TopBar.Actions(
                onBack: { [weak self] in self?.closeTapped() },
                onTrailingTap: { [weak self] in self?.loadDynamicPins() }
            )
        )
        view.addSubview(topBar)

        let divider = UIView()
        divider.backgroundColor = ServiceTheme.androidLineColor
        divider.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(divider)

        let host: UIView = mapContainerView ?? view
        mapView.delegate = self
        mapView.isZoomEnabled = true
        mapView.isScrollEnabled = true
        mapView.isRotateEnabled = true
        mapView.showsUserLocation = true
        mapView.showsCompass = true
        mapView.showsScale = true
        mapView.translatesAutoresizingMaskIntoConstraints = false
        host.addSubview(mapView)

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            divider.topAnchor.constraint(equalTo: topBar.bottomAnchor),
            divider.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            divider.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            divider.heightAnchor.constraint(equalToConstant: 1),

            mapView.topAnchor.constraint(equalTo: host === view ? divider.bottomAnchor : host.topAnchor),
            mapView.leadingAnchor.constraint(equalTo: host.leadingAnchor),
            mapView.trailingAnchor.constraint(equalTo: host.trailingAnchor),
            mapView.bottomAnchor.constraint(equalTo: host.bottomAnchor)
        ])

        // Responsive Zoom +/- and Fit-All floating controls matching Android 1.4.50
        let btnSize = m.mapExpandButtonSize + 2
        let fitBtn = AndroidMapHelper.makeMapOverlayButton(symbol: "scope", size: btnSize)
        fitBtn.tintColor = ServiceTheme.androidMain
        fitBtn.addTarget(self, action: #selector(fitAllTapped), for: .touchUpInside)

        let zoomIn = AndroidMapHelper.makeMapOverlayButton(symbol: "plus", size: btnSize)
        zoomIn.addTarget(self, action: #selector(zoomInTapped), for: .touchUpInside)

        let zoomOut = AndroidMapHelper.makeMapOverlayButton(symbol: "minus", size: btnSize)
        zoomOut.addTarget(self, action: #selector(zoomOutTapped), for: .touchUpInside)

        let controls = UIStackView(arrangedSubviews: [fitBtn, zoomIn, zoomOut])
        controls.axis = .vertical
        controls.spacing = m.itemSpacing
        controls.translatesAutoresizingMaskIntoConstraints = false
        host.addSubview(controls)

        let trailing = controls.trailingAnchor.constraint(equalTo: host.trailingAnchor, constant: -m.horizontalMargin)
        let bottom = controls.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -(m.sectionSpacing + 8))
        controlsTrailingConstraint = trailing
        controlsBottomConstraint = bottom

        NSLayoutConstraint.activate([trailing, bottom])

        let defaultCenter = CLLocationCoordinate2D(latitude: 52.2297, longitude: 21.0122)
        AndroidMapHelper.safeSetRegion(
            MKCoordinateRegion(center: defaultCenter, span: MKCoordinateSpan(latitudeDelta: 0.2, longitudeDelta: 0.2)),
            on: mapView,
            animated: false
        )
    }

    @objc private func zoomInTapped() {
        var r = mapView.region
        r.span.latitudeDelta = max(r.span.latitudeDelta * 0.5, 0.001)
        r.span.longitudeDelta = max(r.span.longitudeDelta * 0.5, 0.001)
        AndroidMapHelper.safeSetRegion(r, on: mapView, animated: true)
    }

    @objc private func zoomOutTapped() {
        var r = mapView.region
        r.span.latitudeDelta = min(r.span.latitudeDelta * 2.0, 120.0)
        r.span.longitudeDelta = min(r.span.longitudeDelta * 2.0, 160.0)
        AndroidMapHelper.safeSetRegion(r, on: mapView, animated: true)
    }

    @objc private func fitAllTapped() {
        let fallbackUser: User? = Helper.getUserData().flatMap {
            try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData($0) as? User
        }
        AndroidMapHelper.fitMap(mapView, to: annotations, fallbackUser: fallbackUser)
    }

    @objc func loadDynamicPins() {
        guard let url = IZURL.openRequestsMapEndpoint, let token = token else { return }

        LoadingView.cover()
        let headers = ["Authorization": token]

        AlamofireSessionManager.sharedInstance
            .request(url, method: .get, encoding: URLEncoding.default, headers: headers)
            .responseJSON { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }

                guard response.result.isSuccess, let value = response.result.value else {
                    self.present(Helper.standardAlert(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage), animated: true)
                    return
                }

                let code = response.response?.statusCode ?? 0
                let json = JSON(value)
                if code >= 400 {
                    let msg = json["message"].string ?? json["Message"].string ?? Constants.defaultErrorMessage
                    self.present(Helper.standardAlert(msg), animated: true)
                    return
                }

                self.mapView.removeAnnotations(self.annotations)
                self.annotations.removeAll()

                let pins = json.array ?? json["pins"].array ?? []
                var idx = 1
                for pin in pins {
                    let lat = AndroidMapHelper.parseCoordinate(pin, keys: ["lat", "latitude", "Lat", "Latitude"])
                    let lng = AndroidMapHelper.parseCoordinate(pin, keys: ["lng", "longitude", "Lng", "Longitude"])
                    guard abs(lat) > 0.0001 || abs(lng) > 0.0001 else { continue }
                    let serviceType = pin["serviceType"].string ?? pin["serviceName"].stringValue
                    let city = pin["city"].stringValue

                    let ann = CustomPointAnnotation()
                    ann.coordinate = CLLocationCoordinate2D(latitude: lat, longitude: lng)
                    ann.nr = idx
                    ann.title = serviceType.isEmpty ? "ServiceApp #\(idx)" : "\(idx). \(serviceType)"
                    ann.subtitle = city
                    self.annotations.append(ann)
                    idx += 1
                }

                if !self.annotations.isEmpty {
                    self.mapView.addAnnotations(self.annotations)
                }
                self.fitAllTapped()
            }
    }

    @IBAction func filterTapped(_ sender: UIButton) {
        loadDynamicPins()
    }

    @IBAction func myLocationTapped(_ sender: UIButton) {
        fitAllTapped()
    }

    func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        return AndroidMapHelper.annotationView(for: annotation, in: mapView)
    }
}
