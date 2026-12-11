//
//  FinishedOrdersViewController.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 My Orders Completed Tab Parity)
//

import UIKit
import KeychainSwift
import SwiftyJSON
import Alamofire
import CoreLocation

class FinishedOrdersViewController: UIViewController, FinishedOrderCellProtocol {
    @IBOutlet private weak var tableView: UITableView!

    let refreshControl = UIRefreshControl()
    fileprivate lazy var finishedOrders = [FinishedOrder]()
    var tableViewMessageText = TableViewMessage.EmptyFinishedOrders
    private var emptyStateView: AndroidEmptyStateView!

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ServiceTheme.androidInputBg
        tableView.backgroundColor = ServiceTheme.androidInputBg
        tableView.separatorStyle = .none
        tableView.contentInset = UIEdgeInsets(top: 6, left: 0, bottom: 16, right: 0)

        refreshControl.tintColor = ServiceTheme.androidMain
        refreshControl.addTarget(self, action: #selector(self.getFinishedOrders), for: .valueChanged)
        tableView.addSubview(refreshControl)

        tableView.estimatedRowHeight = 140
        tableView.rowHeight = UITableView.automaticDimension
        tableView.dataSource = self
        tableView.tableFooterView = UIView()
        tableView.isHidden = true

        setupEmptyState()
        getFinishedOrders()
    }

    private func setupEmptyState() {
        emptyStateView = AndroidEmptyStateView(
            message: tableViewMessageText,
            showPromote: false,
            showModifyServiceArea: false,
            onRefresh: { [weak self] in self?.getFinishedOrders() }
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
        let isEmpty = finishedOrders.isEmpty
        emptyStateView.setMessage(tableViewMessageText)
        emptyStateView.isHidden = !isEmpty
        tableView.isHidden = isEmpty
    }

    @objc func getFinishedOrders() {
        guard let token = Helper.getToken(), let url = IZURL.getFinishedOrdersEndpoint else {
            refreshControl.endRefreshing()
            LoadingView.hide()
            updateEmptyState()
            return
        }

        LoadingView.cover()
        tableViewMessageText = TableViewMessage.EmptyFinishedOrders
        let headers = ["Authorization": token]

        AlamofireSessionManager.sharedInstance
            .request(url, method: .get, encoding: JSONEncoding.default, headers: headers)
            .responseJSON { [weak self] response in
                guard let self = self else { return }

                guard response.result.isSuccess else {
                    self.finishedOrders.removeAll()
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
                            self.finishedOrders.removeAll()
                            for item in jsonResponse {
                                self.finishedOrders.append(FinishedOrder(item))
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

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == SegueIdentifier.RateFinishedOrder.rawValue,
           let cell = sender as? FinishedOrderTableViewCell,
           let aavc = segue.destination as? RateFinishedOrderViewController,
           let orderId = cell.OrderId() {
            aavc.orderId = orderId
            aavc.delegate = self
        }
    }

    func didButtonCliked(_ buttonName: ButtonName, cell: FinishedOrderTableViewCell) {
        if case .rateOrder = buttonName {
            self.performSegue(withIdentifier: SegueIdentifier.RateFinishedOrder.rawValue, sender: cell)
        }
    }
}

extension FinishedOrdersViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return finishedOrders.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: CellIdentifier.FinishedOrder.rawValue, for: indexPath) as? FinishedOrderTableViewCell else {
            return UITableViewCell()
        }
        cell.fillWith(finishedOrders[indexPath.row])
        cell.delegate = self
        return cell
    }
}

extension FinishedOrdersViewController: RateFinishedOrderViewControllerDelegate {
    func refreshData() {
        getFinishedOrders()
    }
}
