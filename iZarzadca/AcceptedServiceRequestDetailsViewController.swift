//
//  AcceptedServiceRequestDetailsViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — Compact Screen-Fitted Android 1.4.50 Order Details)
//
//  - All order details & all 4 action buttons fit cleanly on screen immediately upon opening:
//    * Compact Service Header Card + 2-column From/To Date row
//    * Compact Description & Address cards
//    * Single grouped Customer Card (Name + tappable Phone + Email)
//    * Sticky Docked 2x2 Bottom Action Bar: [WhatsApp | Call] + [Calendar | Route]
//

import UIKit
import MapKit
import CoreLocation
import KeychainSwift
import SwiftyJSON
import Alamofire

class AcceptedServiceRequestDetailsViewController: UIViewController {

    // Preserve Storyboard outlets (hidden while compact Android 1.4.50 layout renders)
    @IBOutlet private weak var issueDescriptionLabel: UILabel!
    @IBOutlet private weak var dateTimeLabel: UILabel!
    @IBOutlet private weak var serviceNameLabel: UILabel!
    @IBOutlet private weak var customerLabel: UILabel!
    @IBOutlet private weak var phoneLabel: UILabel!
    @IBOutlet private weak var emailLabel: UILabel!
    @IBOutlet private weak var addressLabel: UILabel!

    @IBOutlet private weak var attachement1ImageView: UIImageView!
    @IBOutlet private weak var attachement2ImageView: UIImageView!
    @IBOutlet private weak var attachement3ImageView: UIImageView!

    var acceptedServiceRequestDetails: AcceptedServiceRequestDetails?
    var serviceRequestId: String?

    private var destinationLat: Double?
    private var destinationLng: Double?

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private let footerView = UIView()
    private let footerStack = UIStackView()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ServiceTheme.androidInputBg
        navigationItem.title = ServiceAppI18n.tr("details_of_order")

        view.subviews.forEach { $0.isHidden = true }
        setupCompactScreenLayout()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(loadServiceRequestDetails),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )

        loadServiceRequestDetails()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        navigationItem.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: self, action: #selector(self.goBackToPreviousController(_:)))
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        ArrivalTrackingManager.shared.presentConsentIfNeeded(from: self)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        refreshGradientButtons(in: footerStack)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    private func refreshGradientButtons(in view: UIView) {
        if let btn = view as? UIButton {
            ServiceTheme.refreshAndroidGradientFrame(btn)
        }
        view.subviews.forEach { refreshGradientButtons(in: $0) }
    }

    private func setupCompactScreenLayout() {
        let m = ResponsiveMetrics.forView(view)

        // Sticky docked action bar at bottom so ALL buttons are immediately visible on screen
        footerView.backgroundColor = .white
        footerView.layer.shadowColor = UIColor.black.cgColor
        footerView.layer.shadowOpacity = 0.07
        footerView.layer.shadowRadius = 8
        footerView.layer.shadowOffset = CGSize(width: 0, height: -2)
        footerView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(footerView)

        let topLine = UIView()
        topLine.backgroundColor = UIColor(red: 226/255.0, green: 232/255.0, blue: 240/255.0, alpha: 1.0)
        topLine.translatesAutoresizingMaskIntoConstraints = false
        footerView.addSubview(topLine)

        footerStack.axis = .vertical
        footerStack.alignment = .fill
        footerStack.spacing = 8
        footerStack.translatesAutoresizingMaskIntoConstraints = false
        footerView.addSubview(footerStack)

        scrollView.backgroundColor = ServiceTheme.androidInputBg
        scrollView.alwaysBounceVertical = true
        scrollView.showsVerticalScrollIndicator = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        contentStack.axis = .vertical
        contentStack.alignment = .fill
        contentStack.spacing = 8
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            footerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            footerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            footerView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            topLine.topAnchor.constraint(equalTo: footerView.topAnchor),
            topLine.leadingAnchor.constraint(equalTo: footerView.leadingAnchor),
            topLine.trailingAnchor.constraint(equalTo: footerView.trailingAnchor),
            topLine.heightAnchor.constraint(equalToConstant: 1),

            footerStack.topAnchor.constraint(equalTo: footerView.topAnchor, constant: 10),
            footerStack.leadingAnchor.constraint(equalTo: footerView.leadingAnchor, constant: m.horizontalMargin),
            footerStack.trailingAnchor.constraint(equalTo: footerView.trailingAnchor, constant: -m.horizontalMargin),
            footerStack.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -10),

            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: footerView.topAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 10),
            contentStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: m.horizontalMargin),
            contentStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -m.horizontalMargin),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -12)
        ])
    }

    private func makeCompactInfoCard(caption: String?, iconName: String, text: String, boldValue: Bool = false) -> UIView {
        let m = ResponsiveMetrics.forView(view)
        let card = ServiceTheme.makeMaterialCard(cornerRadius: 11)
        let row = UIStackView()
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 10
        row.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(row)

        let cfg = UIImage.SymbolConfiguration(pointSize: 15, weight: .medium)
        let iv = UIImageView(image: UIImage(systemName: iconName, withConfiguration: cfg))
        iv.tintColor = ServiceTheme.androidMain
        iv.contentMode = .scaleAspectFit
        iv.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            iv.widthAnchor.constraint(equalToConstant: 18),
            iv.heightAnchor.constraint(equalToConstant: 18)
        ])

        let textCol = UIStackView()
        textCol.axis = .vertical
        textCol.spacing = 2

        if let cap = caption, !cap.isEmpty {
            let capLbl = UILabel()
            capLbl.text = cap.uppercased()
            capLbl.font = ServiceTheme.boldFont(m.fontSize(10))
            capLbl.textColor = ServiceTheme.androidText2
            textCol.addArrangedSubview(capLbl)
        }

        let lbl = UILabel()
        lbl.text = text.isEmpty ? "—" : text
        lbl.font = boldValue ? ServiceTheme.semiboldFont(m.fontSize(14.5)) : ServiceTheme.regularFont(m.fontSize(13.5))
        lbl.textColor = ServiceTheme.androidText1
        lbl.numberOfLines = 0
        textCol.addArrangedSubview(lbl)

        row.addArrangedSubview(iv)
        row.addArrangedSubview(textCol)

        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: card.topAnchor, constant: 9),
            row.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -9),
            row.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 12),
            row.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -12)
        ])
        return card
    }

    private func makeCustomerGroupedCard(fullName: String, phone: String, email: String) -> UIView {
        let m = ResponsiveMetrics.forView(view)
        let card = ServiceTheme.makeMaterialCard(cornerRadius: 11)
        let vStack = UIStackView()
        vStack.axis = .vertical
        vStack.spacing = 7
        vStack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(vStack)

        let headerLbl = UILabel()
        headerLbl.text = ServiceAppI18n.tr("customer_label").uppercased()
        headerLbl.font = ServiceTheme.boldFont(m.fontSize(10))
        headerLbl.textColor = ServiceTheme.androidText2
        vStack.addArrangedSubview(headerLbl)

        func addLine(icon: String, value: String, isLink: Bool = false, tapAction: Selector? = nil) {
            let line = UIStackView()
            line.axis = .horizontal
            line.alignment = .center
            line.spacing = 9

            let iv = UIImageView(image: UIImage(systemName: icon, withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .medium)))
            iv.tintColor = ServiceTheme.androidMain
            iv.contentMode = .scaleAspectFit
            iv.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                iv.widthAnchor.constraint(equalToConstant: 17),
                iv.heightAnchor.constraint(equalToConstant: 17)
            ])

            let lbl = UILabel()
            lbl.text = value.isEmpty ? "—" : value
            lbl.font = isLink ? ServiceTheme.semiboldFont(m.fontSize(13.5)) : ServiceTheme.regularFont(m.fontSize(13.5))
            lbl.textColor = isLink ? ServiceTheme.androidMain : ServiceTheme.androidText1
            lbl.numberOfLines = 1
            lbl.adjustsFontSizeToFitWidth = true
            lbl.minimumScaleFactor = 0.85

            line.addArrangedSubview(iv)
            line.addArrangedSubview(lbl)
            if let sel = tapAction {
                line.isUserInteractionEnabled = true
                line.addGestureRecognizer(UITapGestureRecognizer(target: self, action: sel))
            }
            vStack.addArrangedSubview(line)
        }

        addLine(icon: "person.fill", value: fullName)
        if !phone.trimmingCharacters(in: .whitespaces).isEmpty {
            addLine(icon: "phone.fill", value: phone, isLink: true, tapAction: #selector(callByPhoneTapped))
        }
        if !email.trimmingCharacters(in: .whitespaces).isEmpty {
            addLine(icon: "envelope.fill", value: email)
        }

        NSLayoutConstraint.activate([
            vStack.topAnchor.constraint(equalTo: card.topAnchor, constant: 9),
            vStack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -9),
            vStack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 12),
            vStack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -12)
        ])
        return card
    }

    func updateUI() {
        guard let details = self.acceptedServiceRequestDetails else { return }
        let m = ResponsiveMetrics.forView(view)

        contentStack.arrangedSubviews.forEach {
            contentStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
        footerStack.arrangedSubviews.forEach {
            footerStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }

        // 1. Service name card
        contentStack.addArrangedSubview(
            makeCompactInfoCard(caption: nil, iconName: "wrench.and.screwdriver.fill", text: details.serviceName, boldValue: true)
        )

        // 2. Side-by-side From | To dates (saves huge vertical space so all cards fit on one screen!)
        var dateCards: [UIView] = []
        if let sDateTime = details.startDateTime {
            let sStr = Helper.dateFormat(Constants.LiteralDateTimeFormat).string(from: sDateTime)
            dateCards.append(makeCompactInfoCard(caption: ServiceAppI18n.tr("from_label"), iconName: "calendar", text: sStr))
        }
        if let eDateTime = details.endDateTime {
            let eStr = Helper.dateFormat(Constants.LiteralDateTimeFormat).string(from: eDateTime)
            dateCards.append(makeCompactInfoCard(caption: ServiceAppI18n.tr("to_label"), iconName: "calendar", text: eStr))
        }
        if dateCards.count == 2 {
            let dateRow = UIStackView(arrangedSubviews: dateCards)
            dateRow.axis = .horizontal
            dateRow.distribution = .fillEqually
            dateRow.spacing = 8
            contentStack.addArrangedSubview(dateRow)
        } else if let only = dateCards.first {
            contentStack.addArrangedSubview(only)
        }

        // 3. Description
        let desc = details.issueDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        if !desc.isEmpty {
            contentStack.addArrangedSubview(
                makeCompactInfoCard(caption: ServiceAppI18n.tr("description_label"), iconName: "doc.text.fill", text: desc)
            )
        }

        // 4. Address
        let addr = [
            [details.street, details.number].filter { !$0.isEmpty }.joined(separator: " "),
            [details.postalCode, details.city].filter { !$0.isEmpty }.joined(separator: " "),
            details.country
        ].filter { !$0.isEmpty }.joined(separator: ", ")

        if !addr.isEmpty {
            contentStack.addArrangedSubview(
                makeCompactInfoCard(caption: ServiceAppI18n.tr("address_label"), iconName: "mappin.and.ellipse", text: addr)
            )
        }

        // 5. Grouped Customer Card (Name + Phone + Email)
        let fullName = "\(details.name) \(details.lastname)".trimmingCharacters(in: .whitespaces)
        contentStack.addArrangedSubview(
            makeCustomerGroupedCard(fullName: fullName, phone: details.phone, email: details.email)
        )

        // 6. Sticky Docked 2x2 Bottom Action Grid (Always visible immediately!)
        let btnHeight = m.compactButtonHeight
        let hasPhone = !details.phone.trimmingCharacters(in: .whitespaces).isEmpty
        if hasPhone {
            let whatsappBtn = ServiceTheme.makeAndroidWhatsAppButton(title: "WhatsApp", height: btnHeight)
            whatsappBtn.titleLabel?.font = ServiceTheme.semiboldFont(m.fontSize(13))
            whatsappBtn.titleLabel?.adjustsFontSizeToFitWidth = true
            whatsappBtn.titleLabel?.minimumScaleFactor = 0.78
            whatsappBtn.addTarget(self, action: #selector(whatsappTapped), for: .touchUpInside)

            let callBtn = ServiceTheme.makeAndroidOutlinedButton(title: "Phone", iconName: "phone.fill", height: btnHeight)
            callBtn.titleLabel?.font = ServiceTheme.semiboldFont(m.fontSize(13))
            callBtn.titleLabel?.adjustsFontSizeToFitWidth = true
            callBtn.titleLabel?.minimumScaleFactor = 0.78
            callBtn.addTarget(self, action: #selector(callByPhoneTapped), for: .touchUpInside)

            let row1 = UIStackView(arrangedSubviews: [whatsappBtn, callBtn])
            row1.axis = .horizontal
            row1.distribution = .fillEqually
            row1.spacing = 8
            footerStack.addArrangedSubview(row1)
        }

        let calendarBtn = ServiceTheme.makeAndroidSolidBlueButton(title: ServiceAppI18n.tr("save_in_calendar"), iconName: "calendar.badge.plus", height: btnHeight)
        calendarBtn.contentHorizontalAlignment = .center
        calendarBtn.titleLabel?.textAlignment = .center
        calendarBtn.titleLabel?.font = ServiceTheme.semiboldFont(m.fontSize(13))
        calendarBtn.titleLabel?.adjustsFontSizeToFitWidth = true
        calendarBtn.titleLabel?.minimumScaleFactor = 0.78
        calendarBtn.addTarget(self, action: #selector(saveInCalendarTapped), for: .touchUpInside)

        let hasCoords = (destinationLat != nil && destinationLng != nil && (destinationLat != 0 || destinationLng != 0))
        if !addr.isEmpty || hasCoords {
            let routeBtn = ServiceTheme.makeAndroidGradientButton(title: ServiceAppI18n.tr("show_route"), height: btnHeight)
            routeBtn.contentHorizontalAlignment = .center
            routeBtn.titleLabel?.textAlignment = .center
            routeBtn.titleLabel?.font = ServiceTheme.semiboldFont(m.fontSize(13))
            routeBtn.titleLabel?.adjustsFontSizeToFitWidth = true
            routeBtn.titleLabel?.minimumScaleFactor = 0.78
            if let icon = UIImage(systemName: "map.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold)) {
                routeBtn.setImage(icon, for: .normal)
                routeBtn.tintColor = .white
            }
            routeBtn.addTarget(self, action: #selector(showRouteTapped), for: .touchUpInside)

            let row2 = UIStackView(arrangedSubviews: [calendarBtn, routeBtn])
            row2.axis = .horizontal
            row2.distribution = .fillEqually
            row2.spacing = 8
            footerStack.addArrangedSubview(row2)
        } else {
            footerStack.addArrangedSubview(calendarBtn)
        }

        view.setNeedsLayout()
    }

    @objc private func whatsappTapped() {
        guard let phone = acceptedServiceRequestDetails?.phone else { return }
        ServiceAppContactHelper.openWhatsApp(phone, from: self)
    }

    @objc private func callByPhoneTapped() {
        guard let phone = acceptedServiceRequestDetails?.phone else { return }
        ServiceAppContactHelper.callPhone(phone, from: self)
    }

    @objc private func saveInCalendarTapped() {
        guard let details = acceptedServiceRequestDetails else { return }
        let fullAddress = [
            [details.street, details.number].filter { !$0.isEmpty }.joined(separator: " "),
            [details.postalCode, details.city].filter { !$0.isEmpty }.joined(separator: " ")
        ].filter { !$0.isEmpty }.joined(separator: ", ")
        let notes = [
            "\(details.name) \(details.lastname)".trimmingCharacters(in: .whitespaces),
            details.phone,
            details.issueDescription
        ].filter { !$0.isEmpty }.joined(separator: "\n")

        ServiceAppContactHelper.saveInCalendar(
            title: details.serviceName,
            notes: notes,
            location: fullAddress,
            startDate: details.startDateTime,
            endDate: details.endDateTime,
            from: self
        )
    }

    @objc private func showRouteTapped() {
        guard let details = acceptedServiceRequestDetails else { return }
        let fullAddress = [
            [details.street, details.number].filter { !$0.isEmpty }.joined(separator: " "),
            [details.postalCode, details.city].filter { !$0.isEmpty }.joined(separator: " "),
            details.country
        ].filter { !$0.isEmpty }.joined(separator: ", ")

        ServiceAppContactHelper.openDirections(
            address: fullAddress,
            lat: destinationLat,
            lng: destinationLng,
            label: details.serviceName
        )
    }

    @objc func loadServiceRequestDetails() {
        guard let token = Helper.getToken(),
              let url = IZURL.getAcceptedServiceRequestsDetails,
              let acceptedServiceRequestId = self.serviceRequestId else { return }

        let headers = ["Authorization": token]
        let parameters = ["id": acceptedServiceRequestId]

        LoadingView.cover()
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: parameters, encoding: JSONEncoding.default, headers: headers)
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
                    case .ok:
                        if let data = response.result.value {
                            let jsonResponse = JSON(data)
                            let details = AcceptedServiceRequestDetails(jsonResponse)
                            self.destinationLat = details.lat != 0 ? details.lat : nil
                            self.destinationLng = details.lng != 0 ? details.lng : nil
                            self.acceptedServiceRequestDetails = details
                            self.updateUI()
                        }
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
}
