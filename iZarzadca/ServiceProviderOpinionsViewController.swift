//
//  ServiceProviderOpinionsViewController.swift
//  ServiceApp (iOS 15+, Swift 5)
//

import UIKit
import Alamofire
import SwiftyJSON
import DZNEmptyDataSet
import KeychainSwift

class ServiceProviderOpinionsViewController: UIViewController {

    var tableViewMessageText = TableViewMessage.NoOpinions
    var serviceProviderId: String?
    var serviceProviderName: String?

    var opinions: [Opinion] = []

    @IBOutlet private weak var serviceProviderDescriptionLabel: UILabel!

    @IBOutlet private weak var tableView: UITableView! {
        didSet {
            tableView.isHidden = false
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = .white
        if let name = serviceProviderName, !name.isEmpty {
            serviceProviderDescriptionLabel?.text = name
            serviceProviderDescriptionLabel?.font = ServiceTheme.semiBoldFont(16)
            serviceProviderDescriptionLabel?.textColor = ServiceTheme.androidText1
        }

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(loadServiceProviderOpinions),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )

        tableView.emptyDataSetSource = self
        tableView.delegate = self
        tableView.dataSource = self
        tableView.estimatedRowHeight = 95
        tableView.rowHeight = UITableViewAutomaticDimension
        tableView.tableFooterView = UIView()
        tableView.backgroundColor = .white

        loadServiceProviderOpinions()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    @objc func loadServiceProviderOpinions() {
        guard let serviceProviderId = serviceProviderId,
              let token = Helper.getToken(),
              let url = IZURL.getServiceProviderOpinionsEndpoint else {
            tableViewMessageText = ServiceAppI18n.tr("no_opinions_empty")
            tableView?.isHidden = false
            tableView?.reloadData()
            return
        }

        tableViewMessageText = ServiceAppI18n.tr("no_opinions_empty")
        LoadingView.cover()

        let parameters: Parameters = ["userId": serviceProviderId]
        let headers: HTTPHeaders = ["Content-Type": ContentType.json, "Authorization": token]

        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: parameters, encoding: JSONEncoding.default, headers: headers)
            .responseJSON { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }

                guard response.result.isSuccess else {
                    self.tableViewMessageText = response.result.error?.localizedDescription ?? Constants.defaultErrorMessage
                    self.tableView.isHidden = false
                    self.tableView.reloadData()
                    return
                }

                if let statusCode = response.response?.statusCode,
                   let httpCode = HTTPStatusCode(rawValue: statusCode) {
                    switch httpCode {
                    case .ok:
                        self.opinions.removeAll()
                        if let data = response.result.value, let jsonArray = JSON(data).array {
                            for opinionData in jsonArray {
                                self.opinions.append(Opinion(opinionData))
                            }
                        }
                        self.tableView.isHidden = false
                        self.tableView.reloadData()

                    case .badRequest:
                        self.tableView.isHidden = false
                        self.tableView.reloadData()
                        if let data = response.result.value,
                           let errorMessage = JSON(data)["message"].string, !errorMessage.isEmpty {
                            let alert = Helper.standardAlert(errorMessage)
                            self.present(alert, animated: true, completion: nil)
                        }

                    case .unAuthorized:
                        let errorMessage = WSErrorDict[HTTPStatusCode.unAuthorized.rawValue] ?? ""
                        let action = UIAlertAction(title: ServiceAppI18n.tr("ok"), style: .default) { [weak self] _ in
                            Helper.removeTokenInfo()
                            self?.presentingViewController?.dismiss(animated: true, completion: nil)
                        }
                        let alert = UIAlertController(
                            title: ServiceAppI18n.tr("message_title"),
                            message: errorMessage,
                            preferredStyle: .alert
                        )
                        alert.addAction(action)
                        self.present(alert, animated: true, completion: nil)

                    default:
                        self.tableView.isHidden = false
                        self.tableView.reloadData()
                    }
                } else {
                    self.tableViewMessageText = TableViewMessage.NoInternetConnection
                    self.tableView.isHidden = false
                    self.tableView.reloadData()
                }
            }
    }
}

extension ServiceProviderOpinionsViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        guard !opinions.isEmpty else { return nil }
        return String(format: ServiceAppI18n.tr("opinions_count_header"), opinions.count)
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return opinions.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard indexPath.row < opinions.count else { return UITableViewCell() }
        let opinion = opinions[indexPath.row]

        // Main.storyboard prototype reuseIdentifier is "ServiceProviderOpinionCell"
        if let cell = tableView.dequeueReusableCell(withIdentifier: "ServiceProviderOpinionCell") as? ServiceProviderOpinionsTableViewCell {
            cell.fillWith(opinion)
            return cell
        }

        let fallback = tableView.dequeueReusableCell(withIdentifier: "OpinionFallbackCell")
            ?? UITableViewCell(style: .subtitle, reuseIdentifier: "OpinionFallbackCell")
        let ratingStars = String(repeating: "★", count: min(5, max(0, opinion.rating ?? 0)))
        fallback.textLabel?.text = "\(opinion.customerName) \(ratingStars)"
        fallback.textLabel?.font = ServiceTheme.semiBoldFont(14)
        fallback.detailTextLabel?.text = opinion.description
        fallback.detailTextLabel?.font = ServiceTheme.regularFont(13)
        fallback.detailTextLabel?.numberOfLines = 0
        fallback.selectionStyle = .none
        return fallback
    }
}

extension ServiceProviderOpinionsViewController: DZNEmptyDataSetSource {
    func description(forEmptyDataSet scrollView: UIScrollView!) -> NSAttributedString! {
        let para = NSMutableParagraphStyle()
        para.lineBreakMode = .byWordWrapping
        para.alignment = .center

        let attribs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 14),
            .foregroundColor: UIColor.lightGray,
            .paragraphStyle: para
        ]

        return NSAttributedString(string: tableViewMessageText, attributes: attribs)
    }
}
