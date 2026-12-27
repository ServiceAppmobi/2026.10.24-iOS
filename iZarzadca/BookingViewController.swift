//
//  BookingViewController.swift
//  ServiceApp — "Pool" and "Gym" facility booking (one screen, two kinds).
//
//  Schedule tab: month calendar + time slots of the selected day.
//  Bookings tab: the resident's bookings with cancel. Data is in-memory sample data.
//

import UIKit

// MARK: - Model

private struct BookingDay: Hashable {
    var year: Int
    var month: Int
    var day: Int
}

private struct BookingSlot {
    let hour: Int
    let activity: String
}

private struct BookingEntry {
    let id = UUID()
    let day: BookingDay
    let hour: Int
    let activity: String
    let repeats: Bool
    /// 0 = Monday … 6 = Sunday
    let weekdays: [Int]
    /// Index in the day's schedule; nil when the time lies outside the schedule.
    let slotIndex: Int?
}

/// State of the booking sheet; a class so the sheet builder and its controls share one instance.
private final class BookingForm {
    enum Dropdown {
        case time, activity
    }

    var day: BookingDay
    var hour: Int
    var activity: String
    let originSlot: Int?
    var repeats = false
    var weekdays: Set<Int> = [0]
    var openDropdown: Dropdown?
    var error: String?
    var confirmed: BookingEntry?

    init(day: BookingDay, hour: Int, activity: String, originSlot: Int?) {
        self.day = day
        self.hour = hour
        self.activity = activity
        self.originSlot = originSlot
    }
}

// MARK: - Dates

private enum BookingDates {

    static let locale = Locale(identifier: DK.isPolish ? "pl_PL" : "en_US")

    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        calendar.firstWeekday = DK.isPolish ? 2 : 1
        return calendar
    }()

    private static let prettyFormatter = formatter("d MMMM yyyy")
    private static let monthFormatter = formatter("LLLL yyyy")

    private static func formatter(_ format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = locale
        formatter.dateFormat = format
        return formatter
    }

    /// Noon, so the day never shifts around daylight-saving changes.
    static func date(_ day: BookingDay) -> Date {
        calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: 12)) ?? Date()
    }

    static func day(_ date: Date) -> BookingDay {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return BookingDay(year: parts.year ?? 2023, month: parts.month ?? 1, day: parts.day ?? 1)
    }

    static func pretty(_ day: BookingDay) -> String {
        prettyFormatter.string(from: date(day))
    }

    static func monthTitle(year: Int, month: Int) -> String {
        capitalized(monthFormatter.string(from: date(BookingDay(year: year, month: month, day: 1))))
    }

    static func daysInMonth(year: Int, month: Int) -> Int {
        calendar.range(of: .day, in: .month, for: date(BookingDay(year: year, month: month, day: 1)))?.count ?? 30
    }

    /// Empty cells before the 1st, counted from the locale's first weekday.
    static func leadingBlanks(year: Int, month: Int) -> Int {
        let weekday = calendar.component(.weekday, from: date(BookingDay(year: year, month: month, day: 1)))
        return (weekday - calendar.firstWeekday + 7) % 7
    }

    /// One-letter weekday headers, starting at the locale's first weekday.
    static let weekdayHeaders: [String] = {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        return (0..<7).map { symbols[($0 + calendar.firstWeekday - 1) % 7] }
    }()

    /// Short weekday names, Monday first ("Mon"… / "Pon"…).
    static let weekdayNames: [String] = {
        let symbols = calendar.shortStandaloneWeekdaySymbols
        return (0..<7).map { capitalized(symbols[($0 + 1) % 7].trimmingCharacters(in: CharacterSet(charactersIn: "."))) }
    }()

    static func weekdayList(_ weekdays: [Int]) -> String {
        weekdays.sorted().map { weekdayNames[$0] }.joined(separator: ", ")
    }

    static func timeRange(_ hour: Int) -> String {
        func twelveHour(_ value: Int) -> String {
            "\(value % 12 == 0 ? 12 : value % 12) \(value % 24 < 12 ? "AM" : "PM")"
        }
        return DK.isEnglish ? "\(twelveHour(hour)) - \(twelveHour(hour + 1))" : "\(hour):00–\(hour + 1):00"
    }

    private static func capitalized(_ text: String) -> String {
        text.prefix(1).uppercased() + text.dropFirst()
    }
}

// MARK: - Small views

/// Tappable container for custom content (day cells, dropdown rows, weekday chips).
private final class BookingTapView: UIControl {

    var onTap: (() -> Void)?

    init(_ content: UIView, insets: UIEdgeInsets = .zero, centered: Bool = false, onTap: (() -> Void)? = nil) {
        self.onTap = onTap
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        content.isUserInteractionEnabled = false
        content.translatesAutoresizingMaskIntoConstraints = false
        addSubview(content)
        if centered {
            NSLayoutConstraint.activate([
                content.centerXAnchor.constraint(equalTo: centerXAnchor),
                content.centerYAnchor.constraint(equalTo: centerYAnchor),
                content.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 2),
                content.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -2)
            ])
        } else {
            NSLayoutConstraint.activate([
                content.topAnchor.constraint(equalTo: topAnchor, constant: insets.top),
                content.leadingAnchor.constraint(equalTo: leadingAnchor, constant: insets.left),
                content.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -insets.right),
                content.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -insets.bottom)
            ])
        }
        isAccessibilityElement = true
        accessibilityTraits = .button
        addTarget(self, action: #selector(tapped), for: .touchUpInside)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.6 : 1 }
    }

    @objc private func tapped() {
        onTap?()
    }
}

private enum BookingUI {

    /// Pins `view` to the edges of `host`, behind its other subviews.
    static func addBackground(_ view: UIView, to host: UIView) {
        view.isUserInteractionEnabled = false
        view.translatesAutoresizingMaskIntoConstraints = false
        host.insertSubview(view, at: 0)
        NSLayoutConstraint.activate([
            view.topAnchor.constraint(equalTo: host.topAnchor),
            view.bottomAnchor.constraint(equalTo: host.bottomAnchor),
            view.leadingAnchor.constraint(equalTo: host.leadingAnchor),
            view.trailingAnchor.constraint(equalTo: host.trailingAnchor)
        ])
    }

    /// Content-hugging 36pt pill ("Book", "Full").
    static func pill(_ title: String, symbol: String? = nil, style: DKButton.Style = .primary) -> DKButton {
        let button = DKButton(title: title, symbol: symbol, style: style, height: 36, fontSize: 12)
        let textWidth = (title as NSString).size(withAttributes: [.font: DK.font(12, .bold)]).width
        button.widthAnchor.constraint(equalToConstant: ceil(textWidth) + (symbol == nil ? 32 : 52)).isActive = true
        // The kit rounds buttons to 16pt at most; clip to get a full pill, gradient included.
        button.layer.cornerRadius = 18
        button.clipsToBounds = true
        return button
    }

    /// White 16pt-rounded outline, as used by the inputs of the sheet.
    static func outline(_ view: UIView, cornerRadius: CGFloat = 16) {
        view.backgroundColor = .white
        view.layer.cornerRadius = cornerRadius
        view.layer.borderWidth = 1
        view.layer.borderColor = DK.line.cgColor
    }

    /// Stack views miscount repeated identical `isHidden` writes, so only real changes are applied.
    static func setHidden(_ view: UIView?, _ hidden: Bool) {
        guard let view = view, view.isHidden != hidden else { return }
        view.isHidden = hidden
    }

    static func fixHeight(_ view: UIView, _ height: CGFloat) {
        view.translatesAutoresizingMaskIntoConstraints = false
        view.heightAnchor.constraint(equalToConstant: height).isActive = true
    }
}

// MARK: - Screen

final class BookingViewController: DKScreenViewController {

    enum Kind {
        case pool, gym, evCharger, spaSauna, courtsFields, guestParking, communityHall, grillGarden, coworking, workRoom
    }

    private enum SlotMatch {
        case slot(Int)
        case offSchedule
        case unavailable(String)
    }

    private let kind: Kind
    private let activities: [String]
    private let slots: [BookingSlot]
    /// Times offered by the sheet; the last two lie outside the day's schedule, as in the prototype.
    private let sheetHours = [9, 10, 11, 12, 13]

    private var activeTab = 0
    // Sample starting point of the prototype (June 2023, the 12th selected).
    private var month = (year: 2023, month: 6)
    private var selectedDay = BookingDay(year: 2023, month: 6, day: 12)
    private var bookings: [BookingEntry] = []

    private let tabs = DKPillTabs(titles: [DK.tr("Grafik", "Schedule"), DK.tr("Rezerwacje", "Bookings")])

    init(kind: Kind) {
        self.kind = kind
        switch kind {
        case .pool:
            activities = [
                DK.tr("Pływanie torowe", "Lap Swimming"),
                DK.tr("Aqua aerobik", "Aqua Aerobics"),
                DK.tr("Pływanie rodzinne", "Family Swim")
            ]
        case .gym:
            activities = [
                DK.tr("Joga", "Yoga"),
                DK.tr("CrossFit", "CrossFit"),
                DK.tr("Pilates", "Pilates"),
                DK.tr("Spinning", "Spinning")
            ]
        case .evCharger:
            activities = [DK.tr("Ładowanie standardowe", "Standard charging"), DK.tr("Ładowanie szybkie", "Fast charging"), DK.tr("Ładowanie nocne", "Overnight charging")]
        case .spaSauna:
            activities = [DK.tr("Sesja spa", "Spa session"), DK.tr("Sauna", "Sauna"), DK.tr("Pakiet spa i sauna", "Spa and sauna package")]
        case .courtsFields:
            activities = [DK.tr("Tenis", "Tennis"), DK.tr("Koszykówka", "Basketball"), DK.tr("Piłka nożna", "Football")]
        case .guestParking:
            activities = [DK.tr("Miejsce standardowe", "Standard space"), DK.tr("Miejsce dla gościa", "Visitor space"), DK.tr("Miejsce długoterminowe", "Extended stay")]
        case .communityHall:
            activities = [DK.tr("Spotkanie", "Meeting"), DK.tr("Uroczystość", "Private event"), DK.tr("Wydarzenie wspólnoty", "Community event")]
        case .grillGarden:
            activities = [DK.tr("Stanowisko grillowe", "Grill station"), DK.tr("Stół ogrodowy", "Garden table"), DK.tr("Strefa piknikowa", "Picnic area")]
        case .coworking:
            activities = [DK.tr("Hot desk", "Hot desk"), DK.tr("Biurko stałe", "Dedicated desk"), DK.tr("Sala spotkań", "Meeting room")]
        case .workRoom:
            activities = [DK.tr("Pokój do pracy", "Work room"), DK.tr("Sala spotkań", "Meeting room"), DK.tr("Cicha praca", "Quiet work")]
        }
        let names = activities
        slots = zip([9, 10, 11, 11, 11], [0, 1, 2, 0, 1]).map { BookingSlot(hour: $0, activity: names[$1]) }
        super.init(nibName: nil, bundle: nil)
        title = facilityName
    }

    private var facilityName: String {
        switch kind {
        case .pool: return DK.tr("Basen", "Pool")
        case .gym: return DK.tr("Siłownia", "Gym")
        case .evCharger: return DK.tr("Ładowarka EV", "EV Charger")
        case .spaSauna: return DK.tr("Spa i sauna", "Spa & Sauna")
        case .courtsFields: return DK.tr("Boiska i korty", "Courts & Fields")
        case .guestParking: return DK.tr("Parking dla gości", "Guest Parking")
        case .communityHall: return DK.tr("Sala wspólna", "Community Hall")
        case .grillGarden: return DK.tr("Grill i ogród", "Grill & Garden")
        case .coworking: return DK.tr("Przestrzeń coworkingowa", "Coworking")
        case .workRoom: return DK.tr("Pokój do pracy", "Work Room")
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        tabs.onChange = { [weak self] index in self?.showTab(index) }
        setPinnedTop(tabs)
    }

    override func buildContent() -> [UIView] {
        activeTab == 0 ? scheduleViews() : myBookingsViews()
    }

    private func showTab(_ index: Int) {
        activeTab = index
        tabs.select(index)
        rebuild()
        scrollView.setContentOffset(CGPoint(x: 0, y: -scrollView.adjustedContentInset.top), animated: false)
    }

    // MARK: Schedule tab

    private func scheduleViews() -> [UIView] {
        let heading = DK.sectionTitle(
            DK.tr("Grafik", "Schedule") + " · " + facilityName,
            subtitle: DK.tr("Wybierz dzień, a potem zarezerwuj termin.", "Tap a day, then book a slot.")
        )
        let book = BookingUI.pill(DK.tr("Rezerwuj", "Book"), symbol: "plus")
        book.onTap = { [weak self] in self?.presentBookingSheet() }

        let calendar = calendarCard()
        let slotsTitle = DK.label(DK.tr("Terminy", "Slots") + " · " + BookingDates.pretty(selectedDay), size: 16, weight: .bold)
        let stack = DK.vstack([DK.hstack([heading, book], spacing: 12), calendar, slotsTitle] + slotViews(), spacing: 12)
        stack.setCustomSpacing(16, after: calendar)
        return [stack]
    }

    private func calendarCard() -> UIView {
        let previous = monthButton("chevron.left", label: DK.tr("Poprzedni miesiąc", "Previous month")) { [weak self] in
            self?.shiftMonth(-1)
        }
        let next = monthButton("chevron.right", label: DK.tr("Następny miesiąc", "Next month")) { [weak self] in
            self?.shiftMonth(1)
        }
        let title = DK.label(BookingDates.monthTitle(year: month.year, month: month.month), size: 15, weight: .bold, lines: 1, alignment: .center)
        let header = DK.hstack([previous, title, next], spacing: 8)

        let weekdayLabels: [UIView] = BookingDates.weekdayHeaders.map {
            DK.label($0, size: 11, weight: .bold, color: DK.faint, lines: 1, alignment: .center)
        }
        let weekdays = DK.hstack(weekdayLabels, spacing: 4, distribution: .fillEqually)
        weekdays.isAccessibilityElement = false
        weekdays.accessibilityElementsHidden = true

        var cells: [UIView] = (0..<BookingDates.leadingBlanks(year: month.year, month: month.month)).map { _ in UIView() }
        for number in 1...BookingDates.daysInMonth(year: month.year, month: month.month) {
            cells.append(dayCell(BookingDay(year: month.year, month: month.month, day: number)))
        }
        while cells.count % 7 != 0 {
            cells.append(UIView())
        }
        let rows: [UIView] = stride(from: 0, to: cells.count, by: 7).map {
            DK.hstack(Array(cells[$0..<$0 + 7]), spacing: 4, alignment: .fill, distribution: .fillEqually)
        }
        let grid = DK.vstack(rows, spacing: 4)

        let footer = UILabel()
        footer.numberOfLines = 0
        footer.textAlignment = .center
        let footerText = NSMutableAttributedString(
            string: DK.tr("Wybrano: ", "Selected: "),
            attributes: [.font: DK.font(11), .foregroundColor: DK.muted]
        )
        footerText.append(NSAttributedString(
            string: BookingDates.pretty(selectedDay),
            attributes: [.font: DK.font(11, .bold), .foregroundColor: DK.ink]
        ))
        footerText.append(NSAttributedString(
            string: DK.tr(" · Kropka = rezerwacja", " · Dot = booking"),
            attributes: [.font: DK.font(11), .foregroundColor: DK.muted]
        ))
        footer.attributedText = footerText

        let card = DKCard(padding: 16, spacing: 0)
        card.add(header, weekdays, grid, footer)
        card.stack.setCustomSpacing(14, after: header)
        card.stack.setCustomSpacing(6, after: weekdays)
        card.stack.setCustomSpacing(10, after: grid)
        return card
    }

    private func monthButton(_ symbol: String, label: String, action: @escaping () -> Void) -> UIButton {
        let button = UIButton(type: .system, primaryAction: UIAction { _ in action() })
        button.setImage(DK.symbol(symbol, size: 14, weight: .semibold), for: .normal)
        button.tintColor = DK.ink
        button.backgroundColor = DK.soft
        button.layer.cornerRadius = 17
        button.accessibilityLabel = label
        button.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(equalToConstant: 34),
            button.heightAnchor.constraint(equalToConstant: 34)
        ])
        return button
    }

    private func dayCell(_ day: BookingDay) -> UIView {
        let isSelected = (day == selectedDay)
        let hasBooking = bookings.contains { $0.day == day }

        var items: [UIView] = [
            DK.label("\(day.day)", size: 13, weight: .bold, color: isSelected ? .white : DK.ink, lines: 1, alignment: .center)
        ]
        if hasBooking {
            let dot = UIView()
            dot.backgroundColor = isSelected ? .white : DK.blue
            dot.layer.cornerRadius = 3
            dot.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                dot.widthAnchor.constraint(equalToConstant: 6),
                dot.heightAnchor.constraint(equalToConstant: 6)
            ])
            items.append(dot)
        }

        let cell = BookingTapView(DK.vstack(items, spacing: 1, alignment: .center), centered: true) { [weak self] in
            guard let self = self, self.selectedDay != day else { return }
            self.selectedDay = day
            self.rebuild()
        }
        cell.heightAnchor.constraint(equalToConstant: 40).isActive = true
        if isSelected {
            BookingUI.addBackground(DKGradientView(cornerRadius: 20), to: cell)
            cell.layer.shadowColor = DK.blueGlow.cgColor
            cell.layer.shadowOpacity = 1
            cell.layer.shadowRadius = 5
            cell.layer.shadowOffset = CGSize(width: 0, height: 3)
        }
        cell.accessibilityLabel = BookingDates.pretty(day) + (hasBooking ? ", " + DK.tr("rezerwacja", "booking") : "")
        cell.accessibilityTraits = isSelected ? [.button, .selected] : .button
        return cell
    }

    private func shiftMonth(_ delta: Int) {
        var year = month.year
        var number = month.month + delta
        if number < 1 {
            number = 12
            year -= 1
        } else if number > 12 {
            number = 1
            year += 1
        }
        month = (year: year, month: number)
        rebuild()
    }

    // MARK: Slots

    /// Sample availability rule of the prototype: one slot of the day is sold out.
    private func isFull(_ index: Int, on day: BookingDay) -> Bool {
        (day.day + index) % 5 == 2
    }

    private func booking(inSlot index: Int, on day: BookingDay) -> BookingEntry? {
        bookings.first { $0.day == day && $0.slotIndex == index }
    }

    private func slotViews() -> [UIView] {
        let day = selectedDay
        var views: [UIView] = slots.enumerated().map { index, slot in
            if let entry = booking(inSlot: index, on: day) {
                return bookedCard(entry)
            }
            return slotCard(index: index, slot: slot, isFull: isFull(index, on: day))
        }
        // Bookings made for a time outside the schedule still show up on their day.
        let extras = bookings.filter { $0.day == day && $0.slotIndex == nil }.sorted { $0.hour < $1.hour }
        views += extras.map { bookedCard($0) }
        return views
    }

    private func slotCard(index: Int, slot: BookingSlot, isFull: Bool) -> UIView {
        let texts = DK.vstack([
            DK.label(BookingDates.timeRange(slot.hour), size: 14, weight: .bold),
            DK.label(slot.activity, size: 12, color: DK.muted)
        ], spacing: 2)

        let trailing: DKButton
        if isFull {
            trailing = BookingUI.pill(DK.tr("Brak miejsc", "Full"), style: .soft(tint: DK.faint, background: DK.tile))
            trailing.isUserInteractionEnabled = false
            trailing.accessibilityTraits = [.staticText, .notEnabled]
        } else {
            trailing = BookingUI.pill(DK.tr("Rezerwuj", "Book"))
            trailing.accessibilityLabel = DK.tr("Rezerwuj", "Book") + ", " + BookingDates.timeRange(slot.hour) + ", " + slot.activity
            trailing.onTap = { [weak self] in self?.presentBookingSheet(slotIndex: index) }
        }
        return DKCard([DK.hstack([texts, trailing], spacing: 12)])
    }

    private func bookedCard(_ entry: BookingEntry) -> UIView {
        let card = DKCard(padding: 16, spacing: 0, background: DK.blue)
        card.layer.borderWidth = 0
        BookingUI.addBackground(DKGradientView(cornerRadius: 22), to: card)

        let head = DK.hstack([
            DK.label(BookingDates.timeRange(entry.hour), size: 14, weight: .bold, color: .white),
            DKBadge(DK.tr("Zarezerwowano", "Booked").uppercased(), color: DK.blue, background: .white)
        ], spacing: 8)
        let activity = DK.label(entry.activity, size: 13, weight: .semibold, color: UIColor.white.withAlphaComponent(0.9))
        var captionText = DK.tr("Twoja rezerwacja", "Your booking") + " · " + BookingDates.pretty(entry.day)
        if entry.repeats {
            captionText += " · " + DK.tr("Co tydzień:", "Repeats") + " " + BookingDates.weekdayList(entry.weekdays)
        }
        let caption = DK.label(captionText, size: 11, color: UIColor.white.withAlphaComponent(0.8))

        let cancel = DKButton(title: DK.tr("Anuluj", "Cancel"), style: .soft(tint: DK.blue, background: .white), height: 40, fontSize: 12)
        cancel.onTap = { [weak self, weak card] in self?.askToCancel(entry, card: card) }
        let mine = DKButton(title: DK.tr("Moje rezerwacje", "My Bookings"),
                            style: .soft(tint: .white, background: UIColor.white.withAlphaComponent(0.2)), height: 40, fontSize: 12)
        mine.onTap = { [weak self] in self?.showTab(1) }
        [cancel, mine].forEach { $0.layer.cornerRadius = 12 }
        let buttons = DK.hstack([cancel, mine], spacing: 8, distribution: .fillEqually)

        card.add(head, activity, caption, buttons)
        card.stack.setCustomSpacing(4, after: head)
        card.stack.setCustomSpacing(2, after: activity)
        card.stack.setCustomSpacing(12, after: caption)
        return card
    }

    // MARK: My bookings tab

    private func myBookingsViews() -> [UIView] {
        let count = bookings.count
        let polishWord: String
        if count == 1 {
            polishWord = "rezerwacja"
        } else if (2...4).contains(count % 10) && !(12...14).contains(count % 100) {
            polishWord = "rezerwacje"
        } else {
            polishWord = "rezerwacji"
        }
        let subtitle: String
        switch kind {
        case .pool:
            subtitle = DK.isPolish || DK.isEnglish
                ? DK.tr("\(count) \(polishWord) basenu · Anulowanie zwalnia termin",
                        "\(count) pool booking\(count == 1 ? "" : "s") · Cancel frees the slot")
                : DK.trf("Rezerwacje basenu: %1$@ · Anulowanie zwalnia termin", "Pool bookings: %1$@ · Cancel frees the slot", "\(count)")
        case .gym:
            subtitle = DK.isPolish || DK.isEnglish
                ? DK.tr("\(count) \(polishWord) siłowni · Anulowanie zwalnia termin",
                        "\(count) gym booking\(count == 1 ? "" : "s") · Cancel frees the slot")
                : DK.trf("Rezerwacje siłowni: %1$@ · Anulowanie zwalnia termin", "Gym bookings: %1$@ · Cancel frees the slot", "\(count)")
        case .evCharger, .spaSauna, .courtsFields, .guestParking, .communityHall, .grillGarden, .coworking, .workRoom:
            subtitle = DK.trf("Rezerwacje: %1$@ · Anulowanie zwalnia termin",
                              "Bookings: %1$@ · Cancel frees the slot", "\(count)")
        }
        var views: [UIView] = [DK.sectionTitle(DK.tr("Moje rezerwacje", "My Bookings"), subtitle: subtitle)]
        if bookings.isEmpty {
            views.append(DKEmptyState(
                symbol: "calendar",
                title: DK.tr("Brak rezerwacji", "No bookings yet"),
                subtitle: DK.tr("Wybierz termin w Grafiku i stuknij Rezerwuj.", "Pick a slot in Schedule and tap Book.")
            ))
        } else {
            views += bookings.map { myBookingCard($0) }
        }
        return views
    }

    private func myBookingCard(_ entry: BookingEntry) -> UIView {
        var lines: [UIView] = [
            DK.label(entry.activity, size: 14, weight: .bold),
            DK.label(BookingDates.pretty(entry.day) + " · " + BookingDates.timeRange(entry.hour), size: 12, color: DK.muted)
        ]
        if entry.repeats {
            lines.append(DK.label(
                DK.tr("Powtarzane co tydzień", "Repeat every week") + " · " + BookingDates.weekdayList(entry.weekdays),
                size: 11, weight: .semibold, color: DK.blue
            ))
        }
        let head = DK.hstack([DK.vstack(lines, spacing: 2), DKBadge(DK.tr("Zarezerwowano", "Booked").uppercased())], spacing: 8, alignment: .top)

        let cancel = DKButton(title: DK.tr("Anuluj", "Cancel"), style: .danger, height: 40, fontSize: 12)
        cancel.layer.cornerRadius = 12
        cancel.accessibilityLabel = DK.tr("Anuluj rezerwację", "Cancel booking") + ": " + entry.activity
        let card = DKCard([head, cancel], padding: 16, spacing: 12)
        cancel.onTap = { [weak self, weak card] in self?.askToCancel(entry, card: card) }
        return card
    }

    // MARK: Cancelling

    private func askToCancel(_ entry: BookingEntry, card: UIView?) {
        let details = [entry.activity, BookingDates.pretty(entry.day), BookingDates.timeRange(entry.hour)].joined(separator: " · ")
        // Own alert instead of `confirm(...)`: its fixed "Cancel" button would read ambiguously next to "Cancel booking".
        let alert = UIAlertController(title: DK.tr("Anulować rezerwację?", "Cancel this booking?"), message: details, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: DK.tr("Zostaw", "Keep"), style: .cancel))
        alert.addAction(UIAlertAction(title: DK.tr("Anuluj rezerwację", "Cancel booking"), style: .destructive) { [weak self, weak card] _ in
            UIView.animate(withDuration: 0.26, animations: {
                card?.alpha = 0
                card?.transform = CGAffineTransform(scaleX: 0.95, y: 0.95)
            }, completion: { _ in
                self?.removeBooking(entry.id)
            })
        })
        present(alert, animated: true)
    }

    private func removeBooking(_ id: UUID) {
        bookings.removeAll { $0.id == id }
        rebuild()
        toast(DK.tr("Rezerwacja anulowana — termin jest znów wolny", "Booking cancelled — slot is free again"))
    }

    // MARK: Booking sheet

    private func presentBookingSheet(slotIndex: Int? = nil) {
        let form = BookingForm(
            day: selectedDay,
            hour: slotIndex.map { slots[$0].hour } ?? 10,
            activity: slotIndex.map { slots[$0].activity } ?? activities[0],
            originSlot: slotIndex
        )
        let title = DK.tr("Rezerwacja", "Booking") + " · " + facilityName
        let sheet = DKSheetViewController.present(from: self, title: title) { [weak self] sheet in
            guard let self = self else { return [] }
            if let entry = form.confirmed {
                return self.successViews(entry, sheet: sheet)
            }
            return self.formViews(form, sheet: sheet)
        }
        // Tall enough for the whole form, like the content-sized sheet of the prototype.
        sheet.sheetPresentationController?.detents = [.custom { context in min(580, context.maximumDetentValue) }, .large()]
    }

    // Closures below hold the sheet weakly: the sheet owns these views, so a strong capture would leak it.
    private func formViews(_ form: BookingForm, sheet: DKSheetViewController) -> [UIView] {
        let errorLabel = DK.label(form.error ?? "", size: 12, weight: .semibold, color: DK.red)
        let errorBox = DK.padded(errorLabel, UIEdgeInsets(top: 10, left: 12, bottom: 10, right: 12))
        errorBox.backgroundColor = DK.redSoft
        errorBox.layer.cornerRadius = 12
        errorBox.isHidden = (form.error == nil)

        let picker = UIDatePicker()
        picker.datePickerMode = .date
        picker.preferredDatePickerStyle = .compact
        picker.calendar = BookingDates.calendar
        picker.locale = BookingDates.locale
        picker.tintColor = DK.blue
        picker.date = BookingDates.date(form.day)
        picker.addAction(UIAction { [weak picker, weak errorBox] _ in
            guard let picker = picker else { return }
            form.day = BookingDates.day(picker.date)
            form.error = nil
            BookingUI.setHidden(errorBox, true)
        }, for: .valueChanged)
        let dateRow = DK.hstack([DK.icon("calendar", size: 16, color: DK.faint), picker, DK.spacer()], spacing: 8)
        let dateBox = DK.padded(dateRow, UIEdgeInsets(top: 0, left: 12, bottom: 0, right: 12))
        BookingUI.outline(dateBox)
        BookingUI.fixHeight(dateBox, 48)

        let hours = sheetHours
        let timeDropdown = dropdown(
            value: BookingDates.timeRange(form.hour),
            options: hours.map { BookingDates.timeRange($0) },
            selected: hours.firstIndex(of: form.hour),
            isOpen: form.openDropdown == .time,
            toggle: { [weak sheet] in
                form.openDropdown = (form.openDropdown == .time) ? nil : .time
                sheet?.rebuild()
            },
            pick: { [weak sheet] index in
                form.hour = hours[index]
                form.openDropdown = nil
                form.error = nil
                sheet?.rebuild()
            }
        )
        let types = activities
        let activityDropdown = dropdown(
            value: form.activity,
            options: types,
            selected: types.firstIndex(of: form.activity),
            isOpen: form.openDropdown == .activity,
            toggle: { [weak sheet] in
                form.openDropdown = (form.openDropdown == .activity) ? nil : .activity
                sheet?.rebuild()
            },
            pick: { [weak sheet] index in
                form.activity = types[index]
                form.openDropdown = nil
                form.error = nil
                sheet?.rebuild()
            }
        )

        let chips: [UIView] = BookingDates.weekdayNames.enumerated().map { index, name in
            let isOn = form.weekdays.contains(index)
            let label = DK.label(name, size: 12, weight: .bold, color: isOn ? .white : DK.text, lines: 1, alignment: .center)
            label.adjustsFontSizeToFitWidth = true
            label.minimumScaleFactor = 0.7
            let chip = BookingTapView(label, centered: true) { [weak sheet] in
                if isOn {
                    form.weekdays.remove(index)
                } else {
                    form.weekdays.insert(index)
                }
                form.error = nil
                sheet?.rebuild()
            }
            chip.heightAnchor.constraint(equalToConstant: 36).isActive = true
            if isOn {
                chip.layer.cornerRadius = 18
                BookingUI.addBackground(DKGradientView(cornerRadius: 18), to: chip)
            } else {
                BookingUI.outline(chip, cornerRadius: 18)
            }
            chip.accessibilityLabel = name
            chip.accessibilityTraits = isOn ? [.button, .selected] : .button
            return chip
        }
        let days = DK.field(DK.tr("Dni", "Days"), DK.hstack(chips, spacing: 6, distribution: .fillEqually))
        days.isHidden = !form.repeats
        days.alpha = form.repeats ? 1 : 0

        let repeatRow = DKSwitchRow(
            title: DK.tr("Powtarzaj co tydzień", "Repeat every week"),
            subtitle: DK.tr("O tej samej porze w każdym tygodniu", "Same time each week"),
            isOn: form.repeats
        )
        // Shown/hidden in place (no rebuild) so the switch keeps its animation.
        repeatRow.onChange = { [weak days, weak errorBox, weak sheet] isOn in
            form.repeats = isOn
            form.error = nil
            UIView.animate(withDuration: 0.25) {
                BookingUI.setHidden(days, !isOn)
                days?.alpha = isOn ? 1 : 0
                BookingUI.setHidden(errorBox, true)
                sheet?.view.layoutIfNeeded()
            }
        }
        let repeatBox = DK.padded(repeatRow, UIEdgeInsets(top: 8, left: 14, bottom: 8, right: 14))
        repeatBox.backgroundColor = DK.soft
        repeatBox.layer.cornerRadius = 16

        let confirm = DKButton(title: DK.tr("Rezerwuj", "Book"), height: 54, fontSize: 15)
        confirm.onTap = { [weak self, weak sheet] in self?.confirmBooking(form, sheet: sheet) }

        let dateField = DK.field(DK.tr("Data", "Date"), dateBox)
        let timeField = DK.field(DK.tr("Godzina", "Time"), timeDropdown)
        let activityField = DK.field(DK.tr("Rodzaj zajęć", "Activity type"), activityDropdown)
        let stack = DK.vstack([dateField, timeField, activityField, repeatBox, days, errorBox, confirm], spacing: 12)
        stack.setCustomSpacing(16, after: activityField)
        return [stack]
    }

    /// Outlined select button; when open, the option list is shown right below it.
    private func dropdown(value: String, options: [String], selected: Int?, isOpen: Bool,
                          toggle: @escaping () -> Void, pick: @escaping (Int) -> Void) -> UIView {
        let rowInsets = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
        let title = DK.label(value, size: 14, weight: .semibold, lines: 1)
        let chevron = DK.icon(isOpen ? "chevron.up" : "chevron.down", size: 13, color: DK.ink, weight: .semibold)
        let button = BookingTapView(DK.hstack([title, chevron], spacing: 8), insets: rowInsets, onTap: toggle)
        BookingUI.outline(button)
        button.heightAnchor.constraint(equalToConstant: 48).isActive = true
        button.accessibilityLabel = value
        button.accessibilityHint = isOpen ? DK.tr("Zwiń listę", "Collapse the list") : DK.tr("Rozwiń listę", "Expand the list")
        guard isOpen else { return button }

        let rows: [UIView] = options.enumerated().map { index, option in
            let isOn = (index == selected)
            var items: [UIView] = [DK.label(option, size: 13, weight: .semibold, color: isOn ? DK.blue : DK.ink, lines: 1)]
            if isOn {
                items.append(DK.icon("checkmark", size: 12, color: DK.blue, weight: .bold))
            }
            let row = BookingTapView(DK.hstack(items, spacing: 8), insets: rowInsets) { pick(index) }
            row.backgroundColor = isOn ? DK.blueSoft : .white
            row.heightAnchor.constraint(equalToConstant: 44).isActive = true
            row.accessibilityLabel = option
            row.accessibilityTraits = isOn ? [.button, .selected] : .button
            return row
        }
        let list = DK.padded(DK.vstack(rows, spacing: 0), .zero)
        BookingUI.outline(list)
        list.clipsToBounds = true
        return DK.vstack([button, list], spacing: 4)
    }

    private func successViews(_ entry: BookingEntry, sheet: DKSheetViewController) -> [UIView] {
        let tile = DKIconTile(symbol: "checkmark", tint: DK.green, background: DK.greenSoft, size: 64)
        tile.layer.cornerRadius = 32
        let title = DK.label(DK.tr("Rezerwacja potwierdzona!", "Booking confirmed!"), size: 19, weight: .bold, alignment: .center)
        var summaryText = [entry.activity, BookingDates.pretty(entry.day), BookingDates.timeRange(entry.hour)].joined(separator: " · ")
        if entry.repeats {
            summaryText += " · " + DK.tr("Co tydzień:", "Repeats") + " " + BookingDates.weekdayList(entry.weekdays)
        }
        let summary = DK.label(summaryText, size: 12, color: DK.muted, alignment: .center)
        summary.translatesAutoresizingMaskIntoConstraints = false
        summary.widthAnchor.constraint(lessThanOrEqualToConstant: 260).isActive = true

        let top = DK.vstack([tile, title, summary], spacing: 4, alignment: .center)
        top.setCustomSpacing(12, after: tile)

        let view = DKButton(title: DK.tr("Zobacz moje rezerwacje", "View My Bookings"), height: 54, fontSize: 15)
        view.onTap = { [weak self, weak sheet] in
            sheet?.dismiss(animated: true)
            self?.showTab(1)
        }
        let done = DKButton(title: DK.tr("Gotowe", "Done"), style: .soft(tint: DK.text, background: .clear), height: 44)
        done.onTap = { [weak sheet] in sheet?.dismiss(animated: true) }

        let stack = DK.vstack([top, view, done], spacing: 8)
        stack.setCustomSpacing(20, after: top)
        return [DK.padded(stack, UIEdgeInsets(top: 12, left: 0, bottom: 0, right: 0))]
    }

    // MARK: Confirming

    /// Finds the schedule slot a booking occupies. Unlike the prototype, a sold-out or already
    /// booked time is refused instead of silently landing on another slot.
    private func slotMatch(for form: BookingForm) -> SlotMatch {
        let alreadyBooked = DK.tr("Masz już rezerwację w tym terminie.", "You already have a booking at this time.")
        let candidates = slots.indices.filter { slots[$0].hour == form.hour }
        if candidates.isEmpty {
            let duplicate = bookings.contains { $0.day == form.day && $0.hour == form.hour }
            return duplicate ? .unavailable(alreadyBooked) : .offSchedule
        }
        let free = candidates.filter { booking(inSlot: $0, on: form.day) == nil && !isFull($0, on: form.day) }
        if let origin = form.originSlot, free.contains(origin) {
            return .slot(origin)
        }
        if let index = free.first(where: { slots[$0].activity == form.activity }) ?? free.first {
            return .slot(index)
        }
        if candidates.contains(where: { booking(inSlot: $0, on: form.day) != nil }) {
            return .unavailable(alreadyBooked)
        }
        return .unavailable(DK.tr("Brak wolnych miejsc w tym terminie. Wybierz inną godzinę lub dzień.",
                                  "This time is full. Pick another time or day."))
    }

    private func confirmBooking(_ form: BookingForm, sheet: DKSheetViewController?) {
        let slotIndex: Int?
        if form.repeats && form.weekdays.isEmpty {
            form.error = DK.tr("Wybierz co najmniej jeden dzień tygodnia.", "Pick at least one weekday.")
            sheet?.rebuild()
            return
        }
        switch slotMatch(for: form) {
        case .slot(let index):
            slotIndex = index
        case .offSchedule:
            slotIndex = nil
        case .unavailable(let message):
            form.error = message
            form.openDropdown = nil
            sheet?.rebuild()
            return
        }

        let entry = BookingEntry(
            day: form.day,
            hour: form.hour,
            activity: form.activity,
            repeats: form.repeats,
            weekdays: form.repeats ? form.weekdays.sorted() : [],
            slotIndex: slotIndex
        )
        bookings.insert(entry, at: 0)
        form.confirmed = entry
        rebuild()
        sheet?.rebuild()

        let date = BookingDates.pretty(entry.day)
        let time = BookingDates.timeRange(entry.hour)
        let message = DK.trf("Zarezerwowano — %1$@ · %2$@, %3$@", "Booked — %1$@ · %2$@ %3$@", "\(entry.activity)", "\(date)", "\(time)")
        // The screen's own toast would be covered by the sheet, so show it on the sheet.
        if let sheet = sheet {
            DKToast.show(message, in: sheet)
        } else {
            toast(message)
        }
    }
}
