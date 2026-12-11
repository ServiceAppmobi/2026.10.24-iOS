//
//  PendingOrdersViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 My Orders Waiting Tab Parity)
//

import UIKit
import KeychainSwift
import Alamofire
import SwiftyJSON
import CoreLocation

class PendingOrdersViewController: UIViewController, PendingOrderCellProtocol {

    @IBOutlet private weak var tableView: UITableView!
    fileprivate var pendingOrders = [PendingOrder]()
    var tableViewMessageText = TableViewMessage.EmptyPendingOrders
    let refreshControl = UIRefreshControl()
    private var emptyStateView: AndroidEmptyStateView!

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ServiceTheme.androidInputBg
        tableView.backgroundColor = ServiceTheme.androidInputBg
        tableView.separatorStyle = .none
        tableView.contentInset = UIEdgeInsets(top: 6, left: 0, bottom: 16, right: 0)

        refreshControl.tintColor = ServiceTheme.androidMain
        refreshControl.addTarget(self, action: #selector(self.getPendingOrders), for: .valueChanged)
        tableView.addSubview(refreshControl)

        tableView.dataSource = self
        tableView.delegate = self
        tableView.estimatedRowHeight = 140
        tableView.rowHeight = UITableView.automaticDimension
        tableView.tableFooterView = UIView()
        tableView.isHidden = true

        setupEmptyState()
        getPendingOrders()
    }

    private func setupEmptyState() {
        emptyStateView = AndroidEmptyStateView(
            message: tableViewMessageText,
            showPromote: false,
            showModifyServiceArea: false,
            onRefresh: { [weak self] in self?.getPendingOrders() }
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
        let isEmpty = pendingOrders.isEmpty
        emptyStateView.setMessage(tableViewMessageText)
        emptyStateView.isHidden = !isEmpty
        tableView.isHidden = isEmpty
    }

    @objc func getPendingOrders() {
        guard let token = Helper.getToken(), let url = IZURL.getPendingOrdersEndpoint else {
            LoadingView.hide()
            refreshControl.endRefreshing()
            updateEmptyState()
            return
        }

        LoadingView.cover()
        tableViewMessageText = TableViewMessage.EmptyPendingOrders
        let headers = ["Authorization": token]

        AlamofireSessionManager.sharedInstance
            .request(url, method: .get, encoding: JSONEncoding.default, headers: headers)
            .responseJSON { [weak self] response in
                guard let self = self else { return }

                guard response.result.isSuccess else {
                    self.pendingOrders.removeAll()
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
                            self.pendingOrders.removeAll()
                            for item in jsonResponse {
                                self.pendingOrders.append(PendingOrder(item))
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
                LoadingView.hide()
                self.refreshControl.endRefreshing()
            }
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == SegueIdentifier.AskAgain.rawValue,
           let cell = sender as? PendingOrderTableViewCell,
           let aavc = segue.destination as? AskAgainViewController,
           let orderId = cell.OrderId() {
            aavc.pendingOrder = findPendingOrderWithId(orderId)
            aavc.delegate = self
        }
    }

    func didButtonCliked(_ buttonName: ButtonName, cell: PendingOrderTableViewCell) {
        switch buttonName {
        case .askAgain:
            performSegue(withIdentifier: SegueIdentifier.AskAgain.rawValue, sender: cell)
        case .cancelOrder:
            cancelOrder(cell)
        default:
            break
        }
    }

    func cancelOrder(_ cell: PendingOrderTableViewCell) {
        guard let orderId = cell.OrderId(),
              let token = Helper.getToken(),
              let url = IZURL.deletePendingOrderEndpoint else { return }

        LoadingView.cover()
        let headers = ["Authorization": token, "Content-Type": ContentType.json]
        let parameters = ["Id": orderId]

        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: parameters, encoding: JSONEncoding.default, headers: headers)
            .responseJSON { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }

                if let statusCode = response.response?.statusCode,
                   let httpCode = HTTPStatusCode(rawValue: statusCode) {
                    switch httpCode {
                    case .noContent, .ok:
                        let alert = Helper.standardAlert(NSLocalizedString("Zlecenie zostało anulowane.", comment: "")) { [weak self] in
                            self?.getPendingOrders()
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

    func findPendingOrderWithId(_ orderId: String?) -> PendingOrder? {
        return pendingOrders.first { $0.id == orderId }
    }
}

extension PendingOrdersViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return pendingOrders.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: CellIdentifier.PendingOrder.rawValue, for: indexPath) as? PendingOrderTableViewCell else {
            return UITableViewCell()
        }
        cell.fillWith(pendingOrders[indexPath.row])
        cell.delegate = self
        return cell
    }
}

extension PendingOrdersViewController: AskAgainViewControllerDelegate {
    func refreshData() {
        getPendingOrders()
    }
}
