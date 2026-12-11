//
//  GuestsViewController.swift
//  ServiceApp — "Goście QR + Paczki": guest QR passes and parcels, resident and concierge views.
//

import UIKit
import CoreImage

// MARK: - Model

private enum GuestsInviteStatus {
    case active, pending, admitted, left, cancelled

    private var style: (label: String, tint: UIColor, background: UIColor) {
        switch self {
        case .active: return (DK.tr("QR aktywny", "QR active"), DK.green, DK.greenSoft)
        case .pending: return (DK.tr("Oczekuje", "Pending"), DK.amber, DK.amberSoft)
        case .admitted: return (DK.tr("W środku", "Inside"), DK.blue, DK.blueSoft)
        case .left: return (DK.tr("Wyszedł", "Left"), DK.muted, DK.tile)
        case .cancelled: return (DK.tr("Anulowany", "Cancelled"), DK.red, DK.redSoft)
        }
    }

    var label: String { style.label }
    var badge: DKBadge { GuestsUI.badge(style.label, style.tint, style.background) }
}

private struct GuestsInvite {
    let id: String
    var name: String
    var dateLabel: String
    var timeLabel: String
    var type = GuestsUI.visitTypes[0]
    var people = 1
    var apartment = "402"
    var note = ""
    var multipleAccess = false
    var status = GuestsInviteStatus.active
    var invitedBy = "Ana Souza"
    var code: String

    var isOpen: Bool { status == .active || status == .pending }
    var whenLabel: String { "\(dateLabel), \(timeLabel)" }
    var peopleLabel: String {
        DK.isPolish || DK.isEnglish
            ? DK.tr("\(people) os.", people == 1 ? "1 person" : "\(people) people")
            : DK.trf("Osoby: %1$@", "People: %1$@", "\(people)")
    }
    var accessLabel: String { multipleAccess ? DK.tr("Wielokrotny", "Multiple entry") : DK.tr("Jednorazowy", "Single entry") }

    /// Text summary of the pass: encoded in the QR code and used when sharing.
    var passText: String {
        [
            DK.tr("Przepustka gościa ServiceApp", "ServiceApp guest pass"),
            DK.tr("Gość", "Guest") + ": \(name) (\(type), \(peopleLabel))",
            DK.tr("Termin", "When") + ": \(whenLabel)",
            "\(GuestsUI.apartment(apartment)) · \(GuestsUI.address)",
            DK.tr("Dostęp", "Access") + ": \(accessLabel)",
            DK.tr("Kod", "Code") + ": \(code)",
            DK.tr("Pokaż kod QR portierowi przy wejściu.", "Show the QR code to the concierge at the entrance.")
        ].joined(separator: "\n")
    }
}

private enum GuestsParcelStatus {
    case waiting, collected, deliveredDoor

    private var style: (label: String, tint: UIColor, background: UIColor) {
        switch self {
        case .waiting: return (DK.tr("Czeka na odbiór", "Awaiting pickup"), DK.amber, DK.amberSoft)
        case .collected: return (DK.tr("Odebrana", "Collected"), DK.green, DK.greenSoft)
        case .deliveredDoor: return (DK.tr("Dostarczona do drzwi", "Delivered to door"), DK.blue, DK.blueSoft)
        }
    }

    var label: String { style.label }
    var badge: DKBadge { GuestsUI.badge(style.label, style.tint, style.background) }
}

private struct GuestsParcel {
    let id: String
    var sender: String
    var tracking: String
    var apartment = "402"
    var receivedAt: String
    var receivedBy = DK.tr("Portiernia", "Concierge desk")
    var status: GuestsParcelStatus
    var note: String
    var neighborAuth = false
    var collectedAt = ""
    var signature: [[CGPoint]] = []
    var signedAt = ""
}

private struct GuestsHistoryEntry {
    let text, detail, time, status: String
}

private enum GuestsSample {
    private static let today = GuestsUI.today
    private static let flat = GuestsUI.apartment("402")

    static let guests = [
        GuestsInvite(id: "guest-1", name: "Maria Silva", dateLabel: today, timeLabel: "18:00-22:00", code: "SA-4821"),
        GuestsInvite(id: "guest-2", name: "João Pereira", dateLabel: DK.tr("Jutro", "Tomorrow"), timeLabel: "10:00-12:00", people: 2, code: "SA-7350"),
        GuestsInvite(id: "guest-3", name: "Anna Kowalska", dateLabel: DK.tr("Sobota", "Saturday"), timeLabel: "14:00",
                     multipleAccess: true, status: .pending, code: "SA-1946")
    ]

    static let parcels = [
        GuestsParcel(id: "parcel-1", sender: "Mercado Libre", tracking: "ML-8841", receivedAt: "\(today), 12:40", status: .waiting,
                     note: DK.tr("Paczka przyjęta w portierni.", "Parcel accepted at the concierge desk.")),
        GuestsParcel(id: "parcel-2", sender: "Amazon", tracking: "AMZ-2290", receivedAt: "\(today), 10:15", status: .collected,
                     note: DK.tr("Wydana mieszkańcowi.", "Handed over to the resident."), collectedAt: "\(today), 11:05"),
        GuestsParcel(id: "parcel-3", sender: "iFood / Rappi", tracking: "FOOD-118", receivedAt: "\(today), 09:20", status: .deliveredDoor,
                     note: DK.tr("Dostawa jedzenia.", "Food delivery."), collectedAt: "\(today), 09:25")
    ]

    static let history = [
        GuestsHistoryEntry(text: DK.tr("Paczka Mercado Libre przyjęta", "Mercado Libre parcel received"),
                           detail: DK.tr("Paczka #ML-8841", "Parcel #ML-8841") + " · \(flat) · " + DK.tr("Portiernia", "Concierge desk"),
                           time: "\(today), 12:40", status: GuestsParcelStatus.waiting.label),
        GuestsHistoryEntry(text: DK.tr("Paczka Amazon odebrana", "Amazon parcel collected"),
                           detail: DK.tr("Paczka #AMZ-2290", "Parcel #AMZ-2290") + " · \(flat)",
                           time: "\(today), 11:05", status: GuestsParcelStatus.collected.label),
        GuestsHistoryEntry(text: DK.tr("Zaproszenie utworzone", "Invitation created"),
                           detail: "Maria Silva · \(today), 18:00-22:00 · \(flat)",
                           time: "\(today), 09:00", status: GuestsInviteStatus.active.label)
    ]
}

// MARK: - Shared helpers

private enum GuestsUI {

    static let apartments = ["402", "12", "5", "8"]
    static let visitTypes = [DK.tr("Gość", "Guest"), DK.tr("Dostawca", "Delivery"), DK.tr("Serwis", "Service")]
    static let address = "Newtown Manor · The Meadow 2, Kill Village"
    static var today: String { DK.tr("Dziś", "Today") }

    private static let qrContext = CIContext()

    static func apartment(_ number: String) -> String { DK.trf("Mieszkanie %1$@", "Apartment %1$@", "\(number)") }

    static func format(_ date: Date, _ pattern: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }

    static func todayNow() -> String { "\(today), \(format(Date(), "HH:mm"))" }

    static func dayLabel(_ date: Date) -> String {
        if Calendar.current.isDateInToday(date) { return today }
        if Calendar.current.isDateInTomorrow(date) { return DK.tr("Jutro", "Tomorrow") }
        return format(date, "dd.MM.yyyy")
    }

    static func trim(_ text: String?) -> String { (text ?? "").trimmingCharacters(in: .whitespacesAndNewlines) }

    static func badge(_ text: String, _ tint: UIColor, _ background: UIColor) -> DKBadge {
        DKBadge(text.uppercased(), color: tint, background: background)
    }

    /// Title + muted lines on the left, status badge pinned to the top right.
    static func header(title: String, lines: [String], footnote: String? = nil, badge: UIView?) -> UIStackView {
        var labels: [UIView] = [DK.label(title, size: 14, weight: .bold)]
        labels += lines.map { DK.label($0, size: 12, color: DK.muted) }
        if let footnote = footnote { labels.append(DK.label(footnote, size: 11, color: DK.faint)) }
        var views: [UIView] = [DK.vstack(labels, spacing: 2)]
        if let badge = badge { views.append(badge) }
        return DK.hstack(views, spacing: 8, alignment: .top)
    }

    static func box(_ view: UIView, inset: CGFloat = 12, background: UIColor = .white, border: UIColor? = DK.tile) -> UIView {
        let box = DK.padded(view, UIEdgeInsets(top: inset, left: inset, bottom: inset, right: inset))
        box.backgroundColor = background
        box.layer.cornerRadius = 16
        box.layer.borderWidth = border == nil ? 0 : 1
        box.layer.borderColor = border?.cgColor
        return box
    }

    /// DKButton has no intrinsic width; this makes it hug its title when it sits next to flexible content.
    static func compact(_ button: DKButton) -> DKButton {
        let width = button.widthAnchor.constraint(equalToConstant: 0)
        width.priority = UILayoutPriority(300)
        width.isActive = true
        return button
    }

    /// Compact date/time picker; `hour` presets a full hour of today.
    static func picker(_ mode: UIDatePicker.Mode, hour: Int? = nil) -> UIDatePicker {
        let picker = UIDatePicker()
        picker.datePickerMode = mode
        picker.preferredDatePickerStyle = .compact
        picker.tintColor = DK.blue
        if let hour = hour, let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date()) { picker.date = date }
        return picker
    }

    static func pickerField(_ caption: String, _ picker: UIDatePicker) -> UIView {
        DK.field(caption, box(DK.hstack([picker, DK.spacer()], alignment: .fill), inset: 6, border: DK.line))
    }

    /// Real QR code of `text`, upscaled without interpolation so the modules stay crisp.
    static func qrImage(from text: String) -> UIImage? {
        guard let filter = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        filter.setValue(Data(text.utf8), forKey: "inputMessage")
        filter.setValue("M", forKey: "inputCorrectionLevel")
        guard let output = filter.outputImage, output.extent.width > 0 else { return nil }
        let scale = (720 / output.extent.width).rounded(.up)
        let scaled = output.samplingNearest().transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        guard let cgImage = qrContext.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}

private final class GuestsTapGesture: UITapGestureRecognizer {

    private let handler: () -> Void

    init(_ handler: @escaping () -> Void) {
        self.handler = handler
        super.init(target: nil, action: nil)
        addTarget(self, action: #selector(fire))
    }

    @objc private func fire() { handler() }
}

// MARK: - Screen

final class GuestsViewController: DKScreenViewController {

    private var isSecurity = false
    private var residentTab = 0
    private var securityTab = 0
    private var guests = GuestsSample.guests
    private var parcels = GuestsSample.parcels
    private var history = GuestsSample.history
    private var scannedGuestID: String?
    private var flashOn = false
    private var manualCode = ""

    private let residentTitles = [DK.tr("Goście", "Guests"), DK.tr("Paczki", "Parcels"), DK.tr("Historia", "History")]
    private let securityTitles = [DK.tr("Skanuj QR", "Scan QR"), DK.tr("Goście dziś", "Guests today"), DK.tr("Paczki", "Parcels"), DK.tr("Historia", "History")]
    private let roleTabs = DKPillTabs(titles: [DK.tr("Mieszkaniec", "Resident"), DK.tr("Security / Portier", "Security / Concierge")])
    private lazy var sectionTabs = DKPillTabs(titles: residentTitles)

    init() {
        super.init(nibName: nil, bundle: nil)
        title = DK.tr("Goście QR + Paczki", "Guests QR + Parcels")
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        roleTabs.onChange = { [weak self] index in
            guard let self = self else { return }
            self.isSecurity = (index == 1)
            self.sectionTabs.setTitles(self.isSecurity ? self.securityTitles : self.residentTitles)
            self.sectionTabs.select(self.isSecurity ? self.securityTab : self.residentTab, animated: false)
            self.rebuild()
        }
        sectionTabs.onChange = { [weak self] index in
            guard let self = self else { return }
            if self.isSecurity { self.securityTab = index } else { self.residentTab = index }
            self.rebuild()
            self.scrollView.setContentOffset(.zero, animated: false)
        }
        setPinnedTop(DK.vstack([roleTabs, sectionTabs], spacing: 8))
    }

    override func buildContent() -> [UIView] {
        switch (isSecurity, isSecurity ? securityTab : residentTab) {
        case (false, 0): return invitesContent()
        case (true, 0): return scanContent()
        case (true, 1): return todayContent()
        case (false, 1), (true, 2): return parcelsContent()
        default: return historyContent()
        }
    }

    /// Button handler that does not retain the screen; with `closing` the sheet is dismissed first.
    private func action(closing sheet: DKSheetViewController? = nil, _ block: @escaping (GuestsViewController) -> Void) -> () -> Void {
        return { [weak self, weak sheet] in
            guard let self = self else { return }
            if let sheet = sheet { sheet.dismiss(animated: true) { block(self) } } else { block(self) }
        }
    }

    private func softButton(_ title: String, symbol: String? = nil, tint: UIColor = DK.ink, background: UIColor = DK.tile,
                            height: CGFloat = 44) -> DKButton {
        DKButton(title: title, symbol: symbol, style: .soft(tint: tint, background: background), height: height, fontSize: 13)
    }

    // MARK: Resident — invitations

    private func invitesContent() -> [UIView] {
        let invite = GuestsUI.compact(DKButton(title: DK.tr("Zaproś gościa", "Invite guest"), symbol: "plus", height: 38, fontSize: 12))
        invite.onTap = action { $0.presentInviteForm() }
        let heading = DK.sectionTitle(DK.tr("Goście QR", "Guests QR"), subtitle: DK.tr("Zaproszenia dla Twoich gości.", "Invitations for your guests."))

        let active = guests.filter { $0.isOpen }
        let card = DKCard(spacing: 12)
        card.add(DK.hstack([DK.label(DK.tr("Aktywne zaproszenia", "Active invitations"), size: 16, weight: .bold),
                            GuestsUI.badge("\(active.count)", DK.blue, DK.blueSoft)]))
        if active.isEmpty {
            let empty = DK.label(DK.tr("Brak aktywnych zaproszeń.", "No active invitations."), size: 13, color: DK.muted, alignment: .center)
            card.add(GuestsUI.box(empty, inset: 16, background: DK.soft, border: nil))
        }
        for guest in active {
            let id = guest.id
            let meta = "\(guest.whenLabel) · \(guest.type) · \(guest.peopleLabel) · \(GuestsUI.apartment(guest.apartment))"
            let show = softButton(DK.tr("Pokaż QR", "Show QR"), symbol: "qrcode", tint: DK.blue, background: DK.blueSoft, height: 40)
            show.onTap = action { $0.showPass(id) }
            let cancel = DKButton(title: DK.tr("Anuluj", "Cancel"), style: .danger, height: 40, fontSize: 13)
            cancel.accessibilityLabel = DK.trf("Anuluj zaproszenie: %1$@", "Cancel invitation: %1$@", "\(guest.name)")
            cancel.onTap = action { $0.confirmCancel(id) }
            card.add(GuestsUI.box(DK.vstack([GuestsUI.header(title: guest.name, lines: [meta], badge: guest.status.badge),
                                             DK.hstack([show, cancel], distribution: .fillEqually)], spacing: 12)))
        }
        return [DK.hstack([heading, invite], spacing: 8, alignment: .top), card]
    }

    private func showPass(_ id: String) {
        guard let invite = guests.first(where: { $0.id == id }) else { return }
        let pass = GuestsPassViewController(invite: invite, onCancel: action { $0.confirmCancel(id) })
        navigationController?.pushViewController(pass, animated: true)
    }

    private func confirmCancel(_ id: String) {
        guard let guest = guests.first(where: { $0.id == id }) else { return }
        // Asked from whichever screen is on top: this list or the pushed pass (which is then popped).
        let host = navigationController?.topViewController as? DKScreenViewController ?? self
        host.confirm(title: DK.tr("Anulować zaproszenie?", "Cancel this invitation?"),
                     message: DK.trf("Kod QR gościa %1$@ przestanie działać.", "The QR code of %1$@ will stop working.", "\(guest.name)"),
                     actionTitle: DK.tr("Anuluj zaproszenie", "Cancel invitation"), destructive: true) { [weak self, weak host] in
            if let host = host, host !== self { host.navigationController?.popViewController(animated: true) }
            self?.transition(id, to: .cancelled, text: DK.tr("Zaproszenie anulowane", "Invitation cancelled"), historyStatus: DK.tr("Anulowane", "Cancelled"))
        }
    }

    private func addInvite(_ invite: GuestsInvite) {
        guests.insert(invite, at: 0)
        log(DK.tr("Zaproszenie utworzone", "Invitation created"),
            "\(invite.name) · \(invite.whenLabel) · \(GuestsUI.apartment(invite.apartment))", GuestsInviteStatus.active.label)
        rebuild()
        showPass(invite.id)
        toast(DK.tr("QR wygenerowany", "QR generated"))
    }

    // MARK: Guest status transitions

    private func log(_ text: String, _ detail: String, _ status: String) {
        history.insert(GuestsHistoryEntry(text: text, detail: detail, time: GuestsUI.todayNow(), status: status), at: 0)
    }

    private func transition(_ id: String, to status: GuestsInviteStatus, text: String, historyStatus: String, withInviter: Bool = false) {
        guard let index = guests.firstIndex(where: { $0.id == id }) else { return }
        guests[index].status = status
        let guest = guests[index]
        var detail = "\(guest.name) · \(GuestsUI.apartment(guest.apartment))"
        if withInviter { detail += " · " + DK.tr("Zaprosił", "Invited by") + ": \(guest.invitedBy)" }
        log(text, detail, historyStatus)
        rebuild()
        toast(text)
    }

    private func admitGuest(_ id: String) {
        let time = GuestsUI.format(Date(), "HH:mm")
        transition(id, to: .admitted, text: DK.trf("Gość wpuszczony - %1$@", "Guest admitted - %1$@", "\(time)"),
                   historyStatus: GuestsInviteStatus.admitted.label, withInviter: true)
    }

    private func denyGuest(_ id: String) {
        transition(id, to: .cancelled, text: DK.tr("Odmowa wejścia", "Entry denied"), historyStatus: DK.tr("Odmówiono", "Denied"))
    }

    private func exitGuest(_ id: String) {
        let time = GuestsUI.format(Date(), "HH:mm")
        transition(id, to: .left, text: DK.trf("Gość wyszedł - %1$@", "Guest left - %1$@", "\(time)"), historyStatus: GuestsInviteStatus.left.label)
    }

    // MARK: Security — scan (simulated, no camera access)

    private func scanContent() -> [UIView] {
        let scanner = GuestsScannerView(flashOn: flashOn)
        let flash = softButton("", height: 48)
        let updateFlash: (Bool) -> Void = { [weak flash] isOn in
            flash?.set(title: isOn ? DK.tr("Wyłącz latarkę", "Turn flashlight off") : DK.tr("Włącz latarkę", "Turn flashlight on"),
                       symbol: isOn ? "flashlight.on.fill" : "flashlight.off.fill")
        }
        updateFlash(flashOn)
        flash.onTap = { [weak self, weak scanner] in
            guard let self = self else { return }
            self.flashOn.toggle()
            scanner?.setFlash(self.flashOn)
            updateFlash(self.flashOn)
            self.toast(self.flashOn ? DK.tr("Latarka włączona", "Flashlight on") : DK.tr("Latarka wyłączona", "Flashlight off"))
        }
        let simulate = DKButton(title: DK.tr("Symuluj skan", "Simulate scan"), symbol: "qrcode.viewfinder", height: 48, fontSize: 13)
        simulate.onTap = action { $0.simulateScan() }

        let field = DKTextField(placeholder: DK.tr("Wpisz kod ręcznie — np. Maria Silva", "Enter code manually — e.g. Maria Silva"), text: manualCode)
        field.returnKeyType = .search
        field.onChange = { [weak self] in self?.manualCode = $0 }
        field.addAction(UIAction { [weak self] _ in self?.submitManualCode() }, for: .editingDidEndOnExit)
        let search = GuestsUI.compact(softButton(DK.tr("Szukaj", "Search"), symbol: "keyboard", tint: DK.blue, background: DK.blueSoft, height: 48))
        search.onTap = action { $0.submitManualCode() }

        var views: [UIView] = [DK.sectionTitle(DK.tr("Skanuj QR", "Scan QR")), scanner,
                               DK.hstack([flash, simulate], distribution: .fillEqually), DK.hstack([field, search])]
        if let guest = guests.first(where: { $0.id == scannedGuestID }) {
            views.append(DKCard(verificationViews(for: guest, in: nil), spacing: 12))
        }
        return views
    }

    private func simulateScan() {
        guard let found = guests.first(where: { $0.isOpen }) ?? guests.first else { return toast(DK.tr("Brak aktywnych zaproszeń", "No active invitations")) }
        showScanned(found)
    }

    private func submitManualCode() {
        view.endEditing(true)
        let query = GuestsUI.trim(manualCode).lowercased()
        guard !query.isEmpty else { return toast(DK.tr("Wpisz kod ręcznie", "Enter the code manually")) }
        guard let found = guests.first(where: { $0.name.lowercased().contains(query) || $0.apartment == query || $0.code.lowercased() == query }) else {
            return toast(DK.tr("Nie znaleziono kodu", "Code not found"))
        }
        showScanned(found)
    }

    private func showScanned(_ guest: GuestsInvite) {
        scannedGuestID = guest.id
        rebuild()
        toast(DK.tr("Kod QR rozpoznany", "QR code recognised"))
        scrollView.layoutIfNeeded()
        let bottom = max(0, scrollView.contentSize.height - scrollView.bounds.height)
        scrollView.setContentOffset(CGPoint(x: 0, y: bottom), animated: true)
    }

    /// Guest verification block: inline card on the scan tab, or the content of the details sheet.
    private func verificationViews(for guest: GuestsInvite, in sheet: DKSheetViewController?) -> [UIView] {
        let id = guest.id
        let identity = DK.hstack([
            DKIconTile(initials: DK.initials(guest.name), size: 48),
            DK.vstack([DK.label(guest.name, size: 15, weight: .bold), DK.label(GuestsUI.apartment(guest.apartment), size: 12, color: DK.muted)], spacing: 1),
            guest.status.badge
        ], spacing: 12)
        var details: [UIView] = [
            DK.keyValue(DK.tr("Zaprosił", "Invited by"), guest.invitedBy),
            DK.keyValue(DK.tr("Ważność", "Valid"), "\(guest.dateLabel) \(guest.timeLabel)"),
            DK.keyValue(DK.tr("Typ", "Type"), "\(guest.type) · \(guest.peopleLabel)"),
            DK.keyValue(DK.tr("Dostęp", "Access"), guest.accessLabel),
            DK.keyValue(DK.tr("Kod", "Code"), guest.code)
        ]
        if !guest.note.isEmpty { details.append(DK.keyValue(DK.tr("Notatka", "Note"), guest.note)) }
        var views: [UIView] = [identity, DK.vstack(details, spacing: 6)]

        if guest.isOpen {
            let admit = DKButton(title: DK.tr("WPUŚĆ", "ADMIT"), symbol: "person.fill.checkmark",
                                 style: .soft(tint: .white, background: DK.rgb(0x10B981)), height: 54)
            admit.onTap = action(closing: sheet) { $0.admitGuest(id) }
            let deny = DKButton(title: DK.tr("ODMÓW", "DENY"), symbol: "person.fill.xmark",
                                style: .soft(tint: .white, background: DK.rgb(0xF43F5E)), height: 54)
            deny.onTap = action(closing: sheet) { $0.denyGuest(id) }
            views.append(DK.hstack([admit, deny], distribution: .fillEqually))
        } else if guest.status == .admitted {
            let exit = softButton(DK.tr("Wyjście", "Mark as left"), symbol: "rectangle.portrait.and.arrow.right", height: 48)
            exit.onTap = action(closing: sheet) { $0.exitGuest(id) }
            views.append(exit)
        } else {
            views.append(DK.label(DK.tr("Zaproszenie nieaktywne — wejście niemożliwe.", "Invitation inactive — entry not allowed."),
                                  size: 12, weight: .semibold, color: DK.red))
        }
        let call = softButton(DK.tr("Zadzwoń do mieszkańca", "Call the resident"), symbol: "phone.fill", tint: DK.blue, background: DK.blueSoft, height: 48)
        call.onTap = { [weak self, weak sheet] in
            guard let host: UIViewController = sheet ?? self, let url = URL(string: "tel:+353877889225") else { return }
            UIApplication.shared.open(url) { [weak host] opened in
                guard !opened, let host = host else { return }
                DKToast.show(DK.tr("Połączenia nie są dostępne na tym urządzeniu", "Calling is not available on this device"), in: host)
            }
        }
        views.append(call)
        return views
    }

    // MARK: Security — guests today

    private func todayContent() -> [UIView] {
        let count = guests.count
        var views: [UIView] = [DK.sectionTitle(DK.tr("Goście dziś", "Guests today"),
                                               subtitle: DK.isPolish || DK.isEnglish
                                                   ? DK.tr(count == 1 ? "1 gość na liście." : "\(count) gości na liście.",
                                                           count == 1 ? "1 guest on the list." : "\(count) guests on the list.")
                                                   : DK.trf("Goście na liście: %1$@", "Guests on the list: %1$@", "\(count)"))]
        for guest in guests {
            let id = guest.id
            var buttons: [UIView] = []
            if guest.status == .admitted {
                let exit = softButton(DK.tr("Wyjście", "Mark as left"))
                exit.onTap = action { $0.exitGuest(id) }
                buttons.append(exit)
            } else if guest.isOpen {
                let admit = softButton(DK.tr("Wpuść", "Admit"), tint: DK.green, background: DK.greenSoft)
                admit.onTap = action { $0.admitGuest(id) }
                buttons.append(admit)
            }
            let details = softButton(DK.tr("Szczegóły", "Details"), tint: DK.blue, background: DK.blueSoft)
            details.accessibilityLabel = DK.trf("Szczegóły: %1$@", "Details: %1$@", "\(guest.name)")
            details.onTap = action { $0.presentGuestDetails(id) }
            buttons.append(details)
            views.append(DKCard([
                GuestsUI.header(title: guest.name, lines: ["\(GuestsUI.apartment(guest.apartment)) · \(guest.whenLabel)"], badge: guest.status.badge),
                DK.hstack(buttons, distribution: .fillEqually)
            ], spacing: 12))
        }
        return views
    }

    private func presentGuestDetails(_ id: String) {
        DKSheetViewController.present(from: self, title: DK.tr("Szczegóły gościa", "Guest details")) { [weak self] sheet in
            guard let self = self, let guest = self.guests.first(where: { $0.id == id }) else { return [] }
            return self.verificationViews(for: guest, in: sheet)
        }
    }

    // MARK: Parcels (resident + security)

    private func parcelsContent() -> [UIView] {
        var views: [UIView] = []
        if isSecurity {
            let register = GuestsUI.compact(DKButton(title: DK.tr("Zarejestruj paczkę", "Register parcel"), symbol: "plus", height: 38, fontSize: 12))
            register.onTap = action { $0.presentRegisterForm() }
            views.append(DK.hstack([DK.sectionTitle(DK.tr("Paczki", "Parcels")), register]))
        } else {
            let count = parcels.filter { $0.status == .waiting }.count
            let few = (2...4).contains(count % 10) && !(12...14).contains(count % 100)
            let waiting = DK.isPolish || DK.isEnglish
                ? DK.tr("\(count) \(few ? "czekają" : "czeka")", "\(count) waiting")
                : DK.trf("Oczekujące: %1$@", "Waiting: %1$@", "\(count)")
            let badge = GuestsUI.badge(waiting, DK.amber, DK.amberSoft)
            views.append(DK.hstack([DK.sectionTitle(DK.tr("Moje paczki", "My parcels")), badge]))
        }
        views += parcels.map { parcelCard($0) }
        return views
    }

    private func parcelCard(_ parcel: GuestsParcel) -> UIView {
        let id = parcel.id
        let apartment = GuestsUI.apartment(parcel.apartment)
        let header: UIStackView
        if isSecurity {
            header = GuestsUI.header(title: "\(parcel.sender) · #\(parcel.tracking)",
                                     lines: ["\(apartment) · " + DK.trf("Przyjęta %1$@", "Received %1$@", "\(parcel.receivedAt)")], badge: parcel.status.badge)
        } else {
            header = GuestsUI.header(title: parcel.sender, lines: [
                DK.trf("Paczka #%1$@", "Parcel #%1$@", "\(parcel.tracking)") + " · \(apartment)",
                DK.trf("Odebrana przez portiernię %1$@", "Received by the concierge desk %1$@", "\(parcel.receivedAt)")
            ], badge: parcel.status.badge)
        }
        header.addGestureRecognizer(GuestsTapGesture { [weak self] in self?.presentParcel(id) })
        header.isAccessibilityElement = true
        header.accessibilityTraits = .button
        header.accessibilityLabel = "\(parcel.sender), #\(parcel.tracking), \(parcel.status.label)"

        let card = DKCard([header], spacing: 12)
        switch parcel.status {
        case .waiting:
            let collect = DKButton(title: isSecurity ? DK.tr("Wydaj", "Hand over") : DK.tr("Odbiorę", "I'll collect it"), height: 44, fontSize: 13)
            collect.onTap = action { $0.presentParcel(id) }
            card.add(collect)
            guard !isSecurity else { break }
            let isOn = parcel.neighborAuth
            let neighbor = softButton(isOn ? DK.tr("Autoryzacja sąsiada: włączona", "Neighbour authorisation: on")
                                           : DK.tr("Autoryzuj odbiór przez sąsiada", "Authorise pickup by a neighbour"),
                                      symbol: isOn ? "checkmark.circle.fill" : "person.2.fill",
                                      tint: isOn ? DK.green : DK.text, background: isOn ? DK.greenSoft : DK.tile)
            neighbor.onTap = action { $0.toggleNeighborAuth(id) }
            card.add(neighbor)
        case .collected:
            var text = DK.tr("Odebrana", "Collected") + (parcel.collectedAt.isEmpty ? "" : " · \(parcel.collectedAt)")
            if !isSecurity { text += " · " + DK.tr("Podpis potwierdzony", "Signature confirmed") }
            card.add(DK.label(text, size: 12, weight: .semibold, color: DK.green))
        case .deliveredDoor:
            if !isSecurity { card.add(DK.label(parcel.status.label, size: 12, weight: .semibold, color: DK.blue)) }
        }
        return card
    }

    private func toggleNeighborAuth(_ id: String) {
        guard let index = parcels.firstIndex(where: { $0.id == id }) else { return }
        parcels[index].neighborAuth.toggle()
        rebuild()
        toast(parcels[index].neighborAuth ? DK.tr("Odbiór przez sąsiada autoryzowany", "Pickup by a neighbour authorised")
                                          : DK.tr("Autoryzacja odbioru przez sąsiada cofnięta", "Neighbour pickup authorisation revoked"))
    }

    private func collectParcel(_ id: String, signature: [[CGPoint]]) {
        guard let index = parcels.firstIndex(where: { $0.id == id }) else { return }
        parcels[index].status = .collected
        parcels[index].collectedAt = GuestsUI.todayNow()
        parcels[index].signature = signature
        parcels[index].signedAt = GuestsUI.format(Date(), "dd.MM.yyyy, HH:mm")
        let parcel = parcels[index]
        let text = DK.tr("Paczka odebrana", "Parcel collected")
        log(text, "\(parcel.sender) #\(parcel.tracking) · \(GuestsUI.apartment(parcel.apartment)) · " + DK.tr("Podpis potwierdzony", "Signature confirmed"),
            GuestsParcelStatus.collected.label)
        rebuild()
        toast(text)
    }

    private func registerParcel(sender: String, tracking: String, apartment: String, note: String) {
        parcels.insert(GuestsParcel(id: "parcel-\(UUID().uuidString.prefix(8))", sender: sender, tracking: tracking, apartment: apartment,
                                    receivedAt: GuestsUI.todayNow(), status: .waiting, note: note), at: 0)
        let text = DK.tr("Paczka zarejestrowana — Twoja paczka czeka w portierni", "Parcel registered — your parcel is waiting at the concierge desk")
        log(text, "\(sender) #\(tracking) · \(GuestsUI.apartment(apartment))", GuestsParcelStatus.waiting.label)
        rebuild()
        toast(text)
    }

    private func presentParcel(_ id: String) {
        guard let parcel = parcels.first(where: { $0.id == id }) else { return }
        let title = DK.trf("Paczka #%1$@", "Parcel #%1$@", "\(parcel.tracking)")
        DKSheetViewController.present(from: self, title: title, large: parcel.status == .waiting) { [weak self] sheet in
            let photo = DKEmptyState(symbol: "shippingbox", title: DK.tr("Zdjęcie od portiera", "Photo from the concierge"), subtitle: DK.tr("Brak zdjęcia", "No photo"))
            photo.backgroundColor = DK.soft
            var rows = [
                (DK.tr("Nadawca", "Sender"), parcel.sender), (DK.tr("Numer śledzenia", "Tracking no."), parcel.tracking),
                (DK.tr("Mieszkanie", "Apartment"), parcel.apartment), (DK.tr("Przyjęta", "Received"), parcel.receivedAt),
                (DK.tr("Kto przyjął", "Received by"), parcel.receivedBy), (DK.tr("Status", "Status"), parcel.status.label)
            ]
            if !parcel.note.isEmpty { rows.append((DK.tr("Notatka", "Note"), parcel.note)) }
            var views: [UIView] = [photo, DK.vstack(rows.map { DK.keyValue($0.0, $0.1, keyWidth: 120) }, spacing: 6)]
            let signatureTitle = DK.tr("Podpis mieszkańca", "Resident's signature")

            guard parcel.status == .waiting else {
                if !parcel.signature.isEmpty {
                    let signedBy = DK.trf("Podpisano: %1$@ · Mieszkaniec", "Signed: %1$@ · Resident", "\(parcel.signedAt)") + " · \(GuestsUI.apartment(parcel.apartment))"
                    views.append(GuestsUI.box(DK.vstack([DK.caption(signatureTitle), GuestsSignaturePad(strokes: parcel.signature, editable: false),
                                                         DK.label(signedBy, size: 11, color: DK.muted)], spacing: 8)))
                }
                let close = DKButton(title: DK.tr("Zamknij", "Close"), style: .soft(tint: DK.ink, background: DK.tile))
                close.onTap = { [weak sheet] in sheet?.dismiss(animated: true) }
                return views + [close]
            }

            let pad = GuestsSignaturePad()
            let clear = UIButton(type: .system, primaryAction: UIAction(title: DK.tr("Wyczyść", "Clear")) { [weak pad] _ in pad?.clear() })
            clear.titleLabel?.font = DK.font(12, .bold)
            clear.tintColor = DK.blue
            clear.setContentHuggingPriority(.required, for: .horizontal)
            let confirm = DKButton(title: DK.tr("Potwierdź odbiór z podpisem", "Confirm pickup with signature"), symbol: "checkmark.seal.fill", height: 54)
            confirm.isEnabled = false
            pad.onChange = { [weak pad, weak confirm] in confirm?.isEnabled = pad?.hasInk ?? false }
            confirm.onTap = { [weak self, weak sheet, weak pad] in
                guard let self = self, let sheet = sheet, let pad = pad else { return }
                guard pad.hasInk else {
                    return DKToast.show(DK.tr("Dodaj podpis, aby potwierdzić odbiór", "Add a signature to confirm the pickup"), in: sheet)
                }
                let signature = pad.strokes
                sheet.dismiss(animated: true) { self.collectParcel(id, signature: signature) }
            }
            return views + [DK.hstack([DK.label(signatureTitle, size: 12, weight: .bold, color: DK.text), clear]), pad, confirm]
        }
    }

    // MARK: Forms

    private func presentInviteForm() {
        DKSheetViewController.present(from: self, title: DK.tr("Nowy gość", "New guest"), large: true) { [weak self] sheet in
            let name = DKTextField(placeholder: DK.tr("Np. Maria Silva", "E.g. Maria Silva"))
            name.autocapitalizationType = .words
            let date = GuestsUI.picker(.date)
            date.minimumDate = Calendar.current.startOfDay(for: Date())
            let from = GuestsUI.picker(.time, hour: 18)
            let to = GuestsUI.picker(.time, hour: 22)
            let type = DKChipBar(titles: GuestsUI.visitTypes)
            let people = DKTextField(placeholder: "1", text: "1", keyboard: .numberPad)
            let apartment = DKChipBar(titles: GuestsUI.apartments)
            let note = DKTextView(height: 72)
            note.accessibilityLabel = DK.tr("Notatka dla portiera", "Note for the concierge")
            let access = DKChipBar(titles: [DK.tr("Dostęp jednorazowy", "Single entry"), DK.tr("Wielokrotny", "Multiple entry")])
            let error = DK.label("", size: 12, weight: .semibold, color: DK.red)
            error.isHidden = true

            let submit = DKButton(title: DK.tr("Generuj QR", "Generate QR"), symbol: "qrcode", height: 54, fontSize: 15)
            submit.onTap = { [weak self, weak sheet] in
                guard let self = self, let sheet = sheet else { return }
                let fail: (String, UIView?) -> Void = { message, field in
                    field?.layer.borderColor = DK.red.cgColor
                    error.text = message
                    error.isHidden = false
                    sheet.view.endEditing(true)
                    DKToast.show(message, in: sheet)
                }
                [name, people].forEach { $0.layer.borderColor = DK.line.cgColor }
                let guestName = GuestsUI.trim(name.text)
                guard !guestName.isEmpty else { return fail(DK.tr("Wpisz imię i nazwisko gościa", "Enter the guest's full name"), name) }
                guard let count = Int(GuestsUI.trim(people.text)), (1...20).contains(count) else {
                    return fail(DK.tr("Podaj liczbę osób od 1 do 20", "Enter the number of people, from 1 to 20"), people)
                }
                let start = GuestsUI.format(from.date, "HH:mm")
                let end = GuestsUI.format(to.date, "HH:mm")
                guard start < end else { return fail(DK.tr("Godzina „do” musi być późniejsza niż „od”", "The end time must be later than the start time"), nil) }
                let invite = GuestsInvite(id: "guest-\(UUID().uuidString.prefix(8))", name: guestName, dateLabel: GuestsUI.dayLabel(date.date),
                                          timeLabel: "\(start)-\(end)", type: GuestsUI.visitTypes[type.selectedIndex], people: count,
                                          apartment: GuestsUI.apartments[apartment.selectedIndex], note: GuestsUI.trim(note.text),
                                          multipleAccess: access.selectedIndex == 1, code: String(format: "SA-%04d", Int.random(in: 0...9999)))
                sheet.dismiss(animated: true) { self.addInvite(invite) }
            }
            return [
                DK.field(DK.tr("Imię i nazwisko gościa", "Guest's full name"), name),
                GuestsUI.pickerField(DK.tr("Data", "Date"), date),
                DK.hstack([GuestsUI.pickerField(DK.tr("Od godz.", "From"), from), GuestsUI.pickerField(DK.tr("Do godz.", "Until"), to)],
                          spacing: 12, distribution: .fillEqually),
                DK.field(DK.tr("Typ", "Type"), type),
                DK.field(DK.tr("Liczba osób", "Number of people"), people),
                DK.field(DK.tr("Numer mieszkania", "Apartment number"), apartment),
                DK.field(DK.tr("Notatka dla portiera (np. hydraulik — naprawa kranu)", "Note for the concierge (e.g. plumber — tap repair)"), note),
                DK.field(DK.tr("Dostęp", "Access"), access),
                error,
                submit
            ]
        }
    }

    private func presentRegisterForm() {
        let senders = ["Mercado Libre", "Amazon", "iFood", DK.tr("Inny", "Other")]
        DKSheetViewController.present(from: self, title: DK.tr("Zarejestruj paczkę", "Register parcel"), large: true) { [weak self] sheet in
            let sender = DKChipBar(titles: senders)
            let tracking = DKTextField(placeholder: DK.tr("Np. ML-8841", "E.g. ML-8841"))
            tracking.autocapitalizationType = .allCharacters
            tracking.onChange = { [weak tracking] _ in tracking?.layer.borderColor = DK.line.cgColor }
            let apartment = DKChipBar(titles: GuestsUI.apartments)
            let photo = DKEmptyState(symbol: "camera", title: DK.tr("Zdjęcie od portiera", "Photo from the concierge"), subtitle: DK.tr("Brak zdjęcia", "No photo"))
            photo.backgroundColor = DK.soft
            let note = DKTextView(height: 72)
            note.accessibilityLabel = DK.tr("Notatka", "Note")
            let submit = DKButton(title: DK.tr("Zarejestruj", "Register"), height: 54, fontSize: 15)
            submit.onTap = { [weak self, weak sheet] in
                guard let self = self, let sheet = sheet else { return }
                let number = GuestsUI.trim(tracking.text)
                guard !number.isEmpty else {
                    tracking.layer.borderColor = DK.red.cgColor
                    sheet.view.endEditing(true)
                    return DKToast.show(DK.tr("Wpisz numer paczki", "Enter the parcel number"), in: sheet)
                }
                let senderName = senders[sender.selectedIndex]
                let flat = GuestsUI.apartments[apartment.selectedIndex]
                let noteText = GuestsUI.trim(note.text)
                sheet.dismiss(animated: true) { self.registerParcel(sender: senderName, tracking: number, apartment: flat, note: noteText) }
            }
            return [
                DK.field(DK.tr("Nadawca", "Sender"), sender),
                DK.field(DK.tr("Numer paczki / śledzenia", "Parcel / tracking number"), tracking),
                DK.field(DK.tr("Mieszkanie odbiorcy", "Recipient's apartment"), apartment),
                DK.field(DK.tr("Zdjęcie paczki", "Parcel photo"), photo),
                DK.field(DK.tr("Notatka", "Note"), note),
                submit
            ]
        }
    }

    // MARK: History

    private func historyContent() -> [UIView] {
        var views: [UIView] = [DK.sectionTitle(DK.tr("Historia", "History"), subtitle: DK.tr("Wejścia, wyjścia i paczki.", "Entries, exits and parcels."))]
        if history.isEmpty {
            views.append(DKEmptyState(symbol: "clock.arrow.circlepath", title: DK.tr("Brak wpisów", "No entries")))
        }
        views += history.map { entry in
            DKCard([GuestsUI.header(title: entry.text, lines: [entry.detail], footnote: entry.time, badge: GuestsUI.badge(entry.status, DK.muted, DK.tile))])
        }
        return views
    }
}

// MARK: - Guest pass

private final class GuestsPassViewController: DKScreenViewController {

    private let invite: GuestsInvite
    private let onCancel: () -> Void
    private lazy var qrImage = GuestsUI.qrImage(from: invite.passText)

    init(invite: GuestsInvite, onCancel: @escaping () -> Void) {
        self.invite = invite
        self.onCancel = onCancel
        super.init(nibName: nil, bundle: nil)
        title = DK.tr("Przepustka gościa", "Guest pass")
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        let share = DKButton(title: DK.tr("Udostępnij", "Share"), symbol: "square.and.arrow.up")
        share.onTap = { [weak self, weak share] in self?.sharePass(from: share) }
        let cancel = DKButton(title: DK.tr("Anuluj zaproszenie", "Cancel invitation"), style: .danger)
        cancel.onTap = onCancel
        setPinnedBottom(DK.hstack(invite.isOpen ? [cancel, share] : [share], distribution: .fillEqually))
    }

    override func buildContent() -> [UIView] {
        let qr = UIImageView(image: qrImage ?? DK.symbol("qrcode", size: 120))
        qr.tintColor = DK.ink
        qr.contentMode = .scaleAspectFit
        qr.layer.magnificationFilter = .nearest
        qr.isAccessibilityElement = true
        qr.accessibilityLabel = DK.trf("Kod QR dla zaproszenia: %1$@", "QR code for the invitation: %1$@", "\(invite.name)")
        let frame = GuestsUI.box(qr, inset: 10, border: DK.line)
        NSLayoutConstraint.activate([qr.widthAnchor.constraint(equalToConstant: 200), qr.heightAnchor.constraint(equalToConstant: 200)])

        let hero = DKCard(padding: 20, spacing: 4)
        hero.stack.alignment = .center
        hero.add(
            DK.caption(DK.tr("Kod QR gościa", "Guest QR code")),
            frame,
            DK.label(invite.name, size: 17, weight: .bold, alignment: .center),
            DK.label("\(invite.whenLabel) · \(GuestsUI.apartment(invite.apartment))", size: 12, color: DK.muted, alignment: .center),
            DK.label(GuestsUI.address, size: 12, color: DK.muted, alignment: .center),
            invite.status.badge,
            DK.label(DK.tr("Pokaż ten kod portierowi przy wejściu.", "Show this code to the concierge at the entrance."),
                     size: 12, weight: .semibold, color: DK.text, alignment: .center)
        )
        [0, 1, 4, 5].forEach { hero.stack.setCustomSpacing(12, after: hero.stack.arrangedSubviews[$0]) }

        let details = DKCard(spacing: 8)
        details.add(
            DK.caption(DK.tr("Szczegóły", "Details")),
            DK.keyValue(DK.tr("Typ", "Type"), invite.type),
            DK.keyValue(DK.tr("Liczba osób", "People"), "\(invite.people)"),
            DK.keyValue(DK.tr("Dostęp", "Access"), invite.accessLabel),
            DK.keyValue(DK.tr("Zaprosił", "Invited by"), invite.invitedBy),
            DK.keyValue(DK.tr("Kod", "Code"), invite.code)
        )
        if !invite.note.isEmpty { details.add(DK.keyValue(DK.tr("Notatka", "Note"), invite.note)) }
        return [hero, details]
    }

    private func sharePass(from source: UIView?) {
        var items: [Any] = [invite.passText]
        if let image = qrImage { items.append(image) }
        let activity = UIActivityViewController(activityItems: items, applicationActivities: nil)
        let anchor: UIView = source ?? view
        activity.popoverPresentationController?.sourceView = anchor
        activity.popoverPresentationController?.sourceRect = anchor.bounds
        present(activity, animated: true)
    }
}

// MARK: - Signature pad

private final class GuestsSignaturePad: UIView {

    var onChange: (() -> Void)?
    /// Points are normalised to 0…1 so a saved signature redraws at any size.
    private(set) var strokes: [[CGPoint]]
    private let ink = CAShapeLayer()
    private let hint = DK.label(DK.tr("Podpisz tutaj palcem", "Sign here with your finger"), size: 12, color: DK.faint, alignment: .center)

    var hasInk: Bool { strokes.contains { $0.count > 2 } }

    init(strokes: [[CGPoint]] = [], editable: Bool = true) {
        self.strokes = strokes
        super.init(frame: .zero)
        backgroundColor = editable ? DK.soft : .white
        layer.cornerRadius = 16
        layer.borderWidth = 1
        layer.borderColor = DK.line.cgColor
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: 140).isActive = true

        ink.strokeColor = DK.ink.cgColor
        ink.fillColor = nil
        ink.lineWidth = 2.2
        ink.lineCap = .round
        ink.lineJoin = .round
        layer.addSublayer(ink)

        hint.isHidden = !editable
        hint.translatesAutoresizingMaskIntoConstraints = false
        addSubview(hint)
        NSLayoutConstraint.activate([hint.centerXAnchor.constraint(equalTo: centerXAnchor), hint.centerYAnchor.constraint(equalTo: centerYAnchor)])

        isUserInteractionEnabled = editable
        isAccessibilityElement = true
        accessibilityLabel = DK.tr("Pole podpisu", "Signature area")
        if editable { accessibilityTraits = .allowsDirectInteraction }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func clear() {
        strokes = []
        hint.isHidden = false
        redraw()
        onChange?()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        ink.frame = bounds
        redraw()
    }

    // Keeps the sheet's scroll and dismiss pans from stealing a stroke that starts on the pad.
    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        !(gestureRecognizer is UIPanGestureRecognizer)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        hint.isHidden = true
        strokes.append([])
        addPoint(touches)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { addPoint(touches) }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { onChange?() }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { onChange?() }

    private func addPoint(_ touches: Set<UITouch>) {
        guard let point = touches.first?.location(in: self), !strokes.isEmpty, bounds.width > 0, bounds.height > 0 else { return }
        strokes[strokes.count - 1].append(CGPoint(x: min(max(point.x / bounds.width, 0), 1), y: min(max(point.y / bounds.height, 0), 1)))
        redraw()
    }

    private func redraw() {
        let path = UIBezierPath()
        for stroke in strokes {
            let points = stroke.map { CGPoint(x: $0.x * bounds.width, y: $0.y * bounds.height) }
            guard let first = points.first else { continue }
            path.move(to: first)
            points.dropFirst().forEach { path.addLine(to: $0) }
            if points.count == 1 { path.addLine(to: first) }
        }
        ink.path = path.cgPath
    }
}

// MARK: - Simulated scanner viewfinder

private final class GuestsScannerView: UIView {

    private let corners = CAShapeLayer()
    private let line = UIView()
    private let flashLabel = DK.label("", size: 11, color: UIColor.white.withAlphaComponent(0.7), alignment: .center)
    private var animatedHeight: CGFloat = 0

    init(flashOn: Bool) {
        super.init(frame: .zero)
        layer.cornerRadius = 22
        clipsToBounds = true
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: 240).isActive = true

        corners.strokeColor = UIColor.white.cgColor
        corners.fillColor = nil
        corners.lineWidth = 4
        corners.lineCap = .round
        corners.lineJoin = .round
        layer.addSublayer(corners)

        line.backgroundColor = DK.cyan
        line.layer.cornerRadius = 1.5
        line.layer.shadowColor = DK.cyan.cgColor
        line.layer.shadowOpacity = 0.9
        line.layer.shadowRadius = 8
        line.layer.shadowOffset = .zero
        addSubview(line)

        let title = DK.tr("Skieruj kamerę na kod QR gościa", "Point the camera at the guest's QR code")
        let info = DK.vstack([DK.icon("qrcode.viewfinder", size: 34, color: UIColor.white.withAlphaComponent(0.8)),
                              DK.label(title, size: 13, weight: .bold, color: .white, alignment: .center), flashLabel], spacing: 6, alignment: .center)
        info.translatesAutoresizingMaskIntoConstraints = false
        addSubview(info)
        NSLayoutConstraint.activate([
            info.centerYAnchor.constraint(equalTo: centerYAnchor),
            info.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 32),
            info.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -32)
        ])
        isAccessibilityElement = true
        accessibilityLabel = DK.tr("Podgląd skanera QR (symulacja)", "QR scanner preview (simulated)")
        setFlash(flashOn)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setFlash(_ isOn: Bool) {
        backgroundColor = isOn ? DK.rgb(0x1E293B) : DK.ink
        flashLabel.text = isOn ? DK.tr("Latarka włączona", "Flashlight on") : DK.tr("Latarka wyłączona", "Flashlight off")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        corners.frame = bounds
        let path = UIBezierPath()
        // One L-shaped bracket per corner: (corner x, corner y, direction x, direction y).
        let brackets: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [(20, 20, 1, 1), (bounds.maxX - 20, 20, -1, 1),
                                                                (20, bounds.maxY - 20, 1, -1), (bounds.maxX - 20, bounds.maxY - 20, -1, -1)]
        for (x, y, dx, dy) in brackets {
            path.move(to: CGPoint(x: x + dx * 28, y: y))
            path.addLine(to: CGPoint(x: x, y: y))
            path.addLine(to: CGPoint(x: x, y: y + dy * 28))
        }
        corners.path = path.cgPath
        line.bounds = CGRect(x: 0, y: 0, width: max(bounds.width - 64, 0), height: 3)
        line.center = CGPoint(x: bounds.midX, y: 40)
        if animatedHeight != bounds.height { startScanning() }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        startScanning()
    }

    private func startScanning() {
        guard window != nil, bounds.height > 80, !UIAccessibility.isReduceMotionEnabled else { return }
        animatedHeight = bounds.height
        let move = CABasicAnimation(keyPath: "position.y")
        move.fromValue = 40
        move.toValue = bounds.height - 40
        move.duration = 2.2
        move.autoreverses = true
        move.repeatCount = .infinity
        move.isRemovedOnCompletion = false
        move.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        line.layer.add(move, forKey: "scan")
    }
}
