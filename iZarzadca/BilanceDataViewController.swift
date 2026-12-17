//
//  BilanceDataViewController.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 10.04.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//

import UIKit
import SwiftyJSON
import KeychainSwift
import Alamofire

class BilanceDataViewController: UIViewController {

    @IBOutlet weak var Balance: UILabel!
    @IBOutlet weak var Billed: UILabel!
    @IBOutlet weak var BillDateLabel: UILabel!
    @IBOutlet weak var PaymentDateLabel: UILabel!
    private let designContent = DKContentView()
    private var details: BalanceDetails?
    // Finances chart state, mirroring the Meters chart (period / mode /
    // selected bar). The Meters chart itself is private to
    // MetersViewController, so this reuses its shared DK components and
    // styling rather than a shared chart component.
    private var chartPeriod = 6
    private var chartShowsPayments = false
    private var selectedChartBar: Int?

    override func viewDidLoad() {
        super.viewDidLoad()
        designContent.install(in: view)
        render()
        getRentInfo();
    }

    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        // Dispose of any resources that can be recreated.
    }
    
    func getRentInfo()  {
        if let token = Helper.getToken(), let url = IZURL.getFinancesEndPoint {
            
            LoadingView.cover()
            
            AlamofireSessionManager.sharedInstance.request(url, method: .get, encoding: JSONEncoding.default, headers: ["Authorization" : token, "Content-Type" : ContentType.json])
                .responseJSON { response in
                    
                    guard response.result.isSuccess else {
                        let alert = Helper.standardAlert(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage)
                        
                        self.present(alert, animated: true, completion: nil)
                        
                        LoadingView.hide()
                        return
                    }
                    
                    
                    if let statusCode = response.response?.statusCode {
                        
                        if let httpCode = HTTPStatusCode(rawValue: statusCode) {
                            switch httpCode {
                            case .ok:
                                if let data = response.result.value {
                                
                                    let balanceDetails = BalanceDetails(object: data)
                                    self.setBalanceData(details: balanceDetails);
                                }
                                
                            case .badRequest :
                                if let data = response.result.value {
                                    
                                    let jsonResponse = JSON(data)
                                    
                                    if let errorMessage = jsonResponse["message"].string {
                                        let alert = Helper.standardAlert(errorMessage)
                                        
                                        self.present(alert, animated: true, completion: nil)
                                    }
                                }
                            case .unAuthorized :
                                
                                let errorMessage = WSErrorDict[HTTPStatusCode.unAuthorized.rawValue] ?? ""
                                
                                let action = UIAlertAction(title: "OK", style: .default) { [weak weakSelf = self] (_: UIAlertAction!) in
                                    
                                    Helper.removeTokenInfo()
                                    
                                    weakSelf?.presentingViewController?.dismiss(animated: true, completion: nil)
                                    
                                }
                                
                                
                                let alert = UIAlertController(title: NSLocalizedString("Komunikat", comment: ""), message: errorMessage, preferredStyle: .alert)
                                
                                alert.addAction(action)
                                
                                self.present(alert, animated: true, completion: nil)
                                
                                
                            default:
                                break
                            }
                            
                            
                        }
                    }
                    LoadingView.hide()
            }
        }

    }
    func setBalanceData(details: BalanceDetails)  {
        self.details = details
        render()
    }

    private func render() {
        let balance = details?.formattedBalance ?? "—"
        let hero = DKGradientView(cornerRadius: 24)
        let caption = UILabel()
        caption.attributedText = NSAttributedString(
            string: DK.tr("Saldo lokalu", "Apartment balance").uppercased(),
            attributes: [.kern: 1.4, .font: DK.font(11, .bold), .foregroundColor: UIColor.white.withAlphaComponent(0.8)]
        )
        var heroViews: [UIView] = [caption, DK.label(balance, size: 34, weight: .bold, color: .white, lines: 1)]
        if let apartmentName = details?.apartmentName, !apartmentName.isEmpty {
            heroViews.append(DK.label(apartmentName, size: 13, weight: .bold,
                                      color: UIColor.white.withAlphaComponent(0.8), lines: 1))
        }
        // Keyed on the amount, not the formatted text: a currency format
        // need not start with "-" (e.g. "€-123.45" or "(€123.45)").
        if (details?.balanceAmount ?? 0) < 0 {
            let badge = DKBadge(DK.tr("Niedopłata", "Amount due"), color: DK.red, background: .white)
            heroViews.append(DK.hstack([badge, DK.spacer()]))
        }
        let heroStack = DK.vstack(heroViews, spacing: 8)
        heroStack.translatesAutoresizingMaskIntoConstraints = false
        hero.addSubview(heroStack)
        NSLayoutConstraint.activate([
            heroStack.topAnchor.constraint(equalTo: hero.topAnchor, constant: 20),
            heroStack.bottomAnchor.constraint(equalTo: hero.bottomAnchor, constant: -20),
            heroStack.leadingAnchor.constraint(equalTo: hero.leadingAnchor, constant: 20),
            heroStack.trailingAnchor.constraint(equalTo: hero.trailingAnchor, constant: -20)
        ])

        func date(_ value: Date?) -> String {
            value.map { Helper.dateFormat(Constants.ShordDateFormat).string(from: $0) } ?? "—"
        }
        func tile(_ title: String, _ value: String) -> UIView {
            let box = DK.padded(DK.vstack([
                DK.label(title, size: 11, weight: .bold, color: DK.faint),
                DK.label(value, size: 13, weight: .bold)
            ], spacing: 4), UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12))
            box.backgroundColor = DK.soft
            box.layer.cornerRadius = 16
            return box
        }
        let advances = details?.advancePayments ?? []
        // The card header/tiles keep showing the last advance pay; without a
        // lastRent summary they fall back to the latest advance payment.
        let lastRent = details?.lastRent
            ?? advances.max { ($0.paymentDate ?? .distantPast) < ($1.paymentDate ?? .distantPast) }
        var advanceViews: [UIView] = [
            DK.hstack([
                DK.label(DK.tr("Ostatnie naliczenie", "Last advance pay"), size: 15, weight: .bold),
                DK.spacer(),
                DK.label(lastRent?.formattedAmount ?? "—", size: 17, weight: .bold, color: DK.blue, lines: 1)
            ]),
            DK.hstack([
                tile(NSLocalizedString("Wystawiona", comment: ""), date(lastRent?.createDate)),
                tile(NSLocalizedString("Termin płatności", comment: ""),
                     date(lastRent?.paymentDate ?? lastRent?.dueDate))
            ], spacing: 8, alignment: .fill, distribution: .fillEqually)
        ]
        // Below the balance tile and last-advance summary, the full list of
        // generated advance payments for the apartment (advancePayments):
        // every record, in the row styling the Payments tab already uses —
        // payment date, issued/status detail, amount with the apartment
        // currency on the right.
        advanceViews.append(DK.separator())
        advanceViews.append(DK.hstack([
            DK.label(DK.tr("Naliczenia zaliczek", "Advance payments"), size: 15, weight: .bold),
            DK.spacer(),
            DK.caption(String(format: DK.tr("%d pozycji", "%d entries"), advances.count))
        ]))
        if advances.isEmpty && details != nil {
            advanceViews.append(DKEmptyState(
                symbol: "doc.text",
                title: DK.tr("Brak naliczeń zaliczek", "No advance payments")))
        }
        for advancePayment in advances {
            var labels: [UIView] = [DK.label(date(advancePayment.paymentDate ?? advancePayment.dueDate),
                                             size: 13, weight: .bold, lines: 1)]
            let detail = [
                advancePayment.createDate.map {
                    "\(NSLocalizedString("Wystawiona", comment: "")): \(date($0))"
                },
                advancePayment.status
            ].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
            if !detail.isEmpty {
                labels.append(DK.label(detail, size: 12, color: DK.muted, lines: 2))
            }
            let amountLabel = DK.label(advancePayment.formattedAmount ?? "—", size: 13, weight: .bold,
                                       color: DK.blue, lines: 1, alignment: .right)
            amountLabel.setContentHuggingPriority(.required, for: .horizontal)
            amountLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
            advanceViews.append(DK.separator())
            advanceViews.append(DK.hstack([DK.vstack(labels, spacing: 1), amountLabel], spacing: 12))
        }
        let advance = DKCard(advanceViews, spacing: 12)

        // Balance tile first, then the chart, then the advance list —
        // both existing cards keep their design and content unchanged.
        designContent.set([hero, chartCard(), advance])
    }

    /// Monthly bar chart in the Meters chart's style: 3/6/12 mo. period
    /// pills, an Advance/Payments toggle (the Meters Usage/Cost toggle),
    /// tappable bars, and a detail box with the tapped month and amount.
    /// Amounts are summed per calendar month from the GetFinances
    /// `advancePayments` / `payments` already loaded for this screen and
    /// shown in the apartment currency.
    private func chartCard() -> UIView {
        let advanceEntries: [(date: Date, amount: Double)] = (details?.advancePayments ?? []).compactMap { advancePayment in
            // Same primary date the advance list rows show.
            guard let date = advancePayment.paymentDate ?? advancePayment.dueDate ?? advancePayment.createDate,
                  let amount = advancePayment.amount else { return nil }
            return (date: date, amount: amount)
        }
        let paymentEntries: [(date: Date, amount: Double)] = (details?.payments ?? []).compactMap { payment in
            guard let date = payment.createDate, let amount = payment.amount else { return nil }
            return (date: date, amount: amount)
        }

        // The window ends at the latest month present in either series
        // (so older data still charts), or the current month before the
        // payload loads / when there is no dated data yet.
        let calendar = Calendar.current
        let anchor = (advanceEntries + paymentEntries).map { $0.date }.max() ?? Date()
        let anchorMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: anchor)) ?? anchor
        let months: [Date] = (0..<chartPeriod).reversed().map { offset in
            calendar.date(byAdding: .month, value: -offset, to: anchorMonth) ?? anchorMonth
        }
        func monthlyTotals(_ entries: [(date: Date, amount: Double)]) -> [Double] {
            months.map { month in
                entries
                    .filter { calendar.isDate($0.date, equalTo: month, toGranularity: .month) }
                    .reduce(0) { $0 + $1.amount }
            }
        }
        let advanceTotals = monthlyTotals(advanceEntries)
        let paymentTotals = monthlyTotals(paymentEntries)
        let values = chartShowsPayments ? paymentTotals : advanceTotals
        let otherValues = chartShowsPayments ? advanceTotals : paymentTotals
        let maxValue = values.map { abs($0) }.max() ?? 0

        // Same short month names as the Meters chart.
        let monthNames = DK.isPolish
            ? ["Sty", "Lut", "Mar", "Kwi", "Maj", "Cze", "Lip", "Sie", "Wrz", "Paź", "Lis", "Gru"]
            : ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        func monthLabel(_ month: Date) -> String {
            let index = calendar.component(.month, from: month) - 1
            return monthNames.indices.contains(index) ? monthNames[index] : ""
        }
        func monthYearLabel(_ month: Date) -> String {
            "\(monthLabel(month)) \(calendar.component(.year, from: month))"
        }
        func formatted(_ amount: Double) -> String {
            FinanceJSON.formattedAmount(amount, currency: details?.currency, country: details?.country) ?? "—"
        }
        func wholeAmount(_ amount: Double) -> String {
            let formatter = NumberFormatter()
            formatter.numberStyle = .decimal
            formatter.locale = Locale.current
            formatter.minimumFractionDigits = 0
            formatter.maximumFractionDigits = 0
            return formatter.string(from: NSNumber(value: amount)) ?? String(Int(amount.rounded()))
        }
        let advanceTitle = DK.tr("Zaliczki", "Advance")
        let paymentsTitle = DK.tr("Płatności", "Payments")

        let periods = DKPillTabs(titles: [3, 6, 12].map { "\($0) \(DK.tr("mies.", "mo."))" },
                                 selectedIndex: [3, 6, 12].firstIndex(of: chartPeriod) ?? 1)
        periods.onChange = { [weak self] index in
            self?.chartPeriod = [3, 6, 12][index]
            self?.selectedChartBar = nil
            self?.render()
        }
        let mode = DKPillTabs(titles: [advanceTitle, paymentsTitle],
                              selectedIndex: chartShowsPayments ? 1 : 0)
        mode.onChange = { [weak self] index in
            self?.chartShowsPayments = (index == 1)
            self?.render()
        }

        var badgeText = chartShowsPayments ? paymentsTitle : advanceTitle
        if let currency = details?.currency, !currency.isEmpty {
            badgeText = currency
        }
        var views: [UIView] = [
            DK.hstack([DK.label(DK.tr("Wykres finansów", "Finances chart"), size: 16, weight: .bold), DK.spacer(),
                       DKBadge(badgeText, color: DK.blue, background: DK.blueSoft)]),
            periods, mode
        ]

        if details != nil && advanceEntries.isEmpty && paymentEntries.isEmpty {
            views.append(DKEmptyState(
                symbol: "chart.bar",
                title: DK.tr("Brak danych finansowych", "No finance data")))
            return DKCard(views, spacing: 12)
        }

        let bars = DK.hstack([], spacing: chartPeriod == 12 ? 3 : 8, alignment: .bottom, distribution: .fillEqually)
        bars.translatesAutoresizingMaskIntoConstraints = false
        bars.heightAnchor.constraint(equalToConstant: 150).isActive = true
        for (index, value) in values.enumerated() {
            let isSelected = (selectedChartBar == index)
            let valueLabel = DK.label(chartPeriod == 12 ? "" : wholeAmount(value), size: 10, weight: .bold,
                                      color: isSelected ? DK.blue : DK.faint, lines: 1, alignment: .center)
            let bar: UIView = isSelected ? DKGradientView(cornerRadius: 6) : UIView()
            if !isSelected {
                bar.backgroundColor = DK.blue.withAlphaComponent(0.8)
                bar.layer.cornerRadius = 6
            }
            bar.translatesAutoresizingMaskIntoConstraints = false
            bar.heightAnchor.constraint(
                equalToConstant: max(8, CGFloat(maxValue > 0 ? abs(value) / maxValue : 0) * 104)).isActive = true
            let month = DK.label(monthLabel(months[index]), size: chartPeriod == 12 ? 8 : 10, weight: .bold,
                                 color: isSelected ? DK.blue : DK.muted, lines: 1, alignment: .center)
            let column = FinancesBarControl(views: [valueLabel, bar, month])
            column.accessibilityLabel = "\(monthYearLabel(months[index])): \(formatted(value))"
            column.onTap = { [weak self] in
                self?.selectedChartBar = isSelected ? nil : index
                self?.render()
            }
            bars.addArrangedSubview(column)
        }
        views.append(bars)

        if let index = selectedChartBar, values.indices.contains(index) {
            // Tapped month + amount in the apartment currency, with the
            // other series for the same month below (as Meters shows the
            // other of usage/cost).
            let detail = DK.padded(DK.vstack([
                DK.label("\(monthYearLabel(months[index])) · \(formatted(values[index]))",
                         size: 13, weight: .bold, color: DK.blue),
                DK.label("\(chartShowsPayments ? advanceTitle : paymentsTitle): \(formatted(otherValues[index]))",
                         size: 12, color: DK.text),
                DK.label(DK.tr("Kliknij słupek ponownie, aby ukryć.", "Tap the bar again to hide."),
                         size: 11, color: DK.faint)
            ], spacing: 2), UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12))
            detail.backgroundColor = DK.blueSoft
            detail.layer.cornerRadius = 16
            views.append(detail)
        } else {
            views.append(DK.label(DK.tr("Kliknij słupek, aby zobaczyć miesiąc i kwotę.",
                                        "Tap a bar to see the month and amount."),
                                  size: 11, color: DK.faint, alignment: .center))
        }
        return DKCard(views, spacing: 12)
    }
}

/// One tappable chart column (value, bar, month), as in the Meters chart —
/// that control is private to MetersViewController, so it is mirrored here.
private final class FinancesBarControl: UIControl {

    var onTap: (() -> Void)?

    init(views: [UIView]) {
        super.init(frame: .zero)
        let stack = DK.vstack(views, spacing: 4)
        stack.isUserInteractionEnabled = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(greaterThanOrEqualTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])
        isAccessibilityElement = true
        accessibilityTraits = .button
        addTarget(self, action: #selector(tapped), for: .touchUpInside)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    @objc private func tapped() {
        onTap?()
    }
}
