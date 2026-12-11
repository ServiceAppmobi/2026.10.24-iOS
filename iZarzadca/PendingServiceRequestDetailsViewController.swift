//
//  PendingServiceRequestDetailsViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 order_details_activity.xml Parity)
//

import UIKit
import KeychainSwift
import SwiftyJSON
import Alamofire

class PendingServiceRequestDetailsViewController: UIViewController {

    @IBOutlet private weak var issueDescriptionLabel: UILabel!
    @IBOutlet private weak var dateTimeLabel: UILabel!
    @IBOutlet private weak var serviceNameLabel: UILabel!
    @IBOutlet private weak var addressLabel: UILabel!

    @IBOutlet private weak var attachementHeaderLabel: UILabel!
    @IBOutlet private weak var attachement1ImageView: UIImageView!
    @IBOutlet private weak var attachement2ImageView: UIImageView!
    @IBOutlet private weak var attachement3ImageView: UIImageView!

    var pendingServiceRequestDetails: PendingServiceRequestDetails?
    var serviceRequestId: String?

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ServiceTheme.androidInputBg
        navigationItem.title = ServiceAppI18n.tr("details_of_order")

        view.subviews.forEach { $0.isHidden = true }
        setupAndroidScrollLayout()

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

    deinit {
        NotificationCenter.default.removeObserver(self)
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

    private func makeInfoCard(iconName: String, text: String) -> UIView {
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
        lbl.font = ServiceTheme.regularFont(14)
        lbl.textColor = ServiceTheme.androidText1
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
        guard let details = self.pendingServiceRequestDetails else { return }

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

        let addr = [details.street, details.postalCode, details.city]
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
        if !addr.isEmpty {
            contentStack.addArrangedSubview(makeSectionLabel(ServiceAppI18n.tr("address_label")))
            contentStack.addArrangedSubview(makeInfoCard(iconName: "mappin.and.ellipse", text: addr))
        }
    }

    @objc func loadServiceRequestDetails() {
        guard let token = Helper.getToken(),
              let url = IZURL.getPendingServiceRequestsDetails,
              let pendingServiceRequestId = self.serviceRequestId else { return }

        let headers = ["Authorization": token]
        let parameters = ["id": pendingServiceRequestId]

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
                            self.pendingServiceRequestDetails = PendingServiceRequestDetails(JSON(data))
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
