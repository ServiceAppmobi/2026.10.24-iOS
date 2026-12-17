//
//  PaymentDataViewController.swift
//  ServiceApp (iOS 15+, Swift 5)
//

import UIKit
import SwiftyJSON
import KeychainSwift
import Alamofire
import DGCharts

class PaymentDataViewController: UIViewController {

    @IBOutlet weak var barchartView: BarChartView!
    @IBOutlet weak var tableView: UITableView!
    var rents = [Rent]()

    private let designContent = DKContentView()
    /// The outlet is weak, so the chart needs an owner once it leaves the storyboard hierarchy.
    private var chartView: BarChartView?

    override func viewDidLoad() {
        super.viewDidLoad()

        chartView = barchartView
        if let chart = chartView {
            chart.noDataText = NSLocalizedString("Brak danych", comment: "")
            chart.drawValueAboveBarEnabled = true
            chart.legend.enabled = false
            chart.chartDescription.enabled = false
            chart.xAxis.enabled = false
            chart.rightAxis.enabled = false
            chart.leftAxis.labelFont = DK.font(9)
            chart.leftAxis.labelTextColor = DK.faint
            chart.leftAxis.gridColor = DK.tile
            chart.leftAxis.axisLineColor = .clear
            // The chart moves from the storyboard layout into a card of the redesigned screen.
            chart.removeFromSuperview()
            chart.removeConstraints(chart.constraints)
            chart.translatesAutoresizingMaskIntoConstraints = false
            chart.heightAnchor.constraint(equalToConstant: 170).isActive = true
        }

        designContent.install(in: view)
        render()
        loadData()
    }

    private func render() {
        var views: [UIView] = [
            DK.sectionTitle(DK.tr("Wpłaty", "Payments"), subtitle: String(format: DK.tr("%d pozycji", "%d entries"), rents.count))
        ]
        guard !rents.isEmpty else {
            views.append(DKEmptyState(symbol: "creditcard", title: NSLocalizedString("Brak danych", comment: "")))
            designContent.set(views)
            return
        }
        if let chart = chartView {
            chart.isHidden = false
            views.append(DKCard([chart], padding: 12))
        }

        let header = DK.padded(DK.hstack([
            DK.caption(DK.tr("Data", "Created on")), DK.spacer(), DK.caption(ServiceAppI18n.tr("amount_label"))
        ]), UIEdgeInsets(top: 10, left: 16, bottom: 10, right: 16))
        header.backgroundColor = DK.soft
        header.layer.cornerRadius = 22
        header.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        var rows: [UIView] = [header]
        for rent in rents {
            let created = rent.createDate.map { Helper.dateFormat(Constants.ShordDateFormat).string(from: $0) } ?? "—"
            let detail = [rent.payerName ?? rent.name, rent.paymentType, rent.local].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
            let amount = rent.amount ?? 0
            var labels: [UIView] = [DK.label(created, size: 13, weight: .bold, lines: 1)]
            if !detail.isEmpty {
                labels.append(DK.label(detail, size: 12, color: DK.muted, lines: 2))
            }
            let amountLabel = DK.label(rent.formattedAmount ?? String(format: "%.2f", amount), size: 13, weight: .bold, color: amount >= 0 ? DK.green : DK.ink, lines: 1, alignment: .right)
            amountLabel.setContentHuggingPriority(.required, for: .horizontal)
            amountLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
            rows.append(DK.separator())
            rows.append(DK.padded(DK.hstack([DK.vstack(labels, spacing: 1), amountLabel], spacing: 12),
                                  UIEdgeInsets(top: 12, left: 16, bottom: 12, right: 16)))
        }
        let table = DKCard(padding: 0, spacing: 0)
        rows.forEach { table.stack.addArrangedSubview($0) }
        views.append(table)
        designContent.set(views)
    }

    func loadData() {
        guard let token = Helper.getToken(), let url = IZURL.getFinancesEndPoint else { return }

        LoadingView.cover()

        AlamofireSessionManager.sharedInstance
            .request(url, method: .get, encoding: JSONEncoding.default, headers: ["Authorization": token, "Content-Type": ContentType.json])
            .responseJSON { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }

                guard response.result.isSuccess else {
                    let alert = Helper.standardAlert(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage)
                    self.present(alert, animated: true, completion: nil)
                    return
                }

                guard let statusCode = response.response?.statusCode,
                      let httpCode = HTTPStatusCode(rawValue: statusCode) else { return }

                switch httpCode {
                case .ok:
                    if let data = response.result.value {
                        // GetFinances wraps the list in `payments`; a bare
                        // top-level array (old GetPaidRents shape) still parses.
                        let payments = JSON(data).array?.map { Rent(json: $0) }
                            ?? BalanceDetails(object: data).payments
                        self.rents = payments
                        var dataEntries: [BarChartDataEntry] = []
                        for (idx, bm) in payments.enumerated() {
                            let dataEntry = BarChartDataEntry(x: Double(idx), y: bm.amount ?? 0)
                            dataEntries.append(dataEntry)
                        }
                        let chartDS = BarChartDataSet(entries: dataEntries, label: ServiceAppI18n.tr("amount_label"))
                        chartDS.setColor(DK.blue)
                        chartDS.valueFont = DK.font(8)
                        chartDS.valueTextColor = DK.muted
                        self.chartView?.data = BarChartData(dataSet: chartDS)
                        self.render()
                    }

                case .badRequest:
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
                    break
                }
            }
    }
}
