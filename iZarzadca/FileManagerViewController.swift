//
//  FileManagerViewController.swift
//  ServiceApp — "File Manager" module: community documents (in-memory sample data).
//

import UIKit

// MARK: - Model

private enum FilesKind {
    case pdf, word

    var label: String { self == .pdf ? "PDF" : "Word" }
    var fileExtension: String { self == .pdf ? "pdf" : "docx" }
    var tint: UIColor { self == .pdf ? DK.red : DK.blue }
    var background: UIColor { self == .pdf ? DK.redSoft : DK.blueSoft }
}

private struct FilesItem {
    let id: String
    var name: String
    var kind: FilesKind
    var date: String
    var size: String
    var category: String?
    var apartment: String?
    var note: String?
    var pages: Int?
    var source: String?

    var meta: String { "\(category ?? kind.label) · \(size) · \(date)" }
}

private enum FilesData {

    static let indigo = DK.rgb(0x4F46E5)
    static let indigoDark = DK.rgb(0x312E81)
    static let indigoSoft = DK.rgb(0xEEF2FF)

    static var categories: [String] {
        [DK.tr("Faktura", "Invoice"), DK.tr("Umowa", "Contract"), DK.tr("Protokół", "Report"),
         DK.tr("Gwarancja", "Warranty"), DK.tr("Instrukcja", "Manual"), DK.tr("Inne", "Other")]
    }

    /// Index 0 means "no apartment".
    static var apartments: [String] {
        ["—", DK.tr("Mieszkanie 402", "Apartment 402"), DK.tr("Mieszkanie 12", "Apartment 12"),
         DK.tr("Mieszkanie 5", "Apartment 5"), DK.tr("Mieszkanie 8", "Apartment 8"),
         DK.tr("Newtown Manor — cała wspólnota", "Newtown Manor — whole community")]
    }

    static func samples() -> [FilesItem] {
        [
            FilesItem(id: "f1", name: DK.tr("Regulamin.pdf", "Regulations.pdf"), kind: .pdf, date: "2023-06-02", size: "1.2 MB"),
            FilesItem(id: "f2", name: DK.tr("Umowa.docx", "Contract.docx"), kind: .word, date: "2023-05-28", size: "84 KB"),
            FilesItem(id: "f3", name: DK.tr("Regulamin basenu.pdf", "Pool Rules.pdf"), kind: .pdf, date: "2023-05-20", size: "640 KB"),
            FilesItem(id: "f4", name: DK.tr("Faktura.docx", "Invoice.docx"), kind: .word, date: "2023-05-14", size: "42 KB")
        ]
    }

    static func today() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }

    static func pagesText(_ pages: Int) -> String {
        DK.isPolish || DK.isEnglish
            ? DK.tr("\(pages) str.", pages == 1 ? "1 page" : "\(pages) pages")
            : DK.trf("Strony: %1$@", "Pages: %1$@", "\(pages)")
    }

    static func kind(ofFileName name: String) -> FilesKind? {
        let lower = name.lowercased()
        if lower.hasSuffix(".pdf") { return .pdf }
        if lower.hasSuffix(".docx") { return .word }
        return nil
    }

    static func baseName(_ name: String) -> String {
        guard kind(ofFileName: name) != nil, let dot = name.lastIndex(of: ".") else { return name }
        return String(name[..<dot])
    }

    /// A typed ".pdf"/".docx" extension wins; otherwise the extension of `fallback` is appended.
    static func fileName(_ name: String, fallback: FilesKind) -> (name: String, kind: FilesKind) {
        if let kind = kind(ofFileName: name) { return (name, kind) }
        return ("\(name).\(fallback.fileExtension)", fallback)
    }
}

// MARK: - Small shared views

private func filesBox(_ view: UIView, horizontal: CGFloat = 12, vertical: CGFloat = 12,
                      background: UIColor = DK.soft, radius: CGFloat = 16) -> UIView {
    let box = DK.padded(view, UIEdgeInsets(top: vertical, left: horizontal, bottom: vertical, right: horizontal))
    box.backgroundColor = background
    box.layer.cornerRadius = radius
    return box
}

private func filesPair(_ left: UILabel, _ right: UILabel) -> UIView {
    right.textAlignment = .right
    right.setContentHuggingPriority(.required, for: .horizontal)
    right.setContentCompressionResistancePriority(.required, for: .horizontal)
    return DK.hstack([left, right], spacing: 12, alignment: .firstBaseline)
}

private func filesBrandLabel() -> UILabel {
    let label = UILabel()
    label.attributedText = NSAttributedString(
        string: "NEWTOWN MANOR",
        attributes: [.kern: 1.2, .font: DK.font(11, .bold), .foregroundColor: DK.blue]
    )
    return label
}

/// Grey bars standing in for lines of text; widths are fractions of the available width.
private func filesPlaceholderLines(_ widths: [CGFloat], color: UIColor = DK.line) -> UIView {
    let stack = DK.vstack([], spacing: 8, alignment: .leading)
    for width in widths {
        let bar = UIView()
        bar.backgroundColor = color
        bar.layer.cornerRadius = 4
        bar.translatesAutoresizingMaskIntoConstraints = false
        stack.addArrangedSubview(bar)
        NSLayoutConstraint.activate([
            bar.heightAnchor.constraint(equalToConstant: 8),
            bar.widthAnchor.constraint(equalTo: stack.widthAnchor, multiplier: width)
        ])
    }
    return stack
}

/// Makes any content tappable as one button; controls nested in the content keep their own touches.
private final class FilesTappable: UIControl {

    var onTap: (() -> Void)?

    init(_ content: UIView, insets: UIEdgeInsets = .zero, bordered: Bool = false, cornerRadius: CGFloat = 16) {
        super.init(frame: .zero)
        layer.cornerRadius = cornerRadius
        if bordered {
            backgroundColor = .white
            layer.borderWidth = 1
            layer.borderColor = DK.line.cgColor
        }
        content.translatesAutoresizingMaskIntoConstraints = false
        addSubview(content)
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: topAnchor, constant: insets.top),
            content.leadingAnchor.constraint(equalTo: leadingAnchor, constant: insets.left),
            content.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -insets.right),
            content.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -insets.bottom)
        ])
        isAccessibilityElement = true
        accessibilityTraits = .button
        addTarget(self, action: #selector(tapped), for: .touchUpInside)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard let hit = super.hitTest(point, with: event) else { return nil }
        return hit is UIControl ? hit : self
    }

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.6 : 1 }
    }

    @objc private func tapped() {
        onTap?()
    }
}

private extension UIViewController {

    func filesShare(_ text: String, from source: UIView) {
        let activity = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        activity.popoverPresentationController?.sourceView = source
        activity.popoverPresentationController?.sourceRect = source.bounds
        present(activity, animated: true)
    }

    func filesPick(title: String, options: [String], selected: Int, from source: UIView, onPick: @escaping (Int) -> Void) {
        let alert = UIAlertController(title: title, message: nil, preferredStyle: .actionSheet)
        for (index, option) in options.enumerated() {
            alert.addAction(UIAlertAction(title: index == selected ? "✓ \(option)" : option, style: .default) { _ in onPick(index) })
        }
        alert.addAction(UIAlertAction(title: DK.tr("Anuluj", "Cancel"), style: .cancel))
        alert.popoverPresentationController?.sourceView = source
        alert.popoverPresentationController?.sourceRect = source.bounds
        present(alert, animated: true)
    }
}

// MARK: - Screen

final class FileManagerViewController: DKScreenViewController {

    private var files = FilesData.samples()
    private var filter = 0          // 0 all, 1 PDF, 2 Word
    private var sortByDate = false
    private var nextId = 100

    private let countLabel = DK.label("", size: 12, color: DK.muted)
    private let searchField = DKSearchField(placeholder: DK.tr("Szukaj plików…", "Search files…"))
    private let grid = DK.vstack([], spacing: 12)

    init() {
        super.init(nibName: nil, bundle: nil)
        title = DK.tr("Pliki", "File Manager")
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        searchField.onChange = { [weak self] _ in self?.renderGrid() }
        super.viewDidLoad()
    }

    override func buildContent() -> [UIView] {
        let upload = DKButton(title: DK.tr("Wgraj", "Upload"), symbol: "square.and.arrow.up", style: .soft(tint: DK.blue, background: DK.blueSoft), height: 36, fontSize: 12)
        upload.onTap = { [weak self] in
            self?.add(name: DK.tr("Nowy dokument.pdf", "New document.pdf"), kind: .pdf, size: "320 KB", source: DK.tr("Wgrany", "Uploaded"))
            self?.toast(DK.tr("Plik dodany (symulacja)", "File added (simulated)"))
        }
        let header = DK.hstack([
            DK.vstack([DK.label(DK.tr("Menedżer plików", "File Manager"), size: 20, weight: .bold), countLabel], spacing: 2),
            DK.spacer(), upload
        ], alignment: .top)

        let addDocument = DKButton(title: DK.tr("Dodaj dokument", "Add Document"), symbol: "plus")
        addDocument.onTap = { [weak self] in self?.openAddDocument() }
        let scan = FilesTappable(filesScanLabel(), cornerRadius: 16)
        scan.backgroundColor = FilesData.indigo
        scan.accessibilityLabel = DK.tr("Skanuj dokument", "Scan Document")
        scan.translatesAutoresizingMaskIntoConstraints = false
        scan.heightAnchor.constraint(equalToConstant: 50).isActive = true
        scan.onTap = { [weak self] in self?.simulateScan() }

        let chips = DKChipBar(titles: [DK.tr("Wszystkie", "All"), "PDF", "Word"], selectedIndex: filter)
        chips.onChange = { [weak self] index in
            self?.filter = index
            self?.renderGrid()
        }
        let sort = DKButton(title: sortTitle, symbol: "arrow.up.arrow.down", style: .outline, height: 36, fontSize: 12)
        sort.onTap = { [weak self, weak sort] in
            guard let self = self else { return }
            self.sortByDate.toggle()
            sort?.set(title: self.sortTitle, symbol: "arrow.up.arrow.down")
            self.renderGrid()
        }
        sort.setContentHuggingPriority(.required, for: .horizontal)

        renderGrid()
        return [
            header,
            searchField,
            DK.hstack([addDocument, scan], spacing: 8, distribution: .fillEqually),
            DK.hstack([chips, sort], spacing: 8),
            grid,
            DK.label(DK.tr("Dotknij pliku, aby zobaczyć podgląd.", "Tap a file to preview."), size: 11, color: DK.faint, alignment: .center)
        ]
    }

    private var sortTitle: String {
        sortByDate ? DK.tr("Sortuj: data", "Sort: Date") : DK.tr("Sortuj: nazwa", "Sort: Name")
    }

    private func filesScanLabel() -> UIView {
        let row = DK.hstack([
            DK.icon("camera", size: 14, color: .white, weight: .semibold),
            DK.label(DK.tr("Skanuj dokument", "Scan Document"), size: 14, weight: .bold, color: .white, lines: 1)
        ], spacing: 6)
        let wrap = UIView()
        row.translatesAutoresizingMaskIntoConstraints = false
        wrap.addSubview(row)
        NSLayoutConstraint.activate([
            row.centerXAnchor.constraint(equalTo: wrap.centerXAnchor),
            row.centerYAnchor.constraint(equalTo: wrap.centerYAnchor),
            row.leadingAnchor.constraint(greaterThanOrEqualTo: wrap.leadingAnchor, constant: 8)
        ])
        return wrap
    }

    private var visibleFiles: [FilesItem] {
        let query = searchField.text.trimmingCharacters(in: .whitespaces).lowercased()
        return files
            .filter { filter == 0 || (filter == 1 && $0.kind == .pdf) || (filter == 2 && $0.kind == .word) }
            .filter { query.isEmpty || $0.name.lowercased().contains(query) }
            .sorted { sortByDate ? $0.date > $1.date : $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private func renderGrid() {
        let visible = visibleFiles
        countLabel.text = String(format: DK.tr("%d plików", "%d files"), visible.count)
        grid.arrangedSubviews.forEach { $0.removeFromSuperview() }
        if visible.isEmpty {
            grid.addArrangedSubview(DKEmptyState(symbol: "folder", title: DK.tr("Nie znaleziono plików", "No files found"),
                                                 subtitle: DK.tr("Spróbuj innego wyszukiwania lub filtra.", "Try another search or filter.")))
            return
        }
        // Two tiles per row
        for start in stride(from: 0, to: visible.count, by: 2) {
            var tiles: [UIView] = [fileTile(visible[start])]
            tiles.append(start + 1 < visible.count ? fileTile(visible[start + 1]) : UIView())
            grid.addArrangedSubview(DK.hstack(tiles, spacing: 12, alignment: .fill, distribution: .fillEqually))
        }
    }

    private func fileTile(_ file: FilesItem) -> UIView {
        var views: [UIView] = [
            DK.hstack([DKIconTile(symbol: "doc.text", tint: file.kind.tint, background: file.kind.background, size: 48), DK.spacer()]),
            DK.label(file.name, size: 13, weight: .bold, lines: 2),
            DK.label(file.meta, size: 11, color: DK.muted, lines: 2)
        ]
        if let apartment = file.apartment {
            views.append(DK.hstack([DKBadge(apartment, color: DK.blue, background: DK.blueSoft), DK.spacer()]))
        }
        let tile = FilesTappable(DK.vstack(views, spacing: 6), insets: UIEdgeInsets(top: 14, left: 14, bottom: 14, right: 14), bordered: true, cornerRadius: 20)
        tile.accessibilityLabel = file.name
        tile.onTap = { [weak self] in self?.openPreview(file) }
        return tile
    }

    @discardableResult
    private func add(name: String, kind: FilesKind, size: String, category: String? = nil, apartment: String? = nil,
                     note: String? = nil, pages: Int? = nil, source: String? = nil) -> FilesItem {
        nextId += 1
        let item = FilesItem(id: "f\(nextId)", name: name, kind: kind, date: FilesData.today(), size: size,
                             category: category, apartment: apartment, note: note, pages: pages, source: source)
        files.insert(item, at: 0)
        renderGrid()
        return item
    }

    // MARK: Preview and file actions

    private func openPreview(_ file: FilesItem) {
        let preview = FilesPreviewViewController(file: file)
        preview.onRename = { [weak self] id, name in
            guard let self = self, let index = self.files.firstIndex(where: { $0.id == id }) else { return nil }
            let resolved = FilesData.fileName(name, fallback: self.files[index].kind)
            self.files[index].name = resolved.name
            self.files[index].kind = resolved.kind
            self.renderGrid()
            return self.files[index]
        }
        preview.onDelete = { [weak self] id in
            self?.files.removeAll { $0.id == id }
            self?.renderGrid()
            self?.toast(DK.tr("Plik usunięty", "File deleted"))
        }
        navigationController?.pushViewController(preview, animated: true)
    }

    // MARK: Add document

    private func openAddDocument() {
        var name = ""
        var kindIndex = 0
        var categoryIndex = 0
        var apartmentIndex = 0
        var note = ""
        DKSheetViewController.present(from: self, title: DK.tr("Dodaj dokument", "Add Document"), large: true) { [weak self] sheet in
            guard let self = self else { return [] }
            let nameField = DKTextField(placeholder: DK.tr("np. Faktura za prąd", "e.g. Electricity invoice"), text: name)
            nameField.onChange = { name = $0 }
            let kinds = DKPillTabs(titles: ["PDF", "Word"], selectedIndex: kindIndex)
            kinds.onChange = { kindIndex = $0 }
            let noteField = DKTextField(placeholder: DK.tr("Opcjonalnie", "Optional"), text: note)
            noteField.onChange = { note = $0 }

            func picker(_ options: [String], _ selected: Int, _ title: String, _ onPick: @escaping (Int) -> Void) -> UIView {
                let button = DKButton(title: options[selected], symbol: "chevron.down", style: .outline, height: 48)
                button.onTap = { [weak sheet, weak button] in
                    guard let sheet = sheet, let button = button else { return }
                    sheet.filesPick(title: title, options: options, selected: selected, from: button) { index in
                        onPick(index)
                        sheet.rebuild()
                    }
                }
                return button
            }
            let save = DKButton(title: DK.tr("Zapisz dokument", "Save document"), symbol: "checkmark")
            save.onTap = { [weak self] in
                let trimmed = name.trimmingCharacters(in: .whitespaces)
                guard !trimmed.isEmpty else {
                    DKToast.show(DK.tr("Podaj nazwę dokumentu", "Enter a document name"), in: sheet)
                    return
                }
                let resolved = FilesData.fileName(trimmed, fallback: kindIndex == 0 ? .pdf : .word)
                self?.add(name: resolved.name, kind: resolved.kind, size: "120 KB",
                          category: FilesData.categories[categoryIndex],
                          apartment: apartmentIndex == 0 ? nil : FilesData.apartments[apartmentIndex],
                          note: note.isEmpty ? nil : note)
                sheet.dismiss(animated: true)
                self?.toast(DK.tr("Dokument dodany", "Document added"))
            }
            return [
                DK.field(DK.tr("Nazwa", "Name"), nameField),
                DK.field(DK.tr("Typ pliku", "File type"), kinds),
                DK.field(DK.tr("Kategoria", "Category"), picker(FilesData.categories, categoryIndex, DK.tr("Kategoria", "Category")) { categoryIndex = $0 }),
                DK.field(DK.tr("Mieszkanie", "Apartment"), picker(FilesData.apartments, apartmentIndex, DK.tr("Mieszkanie", "Apartment")) { apartmentIndex = $0 }),
                DK.field(DK.tr("Notatka", "Note"), noteField),
                save
            ]
        }
    }

    // MARK: Scan (simulated — no camera access)

    private func simulateScan() {
        var progress: CGFloat = 0
        var timer: Timer?
        let sheet = DKSheetViewController.present(from: self, title: DK.tr("Skanowanie dokumentu", "Scanning document")) { _ in
            let bar = DKProgressBar(progress: progress, tint: FilesData.indigo)
            let page = filesBox(filesPlaceholderLines([0.9, 0.7, 0.85, 0.5, 0.8]), horizontal: 20, vertical: 24, background: FilesData.indigoSoft, radius: 20)
            return [
                page, bar,
                DK.label(DK.tr("Podgląd demonstracyjny — aparat nie jest używany.", "Demo preview — the camera is not used."), size: 11, color: DK.faint, alignment: .center)
            ]
        }
        timer = Timer.scheduledTimer(withTimeInterval: 0.35, repeats: true) { [weak self, weak sheet] _ in
            progress += 0.25
            sheet?.rebuild()
            guard progress >= 1 else { return }
            timer?.invalidate()
            sheet?.dismiss(animated: true)
            guard let self = self, sheet != nil else { return }
            self.add(name: DK.trf("Skan %1$@.pdf", "Scan %1$@.pdf", "\(FilesData.today())"), kind: .pdf, size: "410 KB",
                     category: FilesData.categories[5], pages: 1, source: DK.tr("Skaner", "Scanner"))
            self.toast(DK.tr("Skan zapisany", "Scan saved"))
        }
    }
}

// MARK: - Preview

private final class FilesPreviewViewController: DKScreenViewController {

    /// Returns the updated item, or nil when the file no longer exists.
    var onRename: ((String, String) -> FilesItem?)?
    var onDelete: ((String) -> Void)?

    private var file: FilesItem

    init(file: FilesItem) {
        self.file = file
        super.init(nibName: nil, bundle: nil)
        title = DK.tr("Podgląd", "Preview")
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func buildContent() -> [UIView] {
        var meta: [UIView] = [
            filesPair(DK.label(DK.tr("Typ", "Type"), size: 12, color: DK.muted), DK.label(file.kind.label, size: 12, weight: .bold)),
            filesPair(DK.label(DK.tr("Rozmiar", "Size"), size: 12, color: DK.muted), DK.label(file.size, size: 12, weight: .bold)),
            filesPair(DK.label(DK.tr("Data", "Date"), size: 12, color: DK.muted), DK.label(file.date, size: 12, weight: .bold))
        ]
        if let category = file.category {
            meta.append(filesPair(DK.label(DK.tr("Kategoria", "Category"), size: 12, color: DK.muted), DK.label(category, size: 12, weight: .bold)))
        }
        if let apartment = file.apartment {
            meta.append(filesPair(DK.label(DK.tr("Mieszkanie", "Apartment"), size: 12, color: DK.muted), DK.label(apartment, size: 12, weight: .bold)))
        }
        if let pages = file.pages {
            meta.append(filesPair(DK.label(DK.tr("Strony", "Pages"), size: 12, color: DK.muted), DK.label(FilesData.pagesText(pages), size: 12, weight: .bold)))
        }
        if let note = file.note {
            meta.append(DK.label(note, size: 12, color: DK.text))
        }

        // Paper-like page mock, as in the prototype's viewer
        let page = DKCard([
            filesBrandLabel(),
            DK.label(FilesData.baseName(file.name), size: 18, weight: .bold),
            DK.separator(),
            filesPlaceholderLines([1, 0.92, 0.97, 0.6]),
            filesPlaceholderLines([0.95, 1, 0.8, 0.9, 0.45]),
            filesPlaceholderLines([0.9, 0.7])
        ], padding: 22, spacing: 16)

        let share = DKButton(title: DK.tr("Udostępnij", "Share"), symbol: "square.and.arrow.up", style: .soft(tint: DK.blue, background: DK.blueSoft), height: 46, fontSize: 13)
        share.onTap = { [weak self, weak share] in
            guard let self = self, let share = share else { return }
            self.filesShare(self.file.name, from: share)
        }
        let download = DKButton(title: DK.tr("Pobierz", "Download"), symbol: "arrow.down.to.line", style: .soft(tint: DK.ink, background: DK.tile), height: 46, fontSize: 13)
        download.onTap = { [weak self] in self?.toast(DK.tr("Pobrano (symulacja)", "Downloaded (simulated)")) }
        let rename = DKButton(title: DK.tr("Zmień nazwę", "Rename"), symbol: "pencil", style: .outline, height: 46, fontSize: 13)
        rename.onTap = { [weak self] in self?.promptRename() }
        let delete = DKButton(title: DK.tr("Usuń", "Delete"), symbol: "trash", style: .danger, height: 46, fontSize: 13)
        delete.onTap = { [weak self] in
            guard let self = self else { return }
            self.confirm(title: DK.tr("Usunąć plik?", "Delete this file?"), message: self.file.name,
                         actionTitle: DK.tr("Usuń", "Delete"), destructive: true) {
                self.onDelete?(self.file.id)
                self.navigationController?.popViewController(animated: true)
            }
        }
        return [
            DK.hstack([DKIconTile(symbol: "doc.text", tint: file.kind.tint, background: file.kind.background, size: 48),
                       DK.vstack([DK.label(file.name, size: 16, weight: .bold), DK.label(file.meta, size: 12, color: DK.muted)], spacing: 2)], spacing: 12),
            page,
            DKCard(meta, spacing: 8),
            DK.hstack([share, download], spacing: 8, distribution: .fillEqually),
            DK.hstack([rename, delete], spacing: 8, distribution: .fillEqually)
        ]
    }

    private func promptRename() {
        let alert = UIAlertController(title: DK.tr("Zmień nazwę", "Rename"), message: nil, preferredStyle: .alert)
        alert.addTextField { [file] field in field.text = FilesData.baseName(file.name) }
        alert.addAction(UIAlertAction(title: DK.tr("Anuluj", "Cancel"), style: .cancel))
        alert.addAction(UIAlertAction(title: DK.tr("Zapisz", "Save"), style: .default) { [weak self, weak alert] _ in
            guard let self = self else { return }
            let name = (alert?.textFields?.first?.text ?? "").trimmingCharacters(in: .whitespaces)
            guard !name.isEmpty, let updated = self.onRename?(self.file.id, name) else { return }
            self.file = updated
            self.rebuild()
            self.toast(DK.tr("Nazwa zmieniona", "File renamed"))
        })
        present(alert, animated: true)
    }
}
