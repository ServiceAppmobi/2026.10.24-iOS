//
//  RateFinishedOrderViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — Modern Rate Service Screen with Reliable Keyboard Input)
//

import UIKit
import Alamofire
import SwiftyJSON
import KeychainSwift

protocol RateFinishedOrderViewControllerDelegate: AnyObject {
    func refreshData()
}

class RateFinishedOrderViewController: UIViewController, UITextViewDelegate {

    var orderId: String?
    private var selectedRating: Int?

    weak var delegate: RateFinishedOrderViewControllerDelegate?

    // Keep storyboard IBOutlets connected (hidden) so Main.storyboard loads without KVC errors
    @IBOutlet private weak var starImageView1: UIImageView!
    @IBOutlet private weak var starImageView2: UIImageView!
    @IBOutlet private weak var starImageView3: UIImageView!
    @IBOutlet private weak var starImageView4: UIImageView!
    @IBOutlet private weak var starImageView5: UIImageView!
    @IBOutlet private weak var orderDetailsTextView: UITextView!

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private var starButtons: [UIButton] = []
    private let commentCard = UIView()
    private let commentTextView = UITextView()
    private let placeholderLabel = UILabel()
    private let footerView = UIView()
    private let submitButton = UIButton(type: .system)
    private let skipButton = UIButton(type: .system)
    private var footerBottomConstraint: NSLayoutConstraint?

    @IBAction func changeStar(_ sender: UITapGestureRecognizer) {
        if let imgView = sender.view as? UIImageView {
            let legacyStars = [starImageView1, starImageView2, starImageView3, starImageView4, starImageView5]
            if let idx = legacyStars.firstIndex(where: { $0 === imgView }) {
                setRating(idx + 1)
            }
        }
    }

    @IBAction func rateFinishedOrder(_ sender: UIButton) {
        submitRatingTapped()
    }

    @IBAction func skip(_ sender: UIButton) {
        skipTapped()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ServiceTheme.androidInputBg
        hideKeyboardWhenTappedAround()

        // Hide legacy storyboard subviews cleanly
        view.subviews.forEach { $0.isHidden = true }
        buildModernRateUI()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillChangeFrame(_:)),
            name: UIResponder.keyboardWillChangeFrameNotification,
            object: nil
        )
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationItem.title = ServiceAppI18n.tr("rate_service_title")
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "", style: .plain, target: nil, action: nil)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        ServiceTheme.refreshAndroidGradientFrame(submitButton)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    private func buildModernRateUI() {
        let m = ResponsiveMetrics.forView(view)

        // Sticky Footer outside scrollView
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

        submitButton.setTitle(ServiceAppI18n.tr("rate_service_submit"), for: .normal)
        submitButton.setTitleColor(.white, for: .normal)
        submitButton.titleLabel?.font = ServiceTheme.boldFont(m.fontSize(15.5))
        ServiceTheme.styleAndroidGradientButton(submitButton)
        submitButton.translatesAutoresizingMaskIntoConstraints = false
        submitButton.addTarget(self, action: #selector(submitRatingTapped), for: .touchUpInside)

        skipButton.setTitle(ServiceAppI18n.tr("skip_label"), for: .normal)
        skipButton.setTitleColor(ServiceTheme.androidText2, for: .normal)
        skipButton.titleLabel?.font = ServiceTheme.semiBoldFont(m.fontSize(14))
        skipButton.backgroundColor = .white
        skipButton.layer.cornerRadius = 10
        skipButton.layer.borderWidth = 1.0
        skipButton.layer.borderColor = UIColor(red: 203/255.0, green: 213/255.0, blue: 225/255.0, alpha: 1.0).cgColor
        skipButton.translatesAutoresizingMaskIntoConstraints = false
        skipButton.addTarget(self, action: #selector(skipTapped), for: .touchUpInside)

        let footerStack = UIStackView(arrangedSubviews: [submitButton, skipButton])
        footerStack.axis = .vertical
        footerStack.spacing = 8
        footerStack.translatesAutoresizingMaskIntoConstraints = false
        footerView.addSubview(footerStack)

        // Scrollable content above footer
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

        // Stars Card
        let starsCard = ServiceTheme.makeMaterialCard(cornerRadius: 16)
        let starsCardStack = UIStackView()
        starsCardStack.axis = .vertical
        starsCardStack.alignment = .center
        starsCardStack.spacing = 12
        starsCardStack.translatesAutoresizingMaskIntoConstraints = false
        starsCard.addSubview(starsCardStack)

        let titleLbl = UILabel()
        titleLbl.text = ServiceAppI18n.tr("rate_service_title")
        titleLbl.font = ServiceTheme.boldFont(m.fontSize(19))
        titleLbl.textColor = ServiceTheme.androidText1
        titleLbl.textAlignment = .center

        let subtitleLbl = UILabel()
        subtitleLbl.text = ServiceAppI18n.tr("rate_service_subtitle")
        subtitleLbl.font = ServiceTheme.regularFont(m.fontSize(13.5))
        subtitleLbl.textColor = ServiceTheme.androidText2
        subtitleLbl.textAlignment = .center
        subtitleLbl.numberOfLines = 0

        let starsRow = UIStackView()
        starsRow.axis = .horizontal
        starsRow.alignment = .center
        starsRow.distribution = .equalSpacing
        starsRow.spacing = 8
        starButtons.removeAll()

        for i in 1...5 {
            let btn = UIButton(type: .custom)
            btn.tag = i
            btn.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                btn.widthAnchor.constraint(equalToConstant: 46),
                btn.heightAnchor.constraint(equalToConstant: 46)
            ])
            btn.addTarget(self, action: #selector(starButtonTapped(_:)), for: .touchUpInside)
            starButtons.append(btn)
            starsRow.addArrangedSubview(btn)
        }
        updateStarVisuals()

        starsCardStack.addArrangedSubview(titleLbl)
        starsCardStack.addArrangedSubview(subtitleLbl)
        starsCardStack.addArrangedSubview(starsRow)

        NSLayoutConstraint.activate([
            starsCardStack.topAnchor.constraint(equalTo: starsCard.topAnchor, constant: 18),
            starsCardStack.bottomAnchor.constraint(equalTo: starsCard.bottomAnchor, constant: -18),
            starsCardStack.leadingAnchor.constraint(equalTo: starsCard.leadingAnchor, constant: 16),
            starsCardStack.trailingAnchor.constraint(equalTo: starsCard.trailingAnchor, constant: -16)
        ])
        contentStack.addArrangedSubview(starsCard)

        // Comment / Opinion Card with guaranteed keyboard opening on tap
        commentCard.backgroundColor = .white
        commentCard.layer.cornerRadius = 14
        commentCard.layer.borderWidth = 1.3
        commentCard.layer.borderColor = UIColor(red: 203/255.0, green: 213/255.0, blue: 225/255.0, alpha: 1.0).cgColor
        commentCard.isUserInteractionEnabled = true
        commentCard.translatesAutoresizingMaskIntoConstraints = false

        let focusTap = UITapGestureRecognizer(target: self, action: #selector(focusCommentField))
        focusTap.cancelsTouchesInView = false
        commentCard.addGestureRecognizer(focusTap)

        commentTextView.font = ServiceTheme.regularFont(m.fontSize(15))
        commentTextView.textColor = ServiceTheme.androidText1
        commentTextView.backgroundColor = .clear
        commentTextView.isEditable = true
        commentTextView.isSelectable = true
        commentTextView.isScrollEnabled = true
        commentTextView.isUserInteractionEnabled = true
        commentTextView.autocorrectionType = .default
        commentTextView.keyboardType = .default
        commentTextView.returnKeyType = .default
        commentTextView.textContainerInset = UIEdgeInsets(top: 14, left: 12, bottom: 14, right: 12)
        commentTextView.delegate = self
        commentTextView.inputAccessoryView = makeKeyboardToolbar()
        commentTextView.translatesAutoresizingMaskIntoConstraints = false
        commentCard.addSubview(commentTextView)

        placeholderLabel.text = ServiceAppI18n.tr("rate_service_comment_placeholder")
        placeholderLabel.font = ServiceTheme.regularFont(m.fontSize(15))
        placeholderLabel.textColor = ServiceTheme.fieldLabelGray
        placeholderLabel.numberOfLines = 0
        placeholderLabel.isUserInteractionEnabled = false
        placeholderLabel.translatesAutoresizingMaskIntoConstraints = false
        commentCard.addSubview(placeholderLabel)

        NSLayoutConstraint.activate([
            commentTextView.topAnchor.constraint(equalTo: commentCard.topAnchor),
            commentTextView.leadingAnchor.constraint(equalTo: commentCard.leadingAnchor),
            commentTextView.trailingAnchor.constraint(equalTo: commentCard.trailingAnchor),
            commentTextView.bottomAnchor.constraint(equalTo: commentCard.bottomAnchor),
            commentTextView.heightAnchor.constraint(greaterThanOrEqualToConstant: 150),

            placeholderLabel.topAnchor.constraint(equalTo: commentCard.topAnchor, constant: 14),
            placeholderLabel.leadingAnchor.constraint(equalTo: commentCard.leadingAnchor, constant: 17),
            placeholderLabel.trailingAnchor.constraint(equalTo: commentCard.trailingAnchor, constant: -17)
        ])
        contentStack.addArrangedSubview(commentCard)

        let fBottom = footerView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        footerBottomConstraint = fBottom

        NSLayoutConstraint.activate([
            footerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            footerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            fBottom,

            topBorder.topAnchor.constraint(equalTo: footerView.topAnchor),
            topBorder.leadingAnchor.constraint(equalTo: footerView.leadingAnchor),
            topBorder.trailingAnchor.constraint(equalTo: footerView.trailingAnchor),
            topBorder.heightAnchor.constraint(equalToConstant: 1),

            footerStack.topAnchor.constraint(equalTo: footerView.topAnchor, constant: 10),
            footerStack.leadingAnchor.constraint(equalTo: footerView.leadingAnchor, constant: m.horizontalMargin),
            footerStack.trailingAnchor.constraint(equalTo: footerView.trailingAnchor, constant: -m.horizontalMargin),
            footerStack.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -10),

            submitButton.heightAnchor.constraint(equalToConstant: m.primaryButtonHeight),
            skipButton.heightAnchor.constraint(equalToConstant: m.compactButtonHeight),

            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: footerView.topAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 16),
            contentStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: m.horizontalMargin),
            contentStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -m.horizontalMargin),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -16)
        ])
    }

    private func makeKeyboardToolbar() -> UIToolbar {
        let toolbar = UIToolbar(frame: CGRect(x: 0, y: 0, width: UIScreen.main.bounds.width, height: 44))
        toolbar.barStyle = .default
        let flex = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        let done = UIBarButtonItem(
            title: ServiceAppI18n.tr("done_label"),
            style: .done,
            target: self,
            action: #selector(dismissCommentKeyboard)
        )
        done.tintColor = ServiceTheme.androidMain
        toolbar.items = [flex, done]
        toolbar.sizeToFit()
        return toolbar
    }

    @objc private func focusCommentField() {
        commentTextView.becomeFirstResponder()
    }

    @objc private func dismissCommentKeyboard() {
        view.endEditing(true)
    }

    @objc private func starButtonTapped(_ sender: UIButton) {
        setRating(sender.tag)
        UIView.animate(withDuration: 0.12, animations: {
            sender.transform = CGAffineTransform(scaleX: 1.18, y: 1.18)
        }, completion: { _ in
            UIView.animate(withDuration: 0.12) {
                sender.transform = .identity
            }
        })
    }

    private func setRating(_ rating: Int) {
        selectedRating = min(max(1, rating), 5)
        updateStarVisuals()
    }

    private func updateStarVisuals() {
        let current = selectedRating ?? 0
        let symCfg = UIImage.SymbolConfiguration(pointSize: 32, weight: .semibold)
        let filledImg = UIImage(named: "icoSTAR_LRGblue") ?? UIImage(systemName: "star.fill", withConfiguration: symCfg)
        let emptyImg = UIImage(named: "icoSTAR_LRGgray") ?? UIImage(systemName: "star", withConfiguration: symCfg)

        for btn in starButtons {
            let isSelected = btn.tag <= current
            btn.setImage(isSelected ? filledImg : emptyImg, for: .normal)
            btn.tintColor = isSelected ? ServiceTheme.androidMain : UIColor(red: 203/255.0, green: 213/255.0, blue: 225/255.0, alpha: 1.0)
            btn.imageView?.contentMode = .scaleAspectFit
        }
    }

    // MARK: - UITextViewDelegate & Keyboard Handling

    func textViewDidBeginEditing(_ textView: UITextView) {
        commentCard.layer.borderColor = ServiceTheme.androidMain.cgColor
        commentCard.layer.borderWidth = 1.8
    }

    func textViewDidEndEditing(_ textView: UITextView) {
        commentCard.layer.borderColor = UIColor(red: 203/255.0, green: 213/255.0, blue: 225/255.0, alpha: 1.0).cgColor
        commentCard.layer.borderWidth = 1.3
    }

    func textViewDidChange(_ textView: UITextView) {
        placeholderLabel.isHidden = !Helper.trim(textView.text).isEmpty
        orderDetailsTextView?.text = textView.text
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
                let rect = self.scrollView.convert(self.commentCard.bounds, from: self.commentCard)
                self.scrollView.scrollRectToVisible(rect.insetBy(dx: 0, dy: -12), animated: false)
            }
        }
    }

    // MARK: - Submit & Networking

    @objc private func submitRatingTapped() {
        view.endEditing(true)
        guard let rating = selectedRating, (1...5).contains(rating) else {
            present(Helper.standardAlert(NSLocalizedString("Proszę ocenić usługę.", comment: "")), animated: true)
            return
        }

        let orderDetails = Helper.trim(commentTextView.text)
        guard !orderDetails.isEmpty else {
            present(Helper.standardAlert(NSLocalizedString("Proszę opisać wykonanie usługi.", comment: "")), animated: true)
            commentTextView.becomeFirstResponder()
            return
        }

        if let orderId = orderId {
            setOpinion(orderId, rating: rating, orderDetails: orderDetails)
        }
    }

    @objc private func skipTapped() {
        view.endEditing(true)
        delegate?.refreshData()
        _ = navigationController?.popViewController(animated: true)
    }

    func setOpinion(_ orderId: String, rating: Int, orderDetails: String) {
        guard let token = Helper.getToken(),
              let url = IZURL.setOrderOpinionEndpoint else { return }

        LoadingView.cover()
        let headers: HTTPHeaders = ["Authorization": token, "Content-Type": ContentType.json]
        let parameters: Parameters = ["id": orderId, "rating": rating, "opinion": orderDetails]

        // Use responseData so HTTP 204 No Content succeeds cleanly without JSON parsing error
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: parameters, encoding: JSONEncoding.default, headers: headers)
            .responseData { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }

                let statusCode = response.response?.statusCode ?? 0
                if (200...299).contains(statusCode) {
                    let msg = NSLocalizedString("Usługa została oceniona", comment: "")
                    ServiceAppNotificationManager.shared.presentInAppBanner(
                        title: ServiceAppI18n.tr("rate_service_title"),
                        body: msg
                    )
                    let alert = Helper.standardAlert(msg) { [weak self] in
                        self?.delegate?.refreshData()
                        _ = self?.navigationController?.popViewController(animated: true)
                    }
                    self.present(alert, animated: true)
                    return
                }

                if statusCode == HTTPStatusCode.unAuthorized.rawValue {
                    let errorMessage = WSErrorDict[HTTPStatusCode.unAuthorized.rawValue] ?? ""
                    let alert = Helper.standardAlert(errorMessage) { [weak self] in
                        Helper.removeTokenInfo()
                        self?.presentingViewController?.dismiss(animated: true)
                    }
                    self.present(alert, animated: true)
                    return
                }

                if let data = response.data,
                   let json = try? JSON(data: data),
                   let errorMessage = json["message"].string ?? json["Message"].string,
                   !errorMessage.isEmpty {
                    self.present(Helper.standardAlert(errorMessage), animated: true)
                } else {
                    self.present(Helper.standardAlert(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage), animated: true)
                }
            }
    }
}
