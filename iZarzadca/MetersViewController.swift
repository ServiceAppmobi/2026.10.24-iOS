//
//  MetersViewController.swift
//  ServiceApp — "Liczniki": utility meters (water / electricity / gas).
//

import UIKit
import AVFoundation
import Vision

// MARK: - Model

private enum MetersKind: Int, CaseIterable {
    case water, electricity, gas

    var label: String {
        switch self {
        case .water: return DK.tr("Woda", "Water")
        case .electricity: return DK.tr("Prąd", "Electricity")
        case .gas: return DK.tr("Gaz", "Gas")
        }
    }

    var unit: String { self == .electricity ? "kWh" : "m³" }

    var unitPrice: Double {
        switch self {
        case .water: return 2
        case .electricity: return 0.85
        case .gas: return 1.2
        }
    }

    var average: Double {
        switch self {
        case .water: return 12
        case .electricity: return 180
        case .gas: return 28
        }
    }

    var trend: String {
        switch self {
        case .water: return "+8%"
        case .electricity: return "-5%"
        case .gas: return "+4%"
        }
    }

    var trendUp: Bool { self != .electricity }

    var monthly: [Double] {
        switch self {
        case .water: return [9, 10, 11, 10, 12, 13, 11, 12, 10, 11, 11, 12]
        case .electricity: return [165, 172, 180, 158, 175, 190, 185, 178, 168, 172, 175, 180]
        case .gas: return [32, 30, 28, 26, 24, 22, 20, 21, 23, 25, 27, 28]
        }
    }
}

private enum MetersSource {
    case scanner, manual, automatic

    var label: String {
        switch self {
        case .scanner: return DK.tr("Skaner", "Scanner")
        case .manual: return DK.tr("Ręczny", "Manual")
        case .automatic: return DK.tr("Automatyczny", "Automatic")
        }
    }
}

private enum MetersStatus {
    case approved, pending

    var label: String {
        self == .approved ? DK.tr("Zatwierdzony", "Approved") : DK.tr("Oczekuje", "Pending")
    }
}

private enum MetersFilter: Int, CaseIterable {
    case all, scanner, manual

    var label: String {
        switch self {
        case .all: return DK.tr("Wszystkie", "All")
        case .scanner: return MetersSource.scanner.label
        case .manual: return MetersSource.manual.label
        }
    }

    func matches(_ source: MetersSource) -> Bool {
        switch self {
        case .all: return true
        case .scanner: return source == .scanner
        case .manual: return source == .manual
        }
    }
}

private struct MetersReading {
    let id: String
    let kind: MetersKind
    let dateIso: String
    let reading: Double
    let usage: Double
    let cost: Double
    let source: MetersSource
    let status: MetersStatus
    var note: String? = nil
    var sentToManager = false

    var date: String { MetersFormat.display(iso: dateIso) }
}

private enum MetersSample {
    static let apartment = "Apt 12 - Newtown Manor"

    static let readings: [MetersReading] = [
        MetersReading(id: "m-w-1", kind: .water, dateIso: "2026-12-02", reading: 1248, usage: 12, cost: 24, source: .scanner, status: .approved),
        MetersReading(id: "m-w-2", kind: .water, dateIso: "2026-11-01", reading: 1236, usage: 11, cost: 22, source: .manual, status: .approved),
        MetersReading(id: "m-w-3", kind: .water, dateIso: "2026-10-01", reading: 1225, usage: 10, cost: 20, source: .automatic, status: .approved),
        MetersReading(id: "m-w-4", kind: .water, dateIso: "2026-09-01", reading: 1215, usage: 9, cost: 18, source: .manual, status: .approved),
        MetersReading(id: "m-e-1", kind: .electricity, dateIso: "2026-12-02", reading: 1842, usage: 180, cost: 153, source: .scanner, status: .approved),
        MetersReading(id: "m-e-2", kind: .electricity, dateIso: "2026-11-01", reading: 1662, usage: 175, cost: 148.75, source: .manual, status: .approved),
        MetersReading(id: "m-e-3", kind: .electricity, dateIso: "2026-10-01", reading: 1487, usage: 172, cost: 146.2, source: .automatic, status: .approved),
        MetersReading(id: "m-e-4", kind: .electricity, dateIso: "2026-09-01", reading: 1315, usage: 168, cost: 142.8, source: .manual, status: .pending),
        MetersReading(id: "m-g-1", kind: .gas, dateIso: "2026-12-02", reading: 312, usage: 28, cost: 33.6, source: .scanner, status: .approved),
        MetersReading(id: "m-g-2", kind: .gas, dateIso: "2026-11-01", reading: 284, usage: 27, cost: 32.4, source: .manual, status: .approved),
        MetersReading(id: "m-g-3", kind: .gas, dateIso: "2026-10-01", reading: 257, usage: 25, cost: 30, source: .automatic, status: .approved),
        MetersReading(id: "m-g-4", kind: .gas, dateIso: "2026-09-01", reading: 232, usage: 23, cost: 27.6, source: .manual, status: .approved)
    ]
}

/// Phase of one scanner sheet presentation.
private enum MetersScanPhase {
    case starting, scanning, recognized, denied, unavailable
}

/// State of one scanner sheet presentation. Owns the camera scanner; the sheet's
/// builder closure retains this state, so dismissing the sheet releases both and
/// the scanner stops (it also stops when its preview leaves the window).
private final class MetersScanState {
    var phase: MetersScanPhase = .starting
    var recognized = ""
    /// Latest reading of this meter before scanning, used to rank OCR candidates.
    let previous: Double?
    let average: Double
    let scanner = MetersCameraScanner()
    weak var sheet: DKSheetViewController?
    private var activeObserver: NSObjectProtocol?

    init(previous: Double?, average: Double) {
        self.previous = previous
        self.average = average
        scanner.onReading = { [weak self] text in
            guard let self = self, self.phase == .starting || self.phase == .scanning else { return }
            self.recognized = text
            self.phase = .recognized
            self.scanner.stop()
            self.sheet?.rebuild()
        }
        scanner.onFailure = { [weak self] in
            guard let self = self, self.phase == .starting || self.phase == .scanning else { return }
            self.phase = .unavailable
            self.sheet?.rebuild()
        }
        // Coming back from Settings after granting camera access (or from the
        // background, which interrupts the session) resumes scanning.
        activeObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            guard let self = self, self.sheet != nil else { return }
            if self.phase == .denied,
               AVCaptureDevice.authorizationStatus(for: .video) == .authorized {
                self.phase = .scanning
                self.scanner.start(previous: self.previous, average: self.average)
                self.sheet?.rebuild()
            } else if self.phase == .scanning {
                self.scanner.start(previous: self.previous, average: self.average)
            }
        }
    }

    deinit {
        if let activeObserver = activeObserver {
            NotificationCenter.default.removeObserver(activeObserver)
        }
        scanner.stop()
    }

    func restart() {
        recognized = ""
        phase = .scanning
        sheet?.rebuild()
        scanner.start(previous: previous, average: average)
    }
}

/// State of one add / edit form presentation.
private final class MetersFormDraft {
    let editing: MetersReading?
    var readingText: String
    var dateIso: String
    var note: String
    var send: Bool
    /// Value proposed by the scanner; saving it unchanged marks the reading as scanned.
    let recognized: String

    init(editing: MetersReading?, readingText: String, dateIso: String, note: String, send: Bool, recognized: String) {
        self.editing = editing
        self.readingText = readingText
        self.dateIso = dateIso
        self.note = note
        self.send = send
        self.recognized = recognized
    }
}

// MARK: - Formatting

private enum MetersFormat {

    static let months = DK.isPolish
        ? ["Sty", "Lut", "Mar", "Kwi", "Maj", "Cze", "Lip", "Sie", "Wrz", "Paź", "Lis", "Gru"]
        : ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

    private static func formatter(fractionDigits: Int) -> NumberFormatter {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: DK.isPolish ? "pl_PL" : "en_GB")
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = fractionDigits
        formatter.maximumFractionDigits = fractionDigits
        formatter.roundingMode = .halfUp
        return formatter
    }

    private static let wholeFormatter = formatter(fractionDigits: 0)
    private static let costFormatter = formatter(fractionDigits: 2)

    private static let isoFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    static func number(_ value: Double) -> String {
        wholeFormatter.string(from: NSNumber(value: value)) ?? String(Int(value.rounded()))
    }

    static func cost(_ value: Double) -> String {
        "€ " + (costFormatter.string(from: NSNumber(value: value)) ?? String(format: "%.2f", value))
    }

    /// Plain digits without grouping ("1260", "1260.5") — used for editable values.
    static func plain(_ value: Double) -> String {
        if let whole = Int(exactly: value) { return String(whole) }
        return String(value)
    }

    static func display(iso: String) -> String {
        let parts = iso.split(separator: "-")
        guard parts.count == 3 else { return iso }
        return "\(parts[2]).\(parts[1]).\(parts[0])"
    }

    static func iso(_ date: Date) -> String { isoFormatter.string(from: date) }
    static func date(iso: String) -> Date? { isoFormatter.date(from: iso) }
    static func todayIso() -> String { iso(Date()) }
}

// MARK: - Small view helpers

private enum MetersUI {

    /// Wraps a view in a tinted rounded box.
    static func box(_ view: UIView, background: UIColor, padding: CGFloat = 12, radius: CGFloat = 16) -> UIView {
        let wrap = DK.padded(view, UIEdgeInsets(top: padding, left: padding, bottom: padding, right: padding))
        wrap.backgroundColor = background
        wrap.layer.cornerRadius = radius
        return wrap
    }

    /// 12pt muted line where the parts flagged `true` are emphasised.
    static func richLine(_ parts: [(String, Bool)]) -> UILabel {
        let text = NSMutableAttributedString()
        for (string, strong) in parts {
            text.append(NSAttributedString(string: string, attributes: [
                .font: DK.font(12, strong ? .bold : .regular),
                .foregroundColor: strong ? DK.ink : DK.muted
            ]))
        }
        let label = UILabel()
        label.numberOfLines = 0
        label.attributedText = text
        return label
    }

    /// Read-only blue pill showing the meter type in forms.
    static func typeBox(_ text: String, alignment: NSTextAlignment) -> UIView {
        let label = DK.label(text, size: 14, weight: .bold, color: DK.blue, lines: 1, alignment: alignment)
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.7
        let wrap = DK.padded(label, UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16))
        wrap.backgroundColor = DK.blueSoft
        wrap.layer.cornerRadius = 16
        wrap.translatesAutoresizingMaskIntoConstraints = false
        wrap.heightAnchor.constraint(equalToConstant: 48).isActive = true
        return wrap
    }

    static func softButton(_ title: String, symbol: String? = nil, tint: UIColor = DK.ink, background: UIColor = DK.tile) -> DKButton {
        DKButton(title: title, symbol: symbol, style: .soft(tint: tint, background: background), height: 48, fontSize: 13)
    }
}

// MARK: - Screen

final class MetersViewController: DKScreenViewController {

    private var kind: MetersKind = .water
    private var period = 6
    private var showsCost = false
    private var selectedBar: Int?
    private var filter: MetersFilter = .all
    private var readings = MetersSample.readings
    private var nextId = 1

    init() {
        super.init(nibName: nil, bundle: nil)
        title = DK.tr("Liczniki", "Meters")
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        let tabs = DKPillTabs(titles: MetersKind.allCases.map { $0.label })
        tabs.onChange = { [weak self] index in
            self?.kind = MetersKind(rawValue: index) ?? .water
            self?.selectedBar = nil
            self?.rebuild()
        }
        setPinnedTop(tabs)
    }

    /// Readings of the selected meter, newest first.
    private var kindReadings: [MetersReading] {
        readings.filter { $0.kind == kind }.sorted { $0.dateIso > $1.dateIso }
    }

    override func buildContent() -> [UIView] {
        let current = kindReadings.first
        var views: [UIView] = [
            DK.sectionTitle("\(DK.tr("Liczniki", "Meters")) · \(kind.label)",
                            subtitle: "\(DK.tr("Mieszkanie", "Apartment")): \(MetersSample.apartment)"),
            heroCard(current),
            chartCard()
        ]

        let visible = kindReadings.filter { filter.matches($0.source) }
        views.append(DK.hstack([
            DK.label(DK.tr("Lista odczytów", "Readings"), size: 16, weight: .bold),
            DK.spacer(),
            DKBadge("\(visible.count)", color: DK.muted, background: DK.tile)
        ]))
        let chips = DKChipBar(titles: MetersFilter.allCases.map { $0.label }, selectedIndex: filter.rawValue)
        chips.onChange = { [weak self] index in
            self?.filter = MetersFilter(rawValue: index) ?? .all
            self?.rebuild()
        }
        views.append(chips)
        if visible.isEmpty {
            views.append(DKEmptyState(symbol: "gauge", title: DK.tr("Brak odczytów dla tego filtra", "No readings for this filter")))
        }
        views.append(contentsOf: visible.map { readingCard($0) })

        let scan = DKButton(title: DK.tr("Dodaj odczyt - Skaner telefonu", "Add reading - Phone scanner"), symbol: "camera", height: 54)
        scan.onTap = { [weak self] in self?.openScanner() }
        let manual = DKButton(title: DK.tr("Wpisz ręcznie", "Enter manually"), symbol: "keyboard", style: .outline)
        manual.onTap = { [weak self] in self?.openForm(editing: nil, recognized: "") }
        views.append(contentsOf: [DK.spacer(height: 4), scan, manual])
        return views
    }

    private func heroCard(_ current: MetersReading?) -> UIView {
        let trend = DKBadge(
            "\(kind.trend) \(DK.tr("vs poprzedni miesiąc", "vs last month"))",
            color: kind.trendUp ? DK.amber : DK.green,
            background: kind.trendUp ? DK.amberSoft : DK.greenSoft
        )
        let average = DK.vstack([
            DK.label(DK.tr("Średnie zużycie miesięczne", "Average monthly usage"), size: 11, weight: .bold, color: DK.faint),
            DK.label("\(MetersFormat.number(kind.average)) \(kind.unit)", size: 15, weight: .bold)
        ], spacing: 2)
        return DKCard([
            DK.caption(DK.tr("Aktualny odczyt", "Current reading")),
            DK.label(current.map { "\(MetersFormat.number($0.reading)) \(kind.unit)" } ?? "—", size: 30, weight: .bold, color: DK.blue, lines: 1),
            MetersUI.richLine([(DK.tr("Ostatni odczyt: ", "Last reading: "), false), (current?.date ?? "—", true)]),
            MetersUI.box(DK.hstack([average, DK.spacer(), trend], spacing: 8), background: DK.soft)
        ], spacing: 6)
    }

    private func chartCard() -> UIView {
        let values = Array(kind.monthly.suffix(period))
        let months = Array(MetersFormat.months.suffix(period))
        let display = values.map { showsCost ? $0 * kind.unitPrice : $0 }
        let maxValue = max(display.max() ?? 1, 1)

        let periods = DKPillTabs(titles: [3, 6, 12].map { "\($0) \(DK.tr("mies.", "mo."))" }, selectedIndex: [3, 6, 12].firstIndex(of: period) ?? 1)
        periods.onChange = { [weak self] index in
            self?.period = [3, 6, 12][index]
            self?.selectedBar = nil
            self?.rebuild()
        }
        let mode = DKPillTabs(titles: [DK.tr("Zużycie", "Usage"), DK.tr("Koszt", "Cost")], selectedIndex: showsCost ? 1 : 0)
        mode.onChange = { [weak self] index in
            self?.showsCost = (index == 1)
            self?.rebuild()
        }

        let bars = DK.hstack([], spacing: period == 12 ? 3 : 8, alignment: .bottom, distribution: .fillEqually)
        bars.translatesAutoresizingMaskIntoConstraints = false
        bars.heightAnchor.constraint(equalToConstant: 150).isActive = true
        for (index, value) in display.enumerated() {
            let isSelected = (selectedBar == index)
            let valueText = showsCost ? "€\(Int(value.rounded()))" : MetersFormat.number(value)
            let valueLabel = DK.label(period == 12 ? "" : valueText, size: 10, weight: .bold, color: isSelected ? DK.blue : DK.faint, lines: 1, alignment: .center)
            let bar: UIView = isSelected ? DKGradientView(cornerRadius: 6) : UIView()
            if !isSelected {
                bar.backgroundColor = DK.blue.withAlphaComponent(0.8)
                bar.layer.cornerRadius = 6
            }
            bar.translatesAutoresizingMaskIntoConstraints = false
            bar.heightAnchor.constraint(equalToConstant: max(8, CGFloat(value / maxValue) * 104)).isActive = true
            let monthLabel = DK.label(months[index], size: period == 12 ? 8 : 10, weight: .bold, color: isSelected ? DK.blue : DK.muted, lines: 1, alignment: .center)
            let column = MetersBarControl(views: [valueLabel, bar, monthLabel])
            column.accessibilityLabel = "\(months[index]): \(valueText)"
            column.onTap = { [weak self] in
                self?.selectedBar = isSelected ? nil : index
                self?.rebuild()
            }
            bars.addArrangedSubview(column)
        }

        var views: [UIView] = [
            DK.hstack([DK.label(DK.tr("Wykres zużycia", "Usage chart"), size: 16, weight: .bold), DK.spacer(),
                       DKBadge(kind.label, color: DK.blue, background: DK.blueSoft)]),
            periods, mode, bars
        ]
        if let index = selectedBar, index < values.count {
            let usage = "\(MetersFormat.number(values[index])) \(kind.unit)"
            let cost = MetersFormat.cost(values[index] * kind.unitPrice)
            views.append(MetersUI.box(DK.vstack([
                DK.label("\(months[index]) · \(showsCost ? cost : usage)", size: 13, weight: .bold, color: DK.blue),
                DK.label(showsCost ? "\(DK.tr("Zużycie", "Usage")): \(usage)" : "\(DK.tr("Koszt", "Cost")): \(cost)", size: 12, color: DK.text),
                DK.label(DK.tr("Kliknij słupek ponownie, aby ukryć.", "Tap the bar again to hide."), size: 11, color: DK.faint)
            ], spacing: 2), background: DK.blueSoft))
        } else {
            views.append(DK.label(DK.tr("Kliknij słupek, aby zobaczyć miesiąc, zużycie i koszt.", "Tap a bar to see the month, usage and cost."),
                                  size: 11, color: DK.faint, alignment: .center))
        }
        return DKCard(views, spacing: 12)
    }

    private func readingCard(_ reading: MetersReading) -> UIView {
        let approved = (reading.status == .approved)
        var lines: [UIView] = [
            DK.label("\(reading.date) · \(MetersFormat.number(reading.reading)) \(kind.unit)", size: 14, weight: .bold),
            MetersUI.richLine([
                (DK.tr("Zużycie w okresie: ", "Usage in period: "), false), ("\(MetersFormat.number(reading.usage)) \(kind.unit)", true),
                (" · \(DK.tr("Koszt", "Cost")): ", false), (MetersFormat.cost(reading.cost), true)
            ]),
            DK.label("\(DK.tr("Źródło", "Source")): \(reading.source.label)" + (reading.note.map { $0.isEmpty ? "" : " · \($0)" } ?? ""), size: 11, color: DK.faint)
        ]
        if reading.sentToManager {
            lines.append(DK.label(DK.tr("Wysłano do zarządcy", "Sent to the manager"), size: 11, weight: .bold, color: DK.green))
        }
        let badge = DKBadge(reading.status.label.uppercased(), color: approved ? DK.green : DK.amber, background: approved ? DK.greenSoft : DK.amberSoft)
        let edit = DKButton(title: DK.tr("Edytuj", "Edit"), symbol: "pencil", style: .soft(tint: DK.blue, background: DK.blueSoft), height: 40, fontSize: 12)
        edit.onTap = { [weak self] in self?.openForm(editing: reading, recognized: "") }
        let delete = DKButton(title: DK.tr("Usuń", "Delete"), symbol: "trash", style: .danger, height: 40, fontSize: 12)
        delete.onTap = { [weak self] in
            self?.confirm(title: DK.tr("Usunąć odczyt?", "Delete this reading?"), message: reading.date,
                          actionTitle: DK.tr("Usuń", "Delete"), destructive: true) {
                self?.readings.removeAll { $0.id == reading.id }
                self?.rebuild()
                self?.toast(DK.tr("Odczyt usunięty", "Reading deleted"))
            }
        }
        return DKCard([
            DK.hstack([DK.vstack(lines, spacing: 3), badge], spacing: 8, alignment: .top),
            DK.hstack([edit, delete], spacing: 8, distribution: .fillEqually)
        ], spacing: 12)
    }

    // MARK: Scanner (camera + on-device Vision OCR)

    private func openScanner() {
        let state = MetersScanState(previous: kindReadings.first?.reading, average: kind.average)
        let sheet = DKSheetViewController.present(from: self, title: DK.tr("Skaner licznika", "Meter scanner")) { [weak self] sheet in
            guard let self = self else { return [] }
            return self.scannerViews(state: state, sheet: sheet)
        }
        state.sheet = sheet
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            state.phase = .scanning
            state.scanner.start(previous: state.previous, average: state.average)
            sheet.rebuild()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    guard state.sheet != nil else { return }
                    if granted {
                        state.phase = .scanning
                        state.scanner.start(previous: state.previous, average: state.average)
                    } else {
                        state.phase = .denied
                    }
                    state.sheet?.rebuild()
                }
            }
        default:
            state.phase = .denied
            sheet.rebuild()
        }
    }

    private func scannerViews(state: MetersScanState, sheet: DKSheetViewController) -> [UIView] {
        let frame = UIView()
        frame.backgroundColor = DK.rgb(0x111827)
        frame.layer.cornerRadius = 20
        frame.clipsToBounds = true
        frame.translatesAutoresizingMaskIntoConstraints = false
        frame.heightAnchor.constraint(equalToConstant: 150).isActive = true

        let caption: String
        switch state.phase {
        case .starting, .scanning:
            let preview = state.scanner.previewView
            preview.translatesAutoresizingMaskIntoConstraints = false
            frame.addSubview(preview)
            // Guide the meter display into the middle band the OCR ranks highest.
            let guide = UIView()
            guide.layer.borderColor = UIColor.white.withAlphaComponent(0.85).cgColor
            guide.layer.borderWidth = 2
            guide.layer.cornerRadius = 12
            guide.isUserInteractionEnabled = false
            guide.translatesAutoresizingMaskIntoConstraints = false
            frame.addSubview(guide)
            let hintText = state.phase == .starting
                ? DK.tr("Włączanie aparatu…", "Starting the camera…")
                : DK.tr("Skieruj aparat na licznik", "Point the camera at the meter")
            let hint = DK.label(hintText, size: 13, weight: .bold, color: .white, lines: 1, alignment: .center)
            hint.adjustsFontSizeToFitWidth = true
            hint.minimumScaleFactor = 0.7
            hint.layer.shadowColor = UIColor.black.cgColor
            hint.layer.shadowOpacity = 0.6
            hint.layer.shadowRadius = 4
            hint.layer.shadowOffset = .zero
            hint.isUserInteractionEnabled = false
            hint.translatesAutoresizingMaskIntoConstraints = false
            frame.addSubview(hint)
            preview.accessibilityLabel = hintText
            NSLayoutConstraint.activate([
                preview.topAnchor.constraint(equalTo: frame.topAnchor),
                preview.bottomAnchor.constraint(equalTo: frame.bottomAnchor),
                preview.leadingAnchor.constraint(equalTo: frame.leadingAnchor),
                preview.trailingAnchor.constraint(equalTo: frame.trailingAnchor),
                guide.centerYAnchor.constraint(equalTo: frame.centerYAnchor),
                guide.leadingAnchor.constraint(equalTo: frame.leadingAnchor, constant: 16),
                guide.trailingAnchor.constraint(equalTo: frame.trailingAnchor, constant: -16),
                guide.heightAnchor.constraint(equalToConstant: 64),
                hint.centerXAnchor.constraint(equalTo: frame.centerXAnchor),
                hint.bottomAnchor.constraint(equalTo: frame.bottomAnchor, constant: -10),
                hint.leadingAnchor.constraint(greaterThanOrEqualTo: frame.leadingAnchor, constant: 12),
                hint.trailingAnchor.constraint(lessThanOrEqualTo: frame.trailingAnchor, constant: -12)
            ])
            caption = DK.tr("Ustaw wyświetlacz licznika w ramce i przytrzymaj telefon nieruchomo.",
                            "Align the meter display inside the frame and hold the phone still.")
        case .recognized, .denied, .unavailable:
            let text: String
            switch state.phase {
            case .recognized: text = "\(state.recognized) \(kind.unit)"
            case .denied: text = DK.tr("Brak dostępu do aparatu", "No camera access")
            default: text = DK.tr("Aparat niedostępny", "Camera unavailable")
            }
            let label = DK.label(text, size: state.phase == .recognized ? 26 : 13, weight: .bold, color: .white, alignment: .center)
            label.translatesAutoresizingMaskIntoConstraints = false
            frame.addSubview(label)
            NSLayoutConstraint.activate([
                label.centerXAnchor.constraint(equalTo: frame.centerXAnchor),
                label.centerYAnchor.constraint(equalTo: frame.centerYAnchor),
                label.leadingAnchor.constraint(greaterThanOrEqualTo: frame.leadingAnchor, constant: 12),
                label.trailingAnchor.constraint(lessThanOrEqualTo: frame.trailingAnchor, constant: -12)
            ])
            switch state.phase {
            case .recognized:
                caption = DK.tr("Sprawdź odczyt — możesz go poprawić w następnym kroku.",
                                "Check the reading — you can edit it in the next step.")
            case .denied:
                caption = DK.tr("Włącz aparat w Ustawieniach albo wpisz odczyt ręcznie.",
                                "Enable the camera in Settings or enter the reading manually.")
            default:
                caption = DK.tr("Aparat jest niedostępny na tym urządzeniu. Wpisz odczyt ręcznie.",
                                "The camera is not available on this device. Enter the reading manually.")
            }
        }

        var views: [UIView] = [
            frame,
            DK.label(caption, size: 11, color: DK.faint, alignment: .center)
        ]
        let manual = DKButton(title: DK.tr("Wpisz ręcznie", "Enter manually"), symbol: "keyboard", style: .outline)
        manual.onTap = { [weak self, weak sheet, weak state] in
            state?.scanner.stop()
            sheet?.dismiss(animated: true) { self?.openForm(editing: nil, recognized: "") }
        }
        switch state.phase {
        case .recognized:
            // Confirm/edit happens in the existing add-reading form: the value is
            // pre-filled and editable, and saving it unchanged marks it scanned.
            let use = DKButton(title: DK.tr("Użyj odczytu", "Use this reading"), symbol: "checkmark")
            let recognized = state.recognized
            use.onTap = { [weak self, weak sheet] in
                sheet?.dismiss(animated: true) { self?.openForm(editing: nil, recognized: recognized) }
            }
            let retry = MetersUI.softButton(DK.tr("Skanuj ponownie", "Scan again"), symbol: "arrow.clockwise")
            retry.onTap = { [weak state] in state?.restart() }
            views.append(contentsOf: [use, retry])
        case .denied:
            let settings = DKButton(title: DK.tr("Otwórz Ustawienia", "Open Settings"), symbol: "gearshape")
            settings.onTap = {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            views.append(contentsOf: [settings, manual])
        case .unavailable:
            let manualPrimary = DKButton(title: DK.tr("Wpisz ręcznie", "Enter manually"), symbol: "keyboard")
            manualPrimary.onTap = manual.onTap
            views.append(manualPrimary)
        case .starting, .scanning:
            views.append(manual)
        }
        return views
    }

    // MARK: Add / edit form

    private func openForm(editing: MetersReading?, recognized: String) {
        let draft = MetersFormDraft(
            editing: editing,
            readingText: editing.map { MetersFormat.plain($0.reading) } ?? recognized,
            dateIso: editing?.dateIso ?? MetersFormat.todayIso(),
            note: editing?.note ?? "",
            send: editing?.sentToManager ?? true,
            recognized: recognized
        )
        let title = editing == nil ? DK.tr("Nowy odczyt", "New reading") : DK.tr("Edytuj odczyt", "Edit reading")
        DKSheetViewController.present(from: self, title: title, large: true) { [weak self] sheet in
            guard let self = self else { return [] }
            let readingField = DKTextField(placeholder: "0", text: draft.readingText, keyboard: .decimalPad)
            readingField.onChange = { draft.readingText = $0 }
            let datePicker = UIDatePicker()
            datePicker.datePickerMode = .date
            datePicker.preferredDatePickerStyle = .compact
            datePicker.maximumDate = Date()
            datePicker.date = MetersFormat.date(iso: draft.dateIso) ?? Date()
            datePicker.addAction(UIAction { _ in draft.dateIso = MetersFormat.iso(datePicker.date) }, for: .valueChanged)
            let noteField = DKTextField(placeholder: DK.tr("Opcjonalnie", "Optional"), text: draft.note)
            noteField.onChange = { draft.note = $0 }
            let sendRow = DKSwitchRow(title: DK.tr("Wyślij do zarządcy", "Send to the manager"), isOn: draft.send)
            sendRow.onChange = { draft.send = $0 }
            let save = DKButton(title: DK.tr("Zapisz odczyt", "Save reading"), symbol: "checkmark")
            save.onTap = { [weak self] in
                guard let self = self else { return }
                if let error = self.save(draft) {
                    DKToast.show(error, in: sheet)
                } else {
                    sheet.dismiss(animated: true)
                }
            }
            return [
                DK.field(DK.tr("Typ licznika", "Meter type"), MetersUI.typeBox("\(self.kind.label) (\(self.kind.unit))", alignment: .left)),
                DK.field("\(DK.tr("Stan licznika", "Meter reading")) (\(self.kind.unit))", readingField),
                DK.field(DK.tr("Data odczytu", "Reading date"), DK.hstack([datePicker, DK.spacer()])),
                DK.field(DK.tr("Notatka", "Note"), noteField),
                sendRow,
                save
            ]
        }
    }

    /// Validates and stores the draft; returns an error message when it cannot be saved.
    private func save(_ draft: MetersFormDraft) -> String? {
        let text = draft.readingText.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces)
        guard let value = Double(text), value > 0 else {
            return DK.tr("Podaj poprawny stan licznika", "Enter a valid meter reading")
        }
        // Usage is counted against the latest earlier reading of the same meter.
        let previous = kindReadings.first { $0.id != draft.editing?.id && $0.dateIso <= draft.dateIso }
        if let previous = previous, value < previous.reading {
            return DK.tr("Stan nie może być niższy niż poprzedni odczyt", "The reading cannot be lower than the previous one")
        }
        let usage = previous.map { value - $0.reading } ?? 0
        let scanned = !draft.recognized.isEmpty && draft.recognized == draft.readingText
        let reading = MetersReading(
            id: draft.editing?.id ?? "m-new-\(nextId)",
            kind: kind,
            dateIso: draft.dateIso,
            reading: value,
            usage: usage,
            cost: usage * kind.unitPrice,
            source: draft.editing?.source ?? (scanned ? .scanner : .manual),
            status: draft.editing?.status ?? .pending,
            note: draft.note.isEmpty ? nil : draft.note,
            sentToManager: draft.send
        )
        if let editing = draft.editing, let index = readings.firstIndex(where: { $0.id == editing.id }) {
            readings[index] = reading
        } else {
            nextId += 1
            readings.append(reading)
        }
        rebuild()
        toast(draft.editing == nil ? DK.tr("Odczyt zapisany", "Reading saved") : DK.tr("Odczyt zaktualizowany", "Reading updated"))
        return nil
    }
}

// MARK: - Camera preview + Vision OCR

/// Preview surface whose layer is the capture preview layer. Reports when it
/// leaves the window so the scanner can stop if the sheet is dismissed; the
/// sheet's rebuild removes and re-adds it synchronously, which the scanner
/// distinguishes by re-checking on the next run loop turn.
private final class MetersCameraPreviewView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
    var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    var onRemovedFromWindow: (() -> Void)?
    var onMovedToWindow: (() -> Void)?

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil { onRemovedFromWindow?() } else { onMovedToWindow?() }
    }
}

/// Live back-camera capture feeding Vision text recognition on a serial queue.
/// A reading is reported only after the same value wins three OCR passes, so a
/// single misread frame never reaches the form. All frames stay on device.
private final class MetersCameraScanner: NSObject {

    let previewView = MetersCameraPreviewView()
    var onReading: ((String) -> Void)?
    var onFailure: (() -> Void)?

    private let session = AVCaptureSession()
    private let frameDelegate = MetersFrameDelegate()
    private let queue = DispatchQueue(label: "serviceapp.meter-scanner", qos: .userInitiated)
    private var device: AVCaptureDevice?
    private var configured = false
    private var previous: Double?
    private var average: Double = 0
    private var visionOrientation: CGImagePropertyOrientation = .right
    private var lastOCR = Date.distantPast
    private var recent: [String] = []
    private var errorObserver: NSObjectProtocol?
    private var orientationObserver: NSObjectProtocol?

    override init() {
        super.init()
        frameDelegate.scanner = self
        previewView.previewLayer.session = session
        previewView.previewLayer.videoGravity = .resizeAspectFill
        previewView.backgroundColor = DK.rgb(0x111827)
        previewView.onRemovedFromWindow = { [weak self] in
            DispatchQueue.main.async {
                guard let self = self, self.previewView.window == nil else { return }
                self.stop()
            }
        }
        previewView.onMovedToWindow = { [weak self] in self?.applyOrientation() }
        orientationObserver = NotificationCenter.default.addObserver(
            forName: UIDevice.orientationDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.applyOrientation()
        }
        let tap = UITapGestureRecognizer(target: self, action: #selector(focusTapped(_:)))
        previewView.addGestureRecognizer(tap)
        errorObserver = NotificationCenter.default.addObserver(
            forName: AVCaptureSession.runtimeErrorNotification, object: session, queue: .main
        ) { [weak self] _ in
            self?.onFailure?()
        }
    }

    deinit {
        if let errorObserver = errorObserver {
            NotificationCenter.default.removeObserver(errorObserver)
        }
        if let orientationObserver = orientationObserver {
            NotificationCenter.default.removeObserver(orientationObserver)
        }
        if session.isRunning { session.stopRunning() }
    }

    /// Starts (or resumes) capture. Safe to call repeatedly.
    func start(previous: Double?, average: Double) {
        self.previous = previous
        self.average = average
        applyOrientation()
        queue.async { [weak self] in
            guard let self = self else { return }
            self.recent = []
            if !self.configured {
                guard self.configure() else {
                    DispatchQueue.main.async { [weak self] in self?.onFailure?() }
                    return
                }
            }
            if !self.session.isRunning { self.session.startRunning() }
        }
    }

    func stop() {
        queue.async { [weak self] in
            guard let self = self else { return }
            self.recent = []
            if self.session.isRunning { self.session.stopRunning() }
        }
    }

    /// The app is portrait on iPhone; iPad may rotate, so derive both the
    /// preview connection orientation and the Vision image orientation from
    /// the interface orientation at start time.
    private func applyOrientation() {
        let interface = previewView.window?.windowScene?.interfaceOrientation ?? .portrait
        let capture: AVCaptureVideoOrientation
        switch interface {
        case .portraitUpsideDown:
            capture = .portraitUpsideDown
            visionOrientation = .left
        case .landscapeLeft:
            capture = .landscapeLeft
            visionOrientation = .down
        case .landscapeRight:
            capture = .landscapeRight
            visionOrientation = .up
        default:
            capture = .portrait
            visionOrientation = .right
        }
        if let connection = previewView.previewLayer.connection, connection.isVideoOrientationSupported {
            connection.videoOrientation = capture
        }
    }

    /// Runs on `queue`.
    private func configure() -> Bool {
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = session.canSetSessionPreset(.hd1280x720) ? .hd1280x720 : .high
        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: camera),
              session.canAddInput(input) else { return false }
        let output = AVCaptureVideoDataOutput()
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA)]
        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(frameDelegate, queue: queue)
        guard session.canAddOutput(output) else { return false }
        session.addInput(input)
        session.addOutput(output)
        device = camera
        if (try? camera.lockForConfiguration()) != nil {
            if camera.isFocusModeSupported(.continuousAutoFocus) { camera.focusMode = .continuousAutoFocus }
            if camera.isExposureModeSupported(.continuousAutoExposure) { camera.exposureMode = .continuousAutoExposure }
            if camera.isWhiteBalanceModeSupported(.continuousAutoWhiteBalance) { camera.whiteBalanceMode = .continuousAutoWhiteBalance }
            camera.unlockForConfiguration()
        }
        configured = true
        return true
    }

    @objc private func focusTapped(_ gesture: UITapGestureRecognizer) {
        guard let device = device else { return }
        let point = previewView.previewLayer.captureDevicePointConverted(fromLayerPoint: gesture.location(in: previewView))
        queue.async {
            guard (try? device.lockForConfiguration()) != nil else { return }
            if device.isFocusPointOfInterestSupported {
                device.focusPointOfInterest = point
                if device.isFocusModeSupported(.autoFocus) { device.focusMode = .autoFocus }
            }
            if device.isExposurePointOfInterestSupported {
                device.exposurePointOfInterest = point
                if device.isExposureModeSupported(.autoExpose) { device.exposureMode = .autoExpose }
            }
            device.unlockForConfiguration()
        }
    }

    /// Runs on `queue`, via `MetersFrameDelegate`.
    fileprivate func process(_ sampleBuffer: CMSampleBuffer) {
        let now = Date()
        guard now.timeIntervalSince(lastOCR) >= 0.45,
              let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        lastOCR = now
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["en-US"]
        request.customWords = ["kWh", "m³"]
        request.minimumTextHeight = 0.03
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: visionOrientation, options: [:])
        guard (try? handler.perform([request])) != nil else { return }
        let observations: [(text: String, confidence: Float, box: CGRect)] = (request.results ?? []).flatMap { observation in
            observation.topCandidates(2).map { (text: $0.string, confidence: $0.confidence, box: observation.boundingBox) }
        }
        let best = MetersOCR.bestCandidate(from: observations, previous: previous, average: average)
        recent.append(best?.text ?? "")
        if recent.count > 5 { recent.removeFirst() }
        guard let best = best, recent.filter({ $0 == best.text }).count >= 3 else { return }
        recent = []
        let text = best.text
        DispatchQueue.main.async { [weak self] in self?.onReading?(text) }
    }
}

/// Sample-buffer delegate kept separate from the scanner: the capture output
/// retains its delegate, so pointing it at the scanner (which owns the
/// session and output) would form a retain cycle and leak the session.
private final class MetersFrameDelegate: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    weak var scanner: MetersCameraScanner?

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        scanner?.process(sampleBuffer)
    }
}

/// Turns raw OCR strings into a plausible meter reading. Digital displays show
/// values like "001248", "1248.5" or "01842 kWh" next to serial numbers,
/// voltages and years, so candidates are scored by digit count, size and
/// position in the frame, an adjacent unit, and closeness to the previous
/// reading of the same meter. Nothing is rejected outright for being below
/// the previous reading (meter replacement, first scan) — the confirm/edit
/// form and the existing save validation remain the final check.
private enum MetersOCR {

    struct Candidate {
        let text: String
        let value: Double
        let score: Double
    }

    static func bestCandidate(from observations: [(text: String, confidence: Float, box: CGRect)],
                              previous: Double?, average: Double) -> Candidate? {
        var best: Candidate?
        for observation in observations {
            for parsed in values(in: observation.text) {
                let candidateScore = score(parsed, observation: observation, previous: previous, average: average)
                if candidateScore >= 2.5, candidateScore > (best?.score ?? -Double.infinity) {
                    best = Candidate(text: parsed.text, value: parsed.value, score: candidateScore)
                }
            }
        }
        return best
    }

    private struct Parsed {
        let text: String
        let value: Double
        let digits: Int
        let hasFraction: Bool
    }

    private static func score(_ parsed: Parsed,
                              observation: (text: String, confidence: Float, box: CGRect),
                              previous: Double?, average: Double) -> Double {
        var score = Double(observation.confidence) * 2
        switch parsed.digits {
        case 4...6: score += 2
        case 3, 7: score += 1
        default: break
        }
        // The display the user aligned in the guide band is large and central.
        score += min(Double(observation.box.height) * 10, 2)
        score += 1 - min(abs(Double(observation.box.midY) - 0.5) * 2, 1)
        score += 0.5 * (1 - min(abs(Double(observation.box.midX) - 0.5) * 2, 1))
        let raw = observation.text.lowercased()
        if raw.contains("kwh") || raw.contains("m³") || raw.contains("m3") { score += 1.5 }
        if ["hz", "volt", "serial", "model", "type", "typ", "nr", "no."].contains(where: { raw.contains($0) }) {
            score -= 3
        }
        if !parsed.hasFraction, (2010...2035).contains(Int(parsed.value)) { score -= 2 }
        if let previous = previous {
            if parsed.value >= previous, parsed.value <= previous + max(average * 6, 20) {
                score += 4
            } else if parsed.value >= previous {
                score += 0.5
            } else {
                score -= 2.5
            }
        }
        return score
    }

    /// All numeric interpretations of the digit groups in one OCR string.
    /// "1.248" yields both 1248 (grouping) and 1.248 (decimal); scoring
    /// against the previous reading picks the plausible one.
    private static func values(in raw: String) -> [Parsed] {
        // Seven-segment displays are often read with O for 0 and l/I for 1.
        var cleaned = raw
        if cleaned.contains(where: { $0.isNumber }) {
            cleaned = cleaned
                .replacingOccurrences(of: "O", with: "0")
                .replacingOccurrences(of: "o", with: "0")
                .replacingOccurrences(of: "l", with: "1")
                .replacingOccurrences(of: "I", with: "1")
                .replacingOccurrences(of: "|", with: "1")
        }
        guard let regex = try? NSRegularExpression(pattern: "[0-9][0-9 .,]*[0-9]|[0-9]") else { return [] }
        let range = NSRange(cleaned.startIndex..., in: cleaned)
        var results: [Parsed] = []
        for match in regex.matches(in: cleaned, range: range) {
            guard let matchRange = Range(match.range, in: cleaned) else { continue }
            let group = String(cleaned[matchRange]).trimmingCharacters(in: CharacterSet(charactersIn: " .,"))
            for variant in variants(of: group) {
                for parsed in parse(variant) where !results.contains(where: { $0.text == parsed.text }) {
                    results.append(parsed)
                }
            }
        }
        return results
    }

    private static func variants(of group: String) -> [String] {
        guard group.contains(" ") else { return [group] }
        var variants = [group.replacingOccurrences(of: " ", with: "")]
        // "1248 5": the separated tail is often the decimal part (red digits).
        let parts = group.split(separator: " ").map(String.init)
        if parts.count == 2, parts[0].count >= 3, (1...3).contains(parts[1].count),
           parts.allSatisfy({ $0.allSatisfy { $0.isNumber } }) {
            variants.append(parts[0] + "." + parts[1])
        }
        return variants
    }

    private static func parse(_ variant: String) -> [Parsed] {
        let digits = variant.filter { $0.isNumber }.count
        guard digits >= 2 else { return [] }
        let hasDot = variant.contains(".")
        let hasComma = variant.contains(",")
        var normalized: [String] = []
        if hasDot && hasComma {
            // The last separator is the decimal one, the other groups thousands.
            let decimal: Character = variant.lastIndex(of: ".")! > variant.lastIndex(of: ",")! ? "." : ","
            let grouping: Character = decimal == "." ? "," : "."
            normalized = [variant.replacingOccurrences(of: String(grouping), with: "")
                .replacingOccurrences(of: String(decimal), with: ".")]
        } else if hasDot || hasComma {
            let separator: Character = hasDot ? "." : ","
            let parts = variant.split(separator: separator, omittingEmptySubsequences: false).map(String.init)
            if parts.count > 2 {
                // Repeated separators only make sense as thousands grouping;
                // anything else (e.g. a date) is not a reading.
                guard parts.dropFirst().allSatisfy({ $0.count == 3 }) else { return [] }
                normalized = [parts.joined()]
            } else if parts.count == 2 {
                let (whole, fraction) = (parts[0], parts[1])
                guard !whole.isEmpty, (1...3).contains(fraction.count) else { return [] }
                normalized = [whole + "." + fraction]
                if fraction.count == 3, whole.count <= 2, whole != "0" {
                    normalized.append(whole + fraction)
                }
            }
        } else {
            normalized = [variant]
        }
        var parsed: [Parsed] = []
        for text in normalized {
            let wholeDigits = text.split(separator: ".").first?.count ?? 0
            guard wholeDigits <= 8, let value = Double(text), value > 0, value <= 99_999_999 else { continue }
            parsed.append(Parsed(text: plainText(value), value: value, digits: digits,
                                 hasFraction: text.contains(".") && value != value.rounded()))
        }
        return parsed
    }

    private static func plainText(_ value: Double) -> String {
        if value == value.rounded(), abs(value) < 1e15 { return String(Int(value)) }
        return String(value)
    }
}

/// One tappable chart column (value, bar, month).
private final class MetersBarControl: UIControl {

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
