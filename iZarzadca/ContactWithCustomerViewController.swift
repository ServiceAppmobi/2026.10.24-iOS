//
//  ContactWithCustomerViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 order_details_activity.xml Parity)
//
//  Shown immediately after accepting an order:
//  - Green WhatsApp button (#25D366)
//  - Call by Phone button (outlined #3F9CFF)
//  - Save in Calendar button
//  - Show Route on Map button
//  - Back to list button
//

import UIKit
import KeychainSwift
import SwiftyJSON
import Alamofire

protocol ContactWithCustomerViewControllerDelegate: AnyObject {
    func refreshData()
}

class ContactWithCustomerViewController: UIViewController {

    weak var delegate: ContactWithCustomerViewControllerDelegate?

    // Keep storyboard IBOutlets connected (hidden)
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

    @IBOutlet private weak var saveInCalendarButton: UIButton!
    @IBOutlet private weak var callToCustomerButton: UIButton!
    @IBOutlet private weak var backButton: UIButton!

    var acceptedServiceRequestDetails: AcceptedServiceRequestDetails? {
        didSet {
            if isViewLoaded { updateUI() }
        }
    }
    var acceptedServiceRequestId: String?

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    @IBAction func back(_ sender: UIButton) {
        performSegue(withIdentifier: SegueIdentifier.PendingServiceRequests.rawValue, sender: self)
    }

    @IBAction func saveInCalendar(_ sender: UIButton) {
        saveInCalendarTapped()
    }

    @IBAction func callToCustomer(_ sender: UIButton) {
        callByPhoneTapped()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ServiceTheme.androidInputBg
        navigationItem.title = ServiceAppI18n.tr("details_of_order")

        view.subviews.forEach { $0.isHidden = true }
        setupAndroidScrollLayout()
        loadServiceRequestDetails()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        navigationItem.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: self, action: #selector(backToListTapped))
    }

    private func setupAndroidScrollLayout() {
        scrollView.backgroundColor = ServiceTheme.androidInputBg
        scrollView.alwaysBounceVertical = true
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        contentStack.axis = .vertical
        contentStack.alignment = .fill
        contentStack.spacing = 12
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 16),
            contentStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            contentStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -24)
        ])
    }

    private func makeSectionLabel(_ text: String) -> UILabel {
        let lbl = UILabel()
        lbl.text = text
        lbl.font = ServiceTheme.mediumFont(13)
        lbl.textColor = ServiceTheme.androidText1
        return lbl
    }

    private func makeInfoCard(iconName: String, text: String, isLink: Bool = false) -> UIView {
        let card = ServiceTheme.makeMaterialCard(cornerRadius: 10)
        let row = UIStackView()
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 12
        row.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(row)

        let cfg = UIImage.SymbolConfiguration(pointSize: 16, weight: .medium)
        let iv = UIImageView(image: UIImage(systemName: iconName, withConfiguration: cfg))
        iv.tintColor = ServiceTheme.androidMain
        iv.contentMode = .scaleAspectFit
        iv.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            iv.widthAnchor.constraint(equalToConstant: 20),
            iv.heightAnchor.constraint(equalToConstant: 20)
        ])

        let lbl = UILabel()
        lbl.text = text.isEmpty ? "—" : text
        lbl.font = isLink ? ServiceTheme.semiboldFont(14) : ServiceTheme.regularFont(14)
        lbl.textColor = isLink ? ServiceTheme.androidMain : ServiceTheme.androidText1
        lbl.numberOfLines = 0

        row.addArrangedSubview(iv)
        row.addArrangedSubview(lbl)

        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: card.topAnchor, constant: 14),
            row.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -14),
            row.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
            row.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14)
        ])
        return card
    }

    func updateUI() {
        guard let details = self.acceptedServiceRequestDetails else { return }

        contentStack.arrangedSubviews.forEach {
            contentStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }

        contentStack.addArrangedSubview(makeInfoCard(iconName: "wrench.and.screwdriver.fill", text: details.serviceName))

        if let sDateTime = details.startDateTime {
            contentStack.addArrangedSubview(makeSectionLabel(ServiceAppI18n.tr("from_label")))
            contentStack.addArrangedSubview(makeInfoCard(iconName: "calendar", text: Helper.dateFormat(Constants.LiteralDateTimeFormat).string(from: sDateTime)))
        }

        if let eDateTime = details.endDateTime {
            contentStack.addArrangedSubview(makeSectionLabel(ServiceAppI18n.tr("to_label")))
            contentStack.addArrangedSubview(makeInfoCard(iconName: "calendar", text: Helper.dateFormat(Constants.LiteralDateTimeFormat).string(from: eDateTime)))
        }

        let desc = details.issueDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        if !desc.isEmpty {
            contentStack.addArrangedSubview(makeSectionLabel(ServiceAppI18n.tr("description_label")))
            contentStack.addArrangedSubview(makeInfoCard(iconName: "doc.text.fill", text: desc))
        }

        let addr = [
            [details.street, details.number].filter { !$0.isEmpty }.joined(separator: " "),
            [details.postalCode, details.city].filter { !$0.isEmpty }.joined(separator: " "),
            details.country
        ].filter { !$0.isEmpty }.joined(separator: ", ")

        if !addr.isEmpty {
            contentStack.addArrangedSubview(makeSectionLabel(ServiceAppI18n.tr("address_label")))
            contentStack.addArrangedSubview(makeInfoCard(iconName: "mappin.and.ellipse", text: addr))
        }

        contentStack.addArrangedSubview(makeSectionLabel(ServiceAppI18n.tr("customer_label")))
        contentStack.addArrangedSubview(makeInfoCard(iconName: "person.fill", text: "\(details.name) \(details.lastname)".trimmingCharacters(in: .whitespaces)))

        let phoneCard = makeInfoCard(iconName: "phone.fill", text: details.phone, isLink: !details.phone.isEmpty)
        if !details.phone.isEmpty {
            phoneCard.isUserInteractionEnabled = true
            phoneCard.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(callByPhoneTapped)))
        }
        contentStack.addArrangedSubview(phoneCard)

        if !details.email.trimmingCharacters(in: .whitespaces).isEmpty {
            contentStack.addArrangedSubview(makeInfoCard(iconName: "envelope.fill", text: details.email))
        }

        let spacer = UIView()
        spacer.heightAnchor.constraint(equalToConstant: 8).isActive = true
        contentStack.addArrangedSubview(spacer)

        if !details.phone.trimmingCharacters(in: .whitespaces).isEmpty {
            let whatsappBtn = ServiceTheme.makeAndroidWhatsAppButton(title: ServiceAppI18n.tr("call_by_whatsapp"), height: 52)
            whatsappBtn.addTarget(self, action: #selector(whatsappTapped), for: .touchUpInside)
            contentStack.addArrangedSubview(whatsappBtn)

            let callBtn = ServiceTheme.makeAndroidOutlinedButton(title: ServiceAppI18n.tr("call_by_phone"), iconName: "phone.fill", height: 52)
            callBtn.addTarget(self, action: #selector(callByPhoneTapped), for: .touchUpInside)
            contentStack.addArrangedSubview(callBtn)
        }

        let calendarBtn = ServiceTheme.makeAndroidSolidBlueButton(title: ServiceAppI18n.tr("save_in_calendar"), iconName: "calendar.badge.plus", height: 52)
        calendarBtn.addTarget(self, action: #selector(saveInCalendarTapped), for: .touchUpInside)
        contentStack.addArrangedSubview(calendarBtn)

        if !addr.isEmpty || (details.lat != 0 || details.lng != 0) {
            let routeBtn = ServiceTheme.makeAndroidGradientButton(title: "  " + ServiceAppI18n.tr("show_route"), height: 52)
            if let icon = UIImage(systemName: "map.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 16, weight: .semibold)) {
                routeBtn.setImage(icon, for: .normal)
                routeBtn.tintColor = .white
            }
            routeBtn.addTarget(self, action: #selector(showRouteTapped), for: .touchUpInside)
            contentStack.addArrangedSubview(routeBtn)
        }

        let doneBtn = ServiceTheme.makeAndroidOutlinedButton(title: NSLocalizedString("Powrót do listy", comment: ""), height: 48)
        doneBtn.addTarget(self, action: #selector(backToListTapped), for: .touchUpInside)
        contentStack.addArrangedSubview(doneBtn)
    }

    @objc private func backToListTapped() {
        performSegue(withIdentifier: SegueIdentifier.PendingServiceRequests.rawValue, sender: self)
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
            lat: details.lat != 0 ? details.lat : nil,
            lng: details.lng != 0 ? details.lng : nil,
            label: details.serviceName
        )
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let identifier = segue.identifier, identifier == SegueIdentifier.SaveEventInCalendar.rawValue,
           let seicvc = segue.destination as? SaveEventInCalendarViewController,
           let details = acceptedServiceRequestDetails {
            seicvc.acceptedServiceRequestDetails = details
        }
    }

    @objc func loadServiceRequestDetails() {
        guard let token = Helper.getToken(),
              let url = IZURL.getAcceptedServiceRequestsDetails,
              let acceptedServiceRequestId = self.acceptedServiceRequestId else { return }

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
                            self.acceptedServiceRequestDetails = AcceptedServiceRequestDetails(JSON(data))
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
