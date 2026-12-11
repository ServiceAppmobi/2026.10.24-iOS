//
//  AcceptedOrdersViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 My Orders Accepted Tab Parity)
//

import UIKit
import Alamofire
import KeychainSwift
import SwiftyJSON
import CoreLocation

class AcceptedOrdersViewController: UIViewController, AcceptedOrderCellProtocol {
    @IBOutlet private weak var tableView: UITableView!

    let refreshControl = UIRefreshControl()
    var tableViewMessageText = TableViewMessage.EmptyAcceptedOrders
    fileprivate lazy var acceptedOrders = [AcceptedOrder]()
    private var emptyStateView: AndroidEmptyStateView!

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ServiceTheme.androidInputBg
        tableView.backgroundColor = ServiceTheme.androidInputBg
        tableView.separatorStyle = .none
        tableView.contentInset = UIEdgeInsets(top: 6, left: 0, bottom: 16, right: 0)

        refreshControl.tintColor = ServiceTheme.androidMain
        refreshControl.addTarget(self, action: #selector(getAcceptedOrders), for: .valueChanged)
        tableView.addSubview(refreshControl)

        tableView.estimatedRowHeight = 160
        tableView.rowHeight = UITableView.automaticDimension
        tableView.dataSource = self
        tableView.tableFooterView = UIView()
        tableView.isHidden = true

        setupEmptyState()
        getAcceptedOrders()
    }

    private func setupEmptyState() {
        emptyStateView = AndroidEmptyStateView(
            message: tableViewMessageText,
            showPromote: false,
            showModifyServiceArea: false,
            onRefresh: { [weak self] in self?.getAcceptedOrders() }
        )
        emptyStateView.isHidden = true
        view.addSubview(emptyStateView)
        NSLayoutConstraint.activate([
            emptyStateView.topAnchor.constraint(equalTo: tableView.topAnchor),
            emptyStateView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            emptyStateView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            emptyStateView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])
    }

    private func updateEmptyState() {
        let isEmpty = acceptedOrders.isEmpty
        emptyStateView.setMessage(tableViewMessageText)
        emptyStateView.isHidden = !isEmpty
        tableView.isHidden = isEmpty
    }

    @objc func getAcceptedOrders() {
        guard let token = Helper.getToken(), let url = IZURL.getAcceptedOrdersEndpoint else {
            refreshControl.endRefreshing()
            updateEmptyState()
            return
        }

        LoadingView.cover()
        tableViewMessageText = TableViewMessage.EmptyAcceptedOrders
        let headers = ["Authorization": token]

        AlamofireSessionManager.sharedInstance
            .request(url, method: .get, encoding: JSONEncoding.default, headers: headers)
            .responseJSON { [weak self] response in
                guard let self = self else { return }

                guard response.result.isSuccess else {
                    self.acceptedOrders.removeAll()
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
                        if let data = response.result.value, let jsonResponse = JSON(data).array {
                            self.acceptedOrders.removeAll()
                            for item in jsonResponse {
                                self.acceptedOrders.append(AcceptedOrder(item))
                            }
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

    func didButtonCliked(_ buttonName: ButtonName, cell: AcceptedOrderTableViewCell) {
        if case .closeOrder = buttonName {
            closeOrder(cell)
        }
    }

    func callProvider(phone: String) {
        ServiceAppContactHelper.callPhone(phone, from: self)
    }

    func whatsappProvider(phone: String) {
        ServiceAppContactHelper.openWhatsApp(phone, from: self)
    }

    func closeOrder(_ cell: AcceptedOrderTableViewCell) {
        guard let orderId = cell.OrderId(),
              let token = Helper.getToken(),
              let url = IZURL.closeOrderEndpoint else { return }

        LoadingView.cover()
        let headers = ["Authorization": token, "Content-Type": ContentType.json]
        let parameters = ["Id": orderId]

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
                    case .ok, .noContent:
                        let alert = Helper.standardAlert(NSLocalizedString("Zlecenie zostało zamknięte", comment: "")) { [weak self] in
                            self?.performSegue(withIdentifier: SegueIdentifier.RateFinishedOrder.rawValue, sender: cell)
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

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == SegueIdentifier.RateFinishedOrder.rawValue,
           let cell = sender as? AcceptedOrderTableViewCell,
           let aovc = segue.destination as? RateFinishedOrderViewController,
           let orderId = cell.OrderId() {
            aovc.orderId = orderId
            aovc.delegate = self
        }
    }
}

extension AcceptedOrdersViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return acceptedOrders.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: CellIdentifier.AcceptedOrder.rawValue, for: indexPath) as? AcceptedOrderTableViewCell else {
            return UITableViewCell()
        }
        cell.fillWith(acceptedOrders[indexPath.row])
        cell.delegate = self
        return cell
    }
}

extension AcceptedOrdersViewController: RateFinishedOrderViewControllerDelegate {
    func refreshData() {
        getAcceptedOrders()
    }
}
