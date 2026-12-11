//
//  MetersViewController.swift
//  ServiceApp — "Liczniki": utility meters (water / electricity / gas).
//

import UIKit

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

/// State of one scanner sheet presentation.
private final class MetersScanState {
    var recognized: String
    var dateIso: String
    var isRecognized = false

    init(recognized: String, dateIso: String) {
        self.recognized = recognized
        self.dateIso = dateIso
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

    // MARK: Scanner (simulated — no camera access)

    private func openScanner() {
        let last = kindReadings.first?.reading ?? 0
        let state = MetersScanState(recognized: MetersFormat.plain(last + kind.average), dateIso: MetersFormat.todayIso())
        DKSheetViewController.present(from: self, title: DK.tr("Skaner licznika", "Meter scanner")) { [weak self] sheet in
            guard let self = self else { return [] }
            let frame = UIView()
            frame.backgroundColor = DK.rgb(0x111827)
            frame.layer.cornerRadius = 20
            frame.translatesAutoresizingMaskIntoConstraints = false
            frame.heightAnchor.constraint(equalToConstant: 150).isActive = true
            let hint = DK.label(state.isRecognized ? "\(state.recognized) \(self.kind.unit)" : DK.tr("Skieruj aparat na licznik", "Point the camera at the meter"),
                                size: state.isRecognized ? 26 : 13, weight: .bold, color: .white, alignment: .center)
            hint.translatesAutoresizingMaskIntoConstraints = false
            frame.addSubview(hint)
            NSLayoutConstraint.activate([
                hint.centerXAnchor.constraint(equalTo: frame.centerXAnchor),
                hint.centerYAnchor.constraint(equalTo: frame.centerYAnchor),
                hint.leadingAnchor.constraint(greaterThanOrEqualTo: frame.leadingAnchor, constant: 12)
            ])
            var views: [UIView] = [
                frame,
                DK.label(DK.tr("Podgląd demonstracyjny — aparat nie jest używany.", "Demo preview — the camera is not used."), size: 11, color: DK.faint, alignment: .center)
            ]
            if state.isRecognized {
                let save = DKButton(title: DK.tr("Użyj odczytu", "Use this reading"), symbol: "checkmark")
                save.onTap = { [weak self] in
                    sheet.dismiss(animated: true) { self?.openForm(editing: nil, recognized: state.recognized) }
                }
                let retry = MetersUI.softButton(DK.tr("Skanuj ponownie", "Scan again"), symbol: "arrow.clockwise")
                retry.onTap = { state.isRecognized = false; sheet.rebuild() }
                views.append(contentsOf: [save, retry])
            } else {
                let scan = DKButton(title: DK.tr("Skanuj", "Scan"), symbol: "viewfinder")
                scan.onTap = { state.isRecognized = true; sheet.rebuild() }
                views.append(scan)
            }
            return views
        }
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
