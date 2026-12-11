//
//  AskAgainViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 Re-request Screen Redesign)
//
//  Matches Android 1.4.50 Re-request layout:
//    - Cyan #10C4F7 top navigation bar with back arrow + "Re-request"
//    - Two side-by-side rows:
//        [Start date | Today  (calendar)]   [Hour | Now  (clock)]
//        [End date   | Today  (calendar)]   [Hour | Now  (clock)]
//    - Modern glowing Date Picker & 24h HH:mm Time Picker popups
//    - Large rounded bordered multiline description box
//    - Full-width royal-blue (#2152E5) "Re-request" CTA button pinned at bottom
//

import UIKit
import Alamofire
import SwiftyJSON
import KeychainSwift
import KMPlaceholderTextView

protocol AskAgainViewControllerDelegate: AnyObject {
    func refreshData()
}

class AskAgainViewController: UIViewController, UITextFieldDelegate {

    var pendingOrder: PendingOrder?
    var viewControllerInstanceCount = 0
    weak var delegate: AskAgainViewControllerDelegate?

    // Keep storyboard outlets wired so Main.storyboard loads safely without KVC crashes
    @IBOutlet private weak var startDateTextField: UITextField!
    @IBOutlet private weak var endDateTextField: UITextField!
    @IBOutlet private weak var issueDescriptionTextField: KMPlaceholderTextView!
    @IBOutlet private weak var askAgainButton: UIButton!

    // Modern Android 1.4.50 state & controls
    private var selectedStartDate: Date = Date()
    private var selectedEndDate: Date = Date().addingTimeInterval(3600)

    private let startDateValueLabel = UILabel()
    private let startHourValueLabel = UILabel()
    private let endDateValueLabel = UILabel()
    private let endHourValueLabel = UILabel()
    private let descriptionTextView = UITextView()
    private let placeholderLabel = UILabel()
    private let submitButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        hideKeyboardWhenTappedAround()

        if let sDate = pendingOrder?.startDateTime {
            selectedStartDate = sDate
        }
        if let eDate = pendingOrder?.endDateTime {
            selectedEndDate = eDate
        } else {
            selectedEndDate = selectedStartDate.addingTimeInterval(3600)
        }

        buildRedesignedUI()
        refreshDateLabels()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationItem.title = ServiceAppI18n.tr("rerequest_title")
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        navigationItem.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: self, action: #selector(self.goBackToPreviousController(_:)))
    }

    private func buildRedesignedUI() {
        // Hide legacy storyboard subviews cleanly while preserving IBOutlet connections
        view.subviews.forEach { $0.isHidden = true }
        view.backgroundColor = .white

        let contentStack = UIStackView()
        contentStack.axis = .vertical
        contentStack.spacing = 18
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(contentStack)

        // Row 1: Start date | Hour
        let startRow = UIStackView(arrangedSubviews: [
            makePickerField(
                caption: ServiceAppI18n.tr("start_date"),
                valueLabel: startDateValueLabel,
                symbolName: "calendar",
                action: #selector(pickStartDate)
            ),
            makePickerField(
                caption: ServiceAppI18n.tr("hour_label"),
                valueLabel: startHourValueLabel,
                symbolName: "clock",
                action: #selector(pickStartTime)
            )
        ])
        startRow.axis = .horizontal
        startRow.distribution = .fillEqually
        startRow.spacing = 16
        contentStack.addArrangedSubview(startRow)

        // Row 2: End date | Hour
        let endRow = UIStackView(arrangedSubviews: [
            makePickerField(
                caption: ServiceAppI18n.tr("end_date"),
                valueLabel: endDateValueLabel,
                symbolName: "calendar",
                action: #selector(pickEndDate)
            ),
            makePickerField(
                caption: ServiceAppI18n.tr("hour_label"),
                valueLabel: endHourValueLabel,
                symbolName: "clock",
                action: #selector(pickEndTime)
            )
        ])
        endRow.axis = .horizontal
        endRow.distribution = .fillEqually
        endRow.spacing = 16
        contentStack.addArrangedSubview(endRow)

        // Large bordered description box
        let descContainer = UIView()
        descContainer.backgroundColor = .white
        descContainer.layer.cornerRadius = 10
        descContainer.layer.borderWidth = 1.2
        descContainer.layer.borderColor = ServiceTheme.fieldBorderGray.cgColor
        descContainer.translatesAutoresizingMaskIntoConstraints = false

        descriptionTextView.font = ServiceTheme.regularFont(15)
        descriptionTextView.textColor = UIColor(white: 0.12, alpha: 1.0)
        descriptionTextView.backgroundColor = .clear
        descriptionTextView.delegate = self
        descriptionTextView.text = pendingOrder?.issueDescription ?? ""
        descriptionTextView.textContainerInset = UIEdgeInsets(top: 12, left: 10, bottom: 12, right: 10)
        descriptionTextView.translatesAutoresizingMaskIntoConstraints = false
        descContainer.addSubview(descriptionTextView)

        placeholderLabel.text = ServiceAppI18n.tr("rerequest_placeholder")
        placeholderLabel.font = ServiceTheme.regularFont(15)
        placeholderLabel.textColor = ServiceTheme.fieldLabelGray
        placeholderLabel.numberOfLines = 0
        placeholderLabel.translatesAutoresizingMaskIntoConstraints = false
        placeholderLabel.isHidden = !Helper.trim(descriptionTextView.text).isEmpty
        descContainer.addSubview(placeholderLabel)

        NSLayoutConstraint.activate([
            descriptionTextView.topAnchor.constraint(equalTo: descContainer.topAnchor),
            descriptionTextView.leadingAnchor.constraint(equalTo: descContainer.leadingAnchor),
            descriptionTextView.trailingAnchor.constraint(equalTo: descContainer.trailingAnchor),
            descriptionTextView.bottomAnchor.constraint(equalTo: descContainer.bottomAnchor),
            descriptionTextView.heightAnchor.constraint(greaterThanOrEqualToConstant: 210),

            placeholderLabel.topAnchor.constraint(equalTo: descContainer.topAnchor, constant: 12),
            placeholderLabel.leadingAnchor.constraint(equalTo: descContainer.leadingAnchor, constant: 15),
            placeholderLabel.trailingAnchor.constraint(equalTo: descContainer.trailingAnchor, constant: -15)
        ])
        contentStack.addArrangedSubview(descContainer)

        // Bottom full-width royal-blue "Re-request" button
        submitButton.setTitle(ServiceAppI18n.tr("rerequest_title"), for: .normal)
        submitButton.setTitleColor(.white, for: .normal)
        submitButton.titleLabel?.font = ServiceTheme.boldFont(16)
        submitButton.backgroundColor = ServiceTheme.royalBlue
        submitButton.layer.cornerRadius = 10
        submitButton.layer.shadowColor = ServiceTheme.royalBlue.cgColor
        submitButton.layer.shadowOpacity = 0.30
        submitButton.layer.shadowRadius = 8
        submitButton.layer.shadowOffset = CGSize(width: 0, height: 3)
        submitButton.translatesAutoresizingMaskIntoConstraints = false
        submitButton.addTarget(self, action: #selector(askAgain(_:)), for: .touchUpInside)
        view.addSubview(submitButton)

        NSLayoutConstraint.activate([
            contentStack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 18),
            contentStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 18),
            contentStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -18),
            contentStack.bottomAnchor.constraint(lessThanOrEqualTo: submitButton.topAnchor, constant: -18),

            submitButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 18),
            submitButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -18),
            submitButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            submitButton.heightAnchor.constraint(equalToConstant: 50)
        ])
    }

    private func makePickerField(caption: String, valueLabel: UILabel, symbolName: String, action: Selector) -> UIView {
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false

        let captionLbl = UILabel()
        captionLbl.text = caption
        captionLbl.font = ServiceTheme.regularFont(12)
        captionLbl.textColor = ServiceTheme.fieldLabelGray
        captionLbl.translatesAutoresizingMaskIntoConstraints = false

        valueLabel.font = ServiceTheme.mediumFont(16)
        valueLabel.textColor = UIColor(white: 0.14, alpha: 1.0)
        valueLabel.translatesAutoresizingMaskIntoConstraints = false

        let iconView = UIImageView(image: UIImage(systemName: symbolName))
        iconView.tintColor = ServiceTheme.accentCyan
        iconView.contentMode = .scaleAspectFit
        iconView.translatesAutoresizingMaskIntoConstraints = false

        let underline = UIView()
        underline.backgroundColor = ServiceTheme.fieldBorderGray
        underline.translatesAutoresizingMaskIntoConstraints = false

        let tapBtn = UIButton(type: .system)
        tapBtn.backgroundColor = .clear
        tapBtn.translatesAutoresizingMaskIntoConstraints = false
        tapBtn.addTarget(self, action: action, for: .touchUpInside)

        container.addSubview(captionLbl)
        container.addSubview(valueLabel)
        container.addSubview(iconView)
        container.addSubview(underline)
        container.addSubview(tapBtn)

        NSLayoutConstraint.activate([
            captionLbl.topAnchor.constraint(equalTo: container.topAnchor),
            captionLbl.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            captionLbl.trailingAnchor.constraint(equalTo: container.trailingAnchor),

            valueLabel.topAnchor.constraint(equalTo: captionLbl.bottomAnchor, constant: 6),
            valueLabel.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            valueLabel.trailingAnchor.constraint(lessThanOrEqualTo: iconView.leadingAnchor, constant: -6),

            iconView.centerYAnchor.constraint(equalTo: valueLabel.centerYAnchor),
            iconView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 20),
            iconView.heightAnchor.constraint(equalToConstant: 20),

            underline.topAnchor.constraint(equalTo: valueLabel.bottomAnchor, constant: 8),
            underline.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            underline.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            underline.heightAnchor.constraint(equalToConstant: 1),
            underline.bottomAnchor.constraint(equalTo: container.bottomAnchor),

            tapBtn.topAnchor.constraint(equalTo: container.topAnchor),
            tapBtn.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            tapBtn.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            tapBtn.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])

        return container
    }

    private func refreshDateLabels() {
        let cal = Calendar.current
        let dateFmt = Helper.dateFormat("dd.MM.yyyy")
        let timeFmt = Helper.dateFormat("HH:mm")

        startDateValueLabel.text = cal.isDateInToday(selectedStartDate)
            ? ServiceAppI18n.tr("today_label")
            : dateFmt.string(from: selectedStartDate)
        startHourValueLabel.text = timeFmt.string(from: selectedStartDate)

        endDateValueLabel.text = cal.isDateInToday(selectedEndDate)
            ? ServiceAppI18n.tr("today_label")
            : dateFmt.string(from: selectedEndDate)
        endHourValueLabel.text = timeFmt.string(from: selectedEndDate)

        // Sync hidden storyboard fields for backward safety
        startDateTextField?.text = Helper.dateFormat(Constants.LiteralDateTimeFormat).string(from: selectedStartDate)
        endDateTextField?.text = Helper.dateFormat(Constants.LiteralDateTimeFormat).string(from: selectedEndDate)
    }

    private func merge(datePart: Date, timePart: Date) -> Date {
        let cal = Calendar.current
        let d = cal.dateComponents([.year, .month, .day], from: datePart)
        let t = cal.dateComponents([.hour, .minute], from: timePart)
        var merged = DateComponents()
        merged.year = d.year
        merged.month = d.month
        merged.day = d.day
        merged.hour = t.hour
        merged.minute = t.minute
        return cal.date(from: merged) ?? datePart
    }

    @objc private func pickStartDate() {
        let picker = ServiceAppDateTimePickerViewController(mode: .date, initialDate: selectedStartDate, minimumDate: Date()) { [weak self] picked in
            guard let self = self else { return }
            self.selectedStartDate = self.merge(datePart: picked, timePart: self.selectedStartDate)
            if self.selectedEndDate <= self.selectedStartDate {
                self.selectedEndDate = self.selectedStartDate.addingTimeInterval(3600)
            }
            self.refreshDateLabels()
        }
        present(picker, animated: true)
    }

    @objc private func pickStartTime() {
        let picker = ServiceAppDateTimePickerViewController(mode: .time, initialDate: selectedStartDate) { [weak self] picked in
            guard let self = self else { return }
            self.selectedStartDate = self.merge(datePart: self.selectedStartDate, timePart: picked)
            if self.selectedEndDate <= self.selectedStartDate {
                self.selectedEndDate = self.selectedStartDate.addingTimeInterval(3600)
            }
            self.refreshDateLabels()
        }
        present(picker, animated: true)
    }

    @objc private func pickEndDate() {
        let picker = ServiceAppDateTimePickerViewController(mode: .date, initialDate: selectedEndDate, minimumDate: selectedStartDate) { [weak self] picked in
            guard let self = self else { return }
            self.selectedEndDate = self.merge(datePart: picked, timePart: self.selectedEndDate)
            self.refreshDateLabels()
        }
        present(picker, animated: true)
    }

    @objc private func pickEndTime() {
        let picker = ServiceAppDateTimePickerViewController(mode: .time, initialDate: selectedEndDate) { [weak self] picked in
            guard let self = self else { return }
            self.selectedEndDate = self.merge(datePart: self.selectedEndDate, timePart: picked)
            self.refreshDateLabels()
        }
        present(picker, animated: true)
    }

    @IBAction private func askAgain(_ sender: UIButton) {
        view.endEditing(true)

        let order = Calendar.current.compare(selectedStartDate, to: selectedEndDate, toGranularity: .minute)
        if order == .orderedDescending {
            present(Helper.standardAlert(NSLocalizedString("Data rozpoczęcia musi być wcześniejsza od daty zakończenia.", comment: "")), animated: true)
            return
        }

        let issueDescription = Helper.trim(descriptionTextView.text)
        guard !issueDescription.isEmpty else {
            present(Helper.standardAlert(NSLocalizedString("Proszę opisać problem.", comment: "")), animated: true)
            return
        }

        let sDate = Helper.dateFormat(Constants.DefaultDateTimeFormat).string(from: selectedStartDate)
        let eDate = Helper.dateFormat(Constants.DefaultDateTimeFormat).string(from: selectedEndDate)

        if let orderId = pendingOrder?.id {
            setDatesAndIssueDescription(orderId, startDateTime: sDate, endDateTime: eDate, issueDescription: issueDescription)
        }
    }

    fileprivate func setDatesAndIssueDescription(_ orderId: String, startDateTime: String, endDateTime: String?, issueDescription: String) {
        var parameters = [String: String]()
        parameters["id"] = orderId
        parameters["startDateTime"] = startDateTime
        parameters["endDateTime"] = endDateTime
        parameters["issueDescription"] = issueDescription

        guard let token = Helper.getToken(),
              let url = IZURL.setDatesAndIssueDescriptionEndpoint else { return }

        LoadingView.cover()
        let headers = ["Authorization": token, "Content-Type": ContentType.json]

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
                    case .noContent, .ok:
                        let msg = Helper.standardAlert(NSLocalizedString("Zlecenie zostało zaktualizowane", comment: "")) { [weak self] in
                            self?.navigationController?.popViewController(animated: true)
                            self?.delegate?.refreshData()
                        }
                        self.present(msg, animated: true)
                    case .badRequest:
                        if let data = response.result.value, let errorMessage = JSON(data)["message"].string {
                            self.present(Helper.standardAlert(errorMessage), animated: true)
                        }
                    case .unAuthorized:
                        let errorMessage = WSErrorDict[HTTPStatusCode.unAuthorized.rawValue] ?? ""
                        let msg = Helper.standardAlert(errorMessage) { [weak self] in
                            Helper.removeTokenInfo()
                            self?.presentingViewController?.dismiss(animated: true)
                        }
                        self.present(msg, animated: true)
                    default:
                        break
                    }
                }
            }
    }

    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        return false
    }
}

extension AskAgainViewController: UITextViewDelegate {
    func textViewDidChange(_ textView: UITextView) {
        placeholderLabel.isHidden = !Helper.trim(textView.text).isEmpty
    }
}
