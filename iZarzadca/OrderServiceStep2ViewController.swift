//
//  OrderServiceStep2ViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — Modern 1:1 Android 1.4.50 Date & Time Picker Order Step 2)
//
//  Replaces legacy 2016 UIDatePicker wheel with modern Android-matching 2x2 Date + Hour pickers
//  powered by `ServiceAppDateTimePickerViewController` (iOS 16 graphical calendar + 24h time picker).
//

import UIKit
import KMPlaceholderTextView

class OrderServiceStep2ViewController: UIViewController, UITextFieldDelegate, UITextViewDelegate {

    private var formattedStartDate: String?
    private var formattedEndDate: String?
    private var issueDescription: String?

    var serviceId: String?
    var serviceName: String?
    var serviceGroupName: String?

    // Keep storyboard IBOutlets connected (hidden) so Main.storyboard loads safely
    @IBOutlet private weak var startDateTimeTextField: UITextField!
    @IBOutlet private weak var endDateTimeTextField: UITextField!
    @IBOutlet private weak var rightMenuButton: UIBarButtonItem!
    @IBOutlet private weak var issueDescriptionField: KMPlaceholderTextView!
    @IBOutlet private weak var goForwardButton: UIButton!
    @IBOutlet private weak var currentDateButton: UIButton!

    // Modern Android 1.4.50 Date & Time State
    private var selectedStartDate: Date = Date()
    private var selectedEndDate: Date = Date().addingTimeInterval(3600)

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private let startDateValueLabel = UILabel()
    private let startHourValueLabel = UILabel()
    private let endDateValueLabel = UILabel()
    private let endHourValueLabel = UILabel()
    private let descriptionCard = UIView()
    private let descriptionTextView = UITextView()
    private let placeholderLabel = UILabel()
    private let footerView = UIView()
    private let nextButton = UIButton(type: .system)

    @IBAction func currentDateButton(_ sender: UIButton) {
        setCurrentDate()
    }

    @IBAction func goForward(_ sender: UIButton) {
        proceedToStep3Tapped()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ServiceTheme.androidInputBg
        hideKeyboardWhenTappedAround()

        // Hide legacy cramped storyboard subviews cleanly
        view.subviews.forEach { $0.isHidden = true }

        Helper.AssignRevealMenuButton(self, menuButton: rightMenuButton, buttonBlueColor: true)

        buildModernStep2UI()
        OrderServiceProgressHeader.install(on: self, step: 2)
        setCurrentDate()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillChangeFrame(_:)),
            name: UIResponder.keyboardWillChangeFrameNotification,
            object: nil
        )
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationItem.title = NSLocalizedString("Zamówienie zlecenia", comment: "")
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        navigationItem.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: self, action: #selector(self.goBackToPreviousController(_:)))
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        ServiceTheme.refreshAndroidGradientFrame(nextButton)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Modern 2x2 Date & Hour Picker UI

    private func buildModernStep2UI() {
        let m = ResponsiveMetrics.forView(view)

        // Sticky Footer with Gradient "Next" CTA
        footerView.backgroundColor = .white
        footerView.layer.shadowColor = UIColor.black.cgColor
        footerView.layer.shadowOpacity = 0.06
        footerView.layer.shadowRadius = 8
        footerView.layer.shadowOffset = CGSize(width: 0, height: -2)
        footerView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(footerView)

        let topBorder = UIView()
        topBorder.backgroundColor = UIColor(red: 226/255.0, green: 232/255.0, blue: 240/255.0, alpha: 1.0)
        topBorder.translatesAutoresizingMaskIntoConstraints = false
        footerView.addSubview(topBorder)

        nextButton.setTitle(ServiceAppI18n.tr("next_step_label"), for: .normal)
        nextButton.setTitleColor(.white, for: .normal)
        nextButton.titleLabel?.font = ServiceTheme.boldFont(m.fontSize(15.5))
        ServiceTheme.styleAndroidGradientButton(nextButton)
        nextButton.translatesAutoresizingMaskIntoConstraints = false
        nextButton.addTarget(self, action: #selector(proceedToStep3Tapped), for: .touchUpInside)
        footerView.addSubview(nextButton)

        // Scrollable form above footer
        scrollView.backgroundColor = ServiceTheme.androidInputBg
        scrollView.alwaysBounceVertical = true
        scrollView.keyboardDismissMode = .interactive
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        contentStack.axis = .vertical
        contentStack.alignment = .fill
        contentStack.spacing = 14
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)

        // Selected Service Banner Pill
        let chosenService = [serviceGroupName, serviceName]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " • ")
        if !chosenService.isEmpty {
            let serviceCard = ServiceTheme.makeMaterialCard(cornerRadius: 12)
            let row = UIStackView()
            row.axis = .horizontal
            row.alignment = .center
            row.spacing = 10
            row.translatesAutoresizingMaskIntoConstraints = false
            serviceCard.addSubview(row)

            let badge = UIView()
            badge.backgroundColor = UIColor(red: 224/255.0, green: 242/255.0, blue: 254/255.0, alpha: 1.0)
            badge.layer.cornerRadius = 10
            badge.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                badge.widthAnchor.constraint(equalToConstant: 34),
                badge.heightAnchor.constraint(equalToConstant: 34)
            ])
            let iv = UIImageView(image: UIImage(systemName: "wrench.and.screwdriver.fill"))
            iv.tintColor = ServiceTheme.androidMain
            iv.contentMode = .scaleAspectFit
            iv.translatesAutoresizingMaskIntoConstraints = false
            badge.addSubview(iv)
            NSLayoutConstraint.activate([
                iv.centerXAnchor.constraint(equalTo: badge.centerXAnchor),
                iv.centerYAnchor.constraint(equalTo: badge.centerYAnchor),
                iv.widthAnchor.constraint(equalToConstant: 17),
                iv.heightAnchor.constraint(equalToConstant: 17)
            ])

            let lbl = UILabel()
            lbl.text = chosenService
            lbl.font = ServiceTheme.semiboldFont(m.fontSize(14))
            lbl.textColor = ServiceTheme.androidText1
            lbl.numberOfLines = 2

            row.addArrangedSubview(badge)
            row.addArrangedSubview(lbl)
            NSLayoutConstraint.activate([
                row.topAnchor.constraint(equalTo: serviceCard.topAnchor, constant: 10),
                row.bottomAnchor.constraint(equalTo: serviceCard.bottomAnchor, constant: -10),
                row.leadingAnchor.constraint(equalTo: serviceCard.leadingAnchor, constant: 12),
                row.trailingAnchor.constraint(equalTo: serviceCard.trailingAnchor, constant: -12)
            ])
            contentStack.addArrangedSubview(serviceCard)
        }

        // Date & Time Card (2x2 modern graphical pickers + quick "Set current date & time" button)
        let dateTimeCard = ServiceTheme.makeMaterialCard(cornerRadius: 14)
        let dtStack = UIStackView()
        dtStack.axis = .vertical
        dtStack.spacing = 14
        dtStack.translatesAutoresizingMaskIntoConstraints = false
        dateTimeCard.addSubview(dtStack)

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
        startRow.spacing = 14
        dtStack.addArrangedSubview(startRow)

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
        endRow.spacing = 14
        dtStack.addArrangedSubview(endRow)

        let nowBtn = UIButton(type: .system)
        nowBtn.setTitle("  \(ServiceAppI18n.tr("set_current_datetime"))", for: .normal)
        nowBtn.setImage(UIImage(systemName: "clock.arrow.circlepath", withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold)), for: .normal)
        nowBtn.tintColor = ServiceTheme.androidMain
        nowBtn.setTitleColor(ServiceTheme.androidMain, for: .normal)
        nowBtn.titleLabel?.font = ServiceTheme.semiBoldFont(m.fontSize(13))
        nowBtn.backgroundColor = UIColor(red: 224/255.0, green: 242/255.0, blue: 254/255.0, alpha: 0.65)
        nowBtn.layer.cornerRadius = 10
        nowBtn.layer.borderWidth = 1.0
        nowBtn.layer.borderColor = ServiceTheme.androidMain.withAlphaComponent(0.35).cgColor
        nowBtn.heightAnchor.constraint(equalToConstant: 40).isActive = true
        nowBtn.addTarget(self, action: #selector(setCurrentDateTapped), for: .touchUpInside)
        dtStack.addArrangedSubview(nowBtn)

        NSLayoutConstraint.activate([
            dtStack.topAnchor.constraint(equalTo: dateTimeCard.topAnchor, constant: 14),
            dtStack.bottomAnchor.constraint(equalTo: dateTimeCard.bottomAnchor, constant: -14),
            dtStack.leadingAnchor.constraint(equalTo: dateTimeCard.leadingAnchor, constant: 14),
            dtStack.trailingAnchor.constraint(equalTo: dateTimeCard.trailingAnchor, constant: -14)
        ])
        contentStack.addArrangedSubview(dateTimeCard)

        // Multiline Issue Description Box
        descriptionCard.backgroundColor = .white
        descriptionCard.layer.cornerRadius = 14
        descriptionCard.layer.borderWidth = 1.2
        descriptionCard.layer.borderColor = UIColor(red: 203/255.0, green: 213/255.0, blue: 225/255.0, alpha: 1.0).cgColor
        descriptionCard.isUserInteractionEnabled = true
        descriptionCard.translatesAutoresizingMaskIntoConstraints = false

        let focusTap = UITapGestureRecognizer(target: self, action: #selector(focusDescriptionField))
        focusTap.cancelsTouchesInView = false
        descriptionCard.addGestureRecognizer(focusTap)

        descriptionTextView.font = ServiceTheme.regularFont(m.fontSize(15))
        descriptionTextView.textColor = ServiceTheme.androidText1
        descriptionTextView.backgroundColor = .clear
        descriptionTextView.isEditable = true
        descriptionTextView.isSelectable = true
        descriptionTextView.isUserInteractionEnabled = true
        descriptionTextView.textContainerInset = UIEdgeInsets(top: 12, left: 10, bottom: 12, right: 10)
        descriptionTextView.delegate = self
        descriptionTextView.inputAccessoryView = makeKeyboardToolbar()
        descriptionTextView.translatesAutoresizingMaskIntoConstraints = false
        descriptionCard.addSubview(descriptionTextView)

        placeholderLabel.text = ServiceAppI18n.tr("rerequest_placeholder")
        placeholderLabel.font = ServiceTheme.regularFont(m.fontSize(14.5))
        placeholderLabel.textColor = ServiceTheme.fieldLabelGray
        placeholderLabel.numberOfLines = 0
        placeholderLabel.isUserInteractionEnabled = false
        placeholderLabel.translatesAutoresizingMaskIntoConstraints = false
        descriptionCard.addSubview(placeholderLabel)

        NSLayoutConstraint.activate([
            descriptionTextView.topAnchor.constraint(equalTo: descriptionCard.topAnchor),
            descriptionTextView.leadingAnchor.constraint(equalTo: descriptionCard.leadingAnchor),
            descriptionTextView.trailingAnchor.constraint(equalTo: descriptionCard.trailingAnchor),
            descriptionTextView.bottomAnchor.constraint(equalTo: descriptionCard.bottomAnchor),
            descriptionTextView.heightAnchor.constraint(greaterThanOrEqualToConstant: 145),

            placeholderLabel.topAnchor.constraint(equalTo: descriptionCard.topAnchor, constant: 12),
            placeholderLabel.leadingAnchor.constraint(equalTo: descriptionCard.leadingAnchor, constant: 15),
            placeholderLabel.trailingAnchor.constraint(equalTo: descriptionCard.trailingAnchor, constant: -15)
        ])
        contentStack.addArrangedSubview(descriptionCard)

        NSLayoutConstraint.activate([
            footerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            footerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            footerView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            topBorder.topAnchor.constraint(equalTo: footerView.topAnchor),
            topBorder.leadingAnchor.constraint(equalTo: footerView.leadingAnchor),
            topBorder.trailingAnchor.constraint(equalTo: footerView.trailingAnchor),
            topBorder.heightAnchor.constraint(equalToConstant: 1),

            nextButton.topAnchor.constraint(equalTo: footerView.topAnchor, constant: 10),
            nextButton.leadingAnchor.constraint(equalTo: footerView.leadingAnchor, constant: m.horizontalMargin),
            nextButton.trailingAnchor.constraint(equalTo: footerView.trailingAnchor, constant: -m.horizontalMargin),
            nextButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -10),
            nextButton.heightAnchor.constraint(equalToConstant: m.primaryButtonHeight),

            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: footerView.topAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 14),
            contentStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: m.horizontalMargin),
            contentStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -m.horizontalMargin),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -18)
        ])
    }

    private func makePickerField(caption: String, valueLabel: UILabel, symbolName: String, action: Selector) -> UIView {
        let container = UIView()
        container.backgroundColor = ServiceTheme.androidInputBg
        container.layer.cornerRadius = 11
        container.layer.borderWidth = 1.0
        container.layer.borderColor = UIColor(red: 226/255.0, green: 232/255.0, blue: 240/255.0, alpha: 1.0).cgColor
        container.translatesAutoresizingMaskIntoConstraints = false

        let captionLbl = UILabel()
        captionLbl.text = caption
        captionLbl.font = ServiceTheme.mediumFont(11.5)
        captionLbl.textColor = ServiceTheme.fieldLabelGray
        captionLbl.translatesAutoresizingMaskIntoConstraints = false

        valueLabel.font = ServiceTheme.semiboldFont(15)
        valueLabel.textColor = ServiceTheme.androidText1
        valueLabel.adjustsFontSizeToFitWidth = true
        valueLabel.minimumScaleFactor = 0.85
        valueLabel.translatesAutoresizingMaskIntoConstraints = false

        let iconView = UIImageView(image: UIImage(systemName: symbolName))
        iconView.tintColor = ServiceTheme.androidMain
        iconView.contentMode = .scaleAspectFit
        iconView.translatesAutoresizingMaskIntoConstraints = false

        let tapBtn = UIButton(type: .system)
        tapBtn.backgroundColor = .clear
        tapBtn.translatesAutoresizingMaskIntoConstraints = false
        tapBtn.addTarget(self, action: action, for: .touchUpInside)

        container.addSubview(captionLbl)
        container.addSubview(valueLabel)
        container.addSubview(iconView)
        container.addSubview(tapBtn)

        NSLayoutConstraint.activate([
            captionLbl.topAnchor.constraint(equalTo: container.topAnchor, constant: 8),
            captionLbl.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 10),
            captionLbl.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -10),

            valueLabel.topAnchor.constraint(equalTo: captionLbl.bottomAnchor, constant: 4),
            valueLabel.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 10),
            valueLabel.trailingAnchor.constraint(lessThanOrEqualTo: iconView.leadingAnchor, constant: -6),
            valueLabel.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -9),

            iconView.centerYAnchor.constraint(equalTo: valueLabel.centerYAnchor),
            iconView.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -10),
            iconView.widthAnchor.constraint(equalToConstant: 19),
            iconView.heightAnchor.constraint(equalToConstant: 19),

            tapBtn.topAnchor.constraint(equalTo: container.topAnchor),
            tapBtn.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            tapBtn.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            tapBtn.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])

        return container
    }

    private func makeKeyboardToolbar() -> UIToolbar {
        let toolbar = UIToolbar(frame: CGRect(x: 0, y: 0, width: UIScreen.main.bounds.width, height: 44))
        let flex = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        let done = UIBarButtonItem(title: ServiceAppI18n.tr("done_label"), style: .done, target: self, action: #selector(dismissKeyboardAction))
        done.tintColor = ServiceTheme.androidMain
        toolbar.items = [flex, done]
        toolbar.sizeToFit()
        return toolbar
    }

    // MARK: - Date & Time Actions

    func setCurrentDate() {
        let now = Date()
        selectedStartDate = now
        selectedEndDate = now.addingTimeInterval(3600)
        refreshDateLabels()
    }

    @objc private func setCurrentDateTapped() {
        view.endEditing(true)
        setCurrentDate()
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

        // Keep legacy hidden storyboard fields synced
        startDateTimeTextField?.text = Helper.dateFormat(Constants.LiteralDateTimeFormat).string(from: selectedStartDate)
        endDateTimeTextField?.text = Helper.dateFormat(Constants.LiteralDateTimeFormat).string(from: selectedEndDate)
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
        view.endEditing(true)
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
        view.endEditing(true)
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
        view.endEditing(true)
        let picker = ServiceAppDateTimePickerViewController(mode: .date, initialDate: selectedEndDate, minimumDate: selectedStartDate) { [weak self] picked in
            guard let self = self else { return }
            self.selectedEndDate = self.merge(datePart: picked, timePart: self.selectedEndDate)
            self.refreshDateLabels()
        }
        present(picker, animated: true)
    }

    @objc private func pickEndTime() {
        view.endEditing(true)
        let picker = ServiceAppDateTimePickerViewController(mode: .time, initialDate: selectedEndDate) { [weak self] picked in
            guard let self = self else { return }
            self.selectedEndDate = self.merge(datePart: self.selectedEndDate, timePart: picked)
            self.refreshDateLabels()
        }
        present(picker, animated: true)
    }

    @objc private func focusDescriptionField() {
        descriptionTextView.becomeFirstResponder()
    }

    @objc private func dismissKeyboardAction() {
        view.endEditing(true)
    }

    // MARK: - Validation & Navigation to Step 3

    @objc private func proceedToStep3Tapped() {
        view.endEditing(true)

        let now = Date()
        let cal = Calendar.current

        if cal.compare(selectedStartDate, to: now, toGranularity: .minute) == .orderedAscending {
            present(Helper.standardAlert(NSLocalizedString("Data rozpoczęcia nie może być datą przeszłą.", comment: "")), animated: true)
            return
        }

        if cal.compare(selectedEndDate, to: now, toGranularity: .minute) == .orderedAscending {
            present(Helper.standardAlert(NSLocalizedString("Data zakończenia nie może być datą przeszłą.", comment: "")), animated: true)
            return
        }

        if cal.compare(selectedStartDate, to: selectedEndDate, toGranularity: .minute) == .orderedDescending {
            present(Helper.standardAlert(NSLocalizedString("Data rozpoczęcia musi być wcześniejsza od daty zakończenia.", comment: "")), animated: true)
            return
        }

        let fmt = Helper.dateFormat(Constants.LiteralDateTimeFormat)
        formattedStartDate = fmt.string(from: selectedStartDate)
        formattedEndDate = fmt.string(from: selectedEndDate)
        issueDescription = Helper.trim(descriptionTextView.text)

        performSegue(withIdentifier: SegueIdentifier.OrderServiceStep3.rawValue, sender: self)
    }

    // MARK: - UITextViewDelegate & Keyboard Avoidance

    func textViewDidBeginEditing(_ textView: UITextView) {
        descriptionCard.layer.borderColor = ServiceTheme.androidMain.cgColor
        descriptionCard.layer.borderWidth = 1.8
    }

    func textViewDidEndEditing(_ textView: UITextView) {
        descriptionCard.layer.borderColor = UIColor(red: 203/255.0, green: 213/255.0, blue: 225/255.0, alpha: 1.0).cgColor
        descriptionCard.layer.borderWidth = 1.2
    }

    func textViewDidChange(_ textView: UITextView) {
        placeholderLabel.isHidden = !Helper.trim(textView.text).isEmpty
        issueDescriptionField?.text = textView.text
    }

    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        return false
    }

    @objc private func keyboardWillChangeFrame(_ notification: Notification) {
        guard let info = notification.userInfo,
              let endFrame = info[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect,
              let duration = info[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double else { return }

        let converted = view.convert(endFrame, from: nil)
        let overlap = max(0, view.bounds.maxY - converted.minY)
        let insetBottom = overlap > 0 ? max(0, overlap - footerView.bounds.height + 16) : 0

        UIView.animate(withDuration: duration) {
            self.scrollView.contentInset.bottom = insetBottom
            self.scrollView.scrollIndicatorInsets.bottom = insetBottom
            if overlap > 0 {
                let rect = self.scrollView.convert(self.descriptionCard.bounds, from: self.descriptionCard)
                self.scrollView.scrollRectToVisible(rect.insetBy(dx: 0, dy: -12), animated: false)
            }
        }
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let identifier = segue.identifier, identifier == SegueIdentifier.OrderServiceStep3.rawValue,
           let os3vc = segue.destination as? OrderServiceStep3ViewController {
            os3vc.startDate = formattedStartDate
            os3vc.endDate = formattedEndDate
            os3vc.serviceId = serviceId
            os3vc.serviceName = serviceName
            os3vc.serviceGroupName = serviceGroupName
            os3vc.issueDescription = issueDescription ?? ""
        }
    }
}
