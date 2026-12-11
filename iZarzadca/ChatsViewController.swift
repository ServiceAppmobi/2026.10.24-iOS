//
//  ChatsViewController.swift
//  ServiceApp — "Chats" module: resident group conversations (in-memory sample data).
//

import UIKit

// MARK: - Model

private struct ChatsMessage {
    let id: String
    let fromMe: Bool
    let from: String
    let text: String
    let time: String
}

private struct ChatsChat {
    let id: String
    var name: String
    var members: [String]
    var messages: [ChatsMessage] = []
    var unread = 0
    var time: String
}

// MARK: - Store

/// In-memory state shared by the list, the conversation screen and the sheets.
private final class ChatsStore {

    static let users = ["Anna", "Marek", "Sofia", "John", "Elena", "David", "Maria", "Pawel"]

    private struct Observer {
        weak var owner: AnyObject?
        let handler: () -> Void
    }

    // The prototype ships no sample conversations: the list starts empty.
    private(set) var chats: [ChatsChat] = []
    private(set) var replying: Set<String> = []
    private var observers: [Observer] = []

    private static let clock: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    private static func now() -> String {
        clock.string(from: Date())
    }

    /// `handler` runs after every change for as long as `owner` is alive.
    func observe(_ owner: AnyObject, handler: @escaping () -> Void) {
        observers.append(Observer(owner: owner, handler: handler))
    }

    func chat(_ id: String) -> ChatsChat? {
        chats.first { $0.id == id }
    }

    @discardableResult
    func create(name: String, members: [String]) -> ChatsChat {
        let chat = ChatsChat(id: "chat-\(UUID().uuidString)", name: name, members: members, time: Self.now())
        chats.insert(chat, at: 0)
        notify()
        return chat
    }

    /// Edits one chat in place and notifies the observers; does nothing when the chat is gone.
    func update(_ id: String, _ change: (inout ChatsChat) -> Void) {
        guard let index = chats.firstIndex(where: { $0.id == id }) else { return }
        change(&chats[index])
        notify()
    }

    func remove(_ id: String) {
        chats.removeAll { $0.id == id }
        notify()
    }

    /// Appends my message, then simulates a reply from the first member one second later.
    func send(_ text: String, in id: String) {
        guard let chat = chat(id), !replying.contains(id) else { return }
        let replyFrom = chat.members.first ?? "Anna"
        replying.insert(id)
        update(id) {
            $0.messages.append(ChatsMessage(id: UUID().uuidString, fromMe: true, from: DK.tr("Ty", "You"), text: text, time: Self.now()))
            $0.time = Self.now()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            guard let self = self else { return }
            self.replying.remove(id)
            self.update(id) {
                $0.messages.append(ChatsMessage(id: UUID().uuidString, fromMe: false, from: replyFrom,
                                                text: DK.tr("Dzięki! Do zobaczenia", "Thanks! See you there"), time: Self.now()))
                $0.time = Self.now()
            }
        }
    }

    private func notify() {
        observers.removeAll { $0.owner == nil }
        observers.forEach { $0.handler() }
    }
}

// MARK: - Shared pieces

private enum ChatsUI {

    /// Overlapping round avatars of the first three members, optionally followed by a "+N" bubble.
    static func avatars(_ members: [String], size: CGFloat, showsOverflow: Bool) -> UIView {
        func ringed(_ view: UIView) -> UIView {
            view.layer.borderWidth = 2
            view.layer.borderColor = UIColor.white.cgColor
            return view
        }
        var tiles: [UIView] = members.prefix(3).map { ringed(DKIconTile(initials: DK.initials($0), size: size)) }
        if showsOverflow, members.count > 3 {
            let more = UIView()
            more.backgroundColor = DK.tile
            more.layer.cornerRadius = size / 2
            more.translatesAutoresizingMaskIntoConstraints = false
            let count = DK.label("+\(members.count - 3)", size: 10, weight: .bold, lines: 1, alignment: .center)
            count.translatesAutoresizingMaskIntoConstraints = false
            more.addSubview(count)
            NSLayoutConstraint.activate([
                more.widthAnchor.constraint(equalToConstant: size),
                more.heightAnchor.constraint(equalToConstant: size),
                count.centerXAnchor.constraint(equalTo: more.centerXAnchor),
                count.centerYAnchor.constraint(equalTo: more.centerYAnchor)
            ])
            tiles.append(ringed(more))
        }
        if tiles.isEmpty {
            let placeholder = DKIconTile(symbol: "person.2.fill", tint: DK.faint, size: size)
            placeholder.layer.cornerRadius = size / 2
            tiles = [placeholder]
        }
        return DK.hstack(tiles, spacing: -8)
    }

    static func moreButton(size: CGFloat, label: String, action: @escaping () -> Void) -> UIButton {
        let button = UIButton(type: .system, primaryAction: UIAction { _ in action() })
        button.setImage(DK.symbol("ellipsis", size: 16, weight: .semibold), for: .normal)
        button.tintColor = DK.ink
        button.accessibilityLabel = label
        button.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(equalToConstant: size),
            button.heightAnchor.constraint(equalToConstant: size)
        ])
        return button
    }

    /// Bordered, tappable person row used by the member pickers.
    static func personRow(_ name: String, title: String, selected: Bool = false, accessory: UIView?,
                          onTap: @escaping () -> Void) -> UIView {
        let row = DKRow(leading: DKIconTile(initials: DK.initials(name), size: 40), title: title,
                        trailingView: accessory, minHeight: 40)
        row.titleLabel.font = DK.font(13, .bold)
        row.accessibilityTraits = selected ? [.button, .selected] : .button
        row.onTap = onTap
        let box = DK.padded(row, UIEdgeInsets(top: 4, left: 12, bottom: 4, right: 12))
        box.backgroundColor = selected ? DK.blueSoft : .white
        box.layer.cornerRadius = 16
        box.layer.borderWidth = 1
        box.layer.borderColor = (selected ? DK.blue : DK.line).cgColor
        return box
    }

    static func note(_ text: String) -> UIView {
        let label = DK.label(text, size: 12, color: DK.muted, alignment: .center)
        let box = DK.padded(label, UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16))
        box.backgroundColor = DK.soft
        box.layer.cornerRadius = 16
        return box
    }

    static func applyCardShadow(to layer: CALayer) {
        layer.shadowColor = DK.rgb(0x101828).cgColor
        layer.shadowOpacity = 0.06
        layer.shadowRadius = 10
        layer.shadowOffset = CGSize(width: 0, height: 6)
    }
}

// MARK: - Per-chat actions

private enum ChatsActions {

    static func showOptions(for chatID: String, store: ChatsStore, from host: DKScreenViewController,
                            includesRemoveContact: Bool) {
        guard let chat = store.chat(chatID) else { return }
        DKSheetViewController.present(from: host, title: chat.name) { [weak host] sheet in
            func option(_ symbol: String, _ title: String, color: UIColor = DK.ink,
                        action: @escaping (DKScreenViewController) -> Void) -> UIView {
                let icon = DK.icon(symbol, size: 15, color: color)
                let row = DKRow(leading: icon, title: title, minHeight: 46)
                icon.widthAnchor.constraint(equalToConstant: 24).isActive = true
                row.titleLabel.font = DK.font(13, .semibold)
                row.titleLabel.textColor = color
                row.accessibilityTraits = .button
                // The next alert or sheet can only be presented once this one is gone.
                row.onTap = { [weak sheet] in
                    sheet?.dismiss(animated: true) {
                        if let host = host { action(host) }
                    }
                }
                return row
            }
            var rows = [
                option("pencil", DK.tr("Zmień nazwę", "Rename")) { rename(chatID, store: store, from: $0) },
                option("person.badge.plus", DK.tr("Dodaj kontakt", "Add Contact")) {
                    editContacts(of: chatID, adding: true, store: store, from: $0)
                }
            ]
            if includesRemoveContact {
                rows.append(option("person.badge.minus", DK.tr("Usuń kontakt", "Delete Contact")) {
                    editContacts(of: chatID, adding: false, store: store, from: $0)
                })
            }
            rows.append(option("rectangle.portrait.and.arrow.right", DK.tr("Opuść", "Leave")) {
                remove(chatID, leaving: true, store: store, from: $0)
            })
            rows.append(option("trash", DK.tr("Usuń", "Delete"), color: DK.red) {
                remove(chatID, leaving: false, store: store, from: $0)
            })
            return [DK.vstack(rows, spacing: 0)]
        }
    }

    private static func rename(_ chatID: String, store: ChatsStore, from host: DKScreenViewController) {
        guard let chat = store.chat(chatID) else { return }
        let alert = UIAlertController(title: DK.tr("Zmień nazwę czatu", "Rename chat"), message: nil, preferredStyle: .alert)
        let save = UIAlertAction(title: DK.tr("Zapisz", "Save"), style: .default) { [weak alert, weak host] _ in
            let name = (alert?.textFields?.first?.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty else { return }
            store.update(chatID) { $0.name = name }
            host?.toast(DK.tr("Zmieniono nazwę czatu", "Chat renamed"))
        }
        alert.addTextField { [weak save] field in
            field.text = chat.name
            field.placeholder = DK.tr("Nazwa czatu", "Chat name")
            field.autocapitalizationType = .sentences
            field.addAction(UIAction { [weak save] action in
                let text = (action.sender as? UITextField)?.text ?? ""
                save?.isEnabled = !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }, for: .editingChanged)
        }
        alert.addAction(UIAlertAction(title: DK.tr("Anuluj", "Cancel"), style: .cancel))
        alert.addAction(save)
        alert.preferredAction = save
        host.present(alert, animated: true)
    }

    /// "Add Contact" lists everyone outside the chat, "Delete Contact" its current members.
    private static func editContacts(of chatID: String, adding: Bool, store: ChatsStore, from host: DKScreenViewController) {
        guard let chat = store.chat(chatID) else { return }
        let title = adding ? DK.tr("Dodaj kontakt", "Add Contact") : DK.tr("Usuń kontakt", "Delete Contact")
        DKSheetViewController.present(from: host, title: title) { [weak host] sheet in
            let people = adding ? ChatsStore.users.filter { !chat.members.contains($0) } : chat.members
            let subtitle = adding
                ? DK.trf("Dodaj osobę do czatu %1$@", "Add someone to %1$@", "\(chat.name)")
                : DK.trf("Usuń osobę z czatu %1$@", "Remove someone from %1$@", "\(chat.name)")
            var views: [UIView] = [DK.label(subtitle, size: 12, color: DK.muted)]
            views += people.map { user in
                let accessory = adding ? DK.icon("plus", size: 14, color: DK.blue) : DK.icon("trash", size: 14, color: DK.red)
                return ChatsUI.personRow(user, title: user, accessory: accessory) { [weak sheet] in
                    store.update(chatID) { edited in
                        if adding { edited.members.append(user) } else { edited.members.removeAll { $0 == user } }
                    }
                    sheet?.dismiss(animated: true)
                    host?.toast(adding ? DK.trf("Dodano do czatu: %1$@", "%1$@ added to chat", "\(user)")
                                       : DK.trf("Usunięto z czatu: %1$@", "%1$@ removed from chat", "\(user)"))
                }
            }
            if people.isEmpty {
                views.append(ChatsUI.note(adding ? DK.tr("Wszyscy są już w tym czacie.", "Everyone is already in this chat.")
                                                 : DK.tr("W tym czacie nie ma nikogo.", "There is no one in this chat.")))
            }
            return views
        }
    }

    private static func remove(_ chatID: String, leaving: Bool, store: ChatsStore, from host: DKScreenViewController) {
        guard let chat = store.chat(chatID) else { return }
        host.confirm(
            title: leaving ? DK.tr("Opuścić czat?", "Leave chat?") : DK.tr("Usunąć czat?", "Delete chat?"),
            message: leaving
                ? DK.trf("Czat „%1$@” zniknie z Twojej listy.", "“%1$@” will disappear from your list.", "\(chat.name)")
                : DK.trf("Czat „%1$@” i jego wiadomości zostaną usunięte.", "“%1$@” and its messages will be removed.", "\(chat.name)"),
            actionTitle: leaving ? DK.tr("Opuść", "Leave") : DK.tr("Usuń", "Delete"),
            destructive: true
        ) { [weak host] in
            // Toast first: an open conversation pops itself as soon as its chat is gone.
            host?.toast(leaving ? DK.tr("Opuszczono czat", "You left the chat") : DK.tr("Usunięto czat", "Chat deleted"))
            store.remove(chatID)
        }
    }
}

// MARK: - Chat list

final class ChatsViewController: DKScreenViewController {

    private let store = ChatsStore()
    private var cards: [String: UIView] = [:]

    init() {
        super.init(nibName: nil, bundle: nil)
        title = DK.tr("Czaty", "Chats")
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        store.observe(self) { [weak self] in self?.storeChanged() }
    }

    override func buildContent() -> [UIView] {
        cards = [:]
        let createTitle = DK.tr("Utwórz czat", "Create Chat")
        let create = DKButton(title: createTitle, symbol: "plus", height: 38, fontSize: 12)
        create.layer.cornerRadius = 19
        create.layer.masksToBounds = true
        let titleWidth = (createTitle as NSString).size(withAttributes: [.font: DK.font(12, .bold)]).width
        create.widthAnchor.constraint(equalToConstant: ceil(titleWidth) + 54).isActive = true
        create.onTap = { [weak self] in self?.presentCreateChat() }

        let header = DK.hstack([DK.sectionTitle(DK.tr("Czaty", "Chats"), subtitle: countText(store.chats.count)), create], spacing: 12)
        guard !store.chats.isEmpty else { return [header, emptyCard()] }
        return [header] + store.chats.map { card(for: $0) }
    }

    private func countText(_ count: Int) -> String {
        let noun: String
        if count == 1 {
            noun = "czat"
        } else if (2...4).contains(count % 10) && !(12...14).contains(count % 100) {
            noun = "czaty"
        } else {
            noun = "czatów"
        }
        return DK.isPolish || DK.isEnglish
            ? DK.tr("\(count) \(noun)", "\(count) chat\(count == 1 ? "" : "s")")
            : DK.trf("Czaty: %1$@", "Chats: %1$@", "\(count)")
    }

    private func emptyCard() -> UIView {
        let icon = DKIconTile(symbol: "message", tint: DK.blue, background: DK.blueSoft, size: 64)
        icon.layer.cornerRadius = 32
        let title = DK.label(DK.tr("Nie masz jeszcze żadnych czatów", "You don't have any chats yet"), size: 15, weight: .bold, alignment: .center)
        let subtitle = DK.label(DK.tr("Rozpocznij nową rozmowę z osobami ze wspólnoty.", "Start a new conversation with people from the community."),
                                size: 12, color: DK.muted, alignment: .center)
        let texts = DK.vstack([icon, title, subtitle], spacing: 4, alignment: .center)
        texts.setCustomSpacing(12, after: icon)
        subtitle.widthAnchor.constraint(lessThanOrEqualToConstant: 240).isActive = true

        let create = DKButton(title: DK.tr("Utwórz czat", "Create Chat"), height: 48, fontSize: 13)
        create.onTap = { [weak self] in self?.presentCreateChat() }
        return DKCard([texts, create], padding: 28, spacing: 16)
    }

    private func card(for chat: ChatsChat) -> UIView {
        let noMessages = DK.tr("Brak wiadomości", "No messages yet")
        let preview: String
        if let last = chat.messages.last {
            preview = "\(last.fromMe ? DK.tr("Ty", "You") : last.from): \(last.text)"
        } else {
            preview = chat.members.isEmpty ? noMessages : "\(chat.members.joined(separator: ", ")) · \(noMessages)"
        }

        let time = DK.label(chat.time, size: 11, color: DK.faint, lines: 1, alignment: .right)
        time.setContentCompressionResistancePriority(.required, for: .horizontal)
        let optionsLabel = DK.trf("Opcje czatu %1$@", "Options for %1$@", "\(chat.name)")
        let more = ChatsUI.moreButton(size: 30, label: optionsLabel) { [weak self] in self?.showOptions(chat.id) }
        var actions: [UIView] = [more]
        if chat.unread > 0 {
            actions.insert(DKBadge("\(chat.unread)", color: .white, background: DK.blue), at: 0)
        }
        let trailing = DK.vstack([time, DK.hstack(actions, spacing: 6)], spacing: 0, alignment: .trailing)
        // Keeps the column as narrow as its content so the name gets the remaining width.
        let shrink = trailing.widthAnchor.constraint(equalToConstant: 0)
        shrink.priority = UILayoutPriority(500)
        shrink.isActive = true

        let row = DKRow(leading: ChatsUI.avatars(chat.members, size: 40, showsOverflow: true), title: chat.name,
                        subtitle: preview, trailingView: trailing, minHeight: 44)
        row.titleLabel.numberOfLines = 1
        row.subtitleLabel.numberOfLines = 1
        row.accessibilityTraits = .button
        var spoken = [chat.name, preview, chat.time]
        if chat.unread > 0 { spoken.append(DK.trf("nieprzeczytane: %1$@", "%1$@ unread", "\(chat.unread)")) }
        row.accessibilityLabel = spoken.joined(separator: ", ")
        // The row is a single accessibility element, so the "more" button is also offered as a custom action.
        row.accessibilityCustomActions = [UIAccessibilityCustomAction(name: optionsLabel) { [weak self] _ in
            self?.showOptions(chat.id)
            return true
        }]
        row.onTap = { [weak self] in self?.open(chat.id) }

        let card = DKCard(padding: 0, spacing: 0)
        card.add(DK.padded(row, UIEdgeInsets(top: 8, left: 16, bottom: 8, right: 12)))
        cards[chat.id] = card
        return card
    }

    private func storeChanged() {
        let alive = Set(store.chats.map { $0.id })
        let removed = cards.filter { !alive.contains($0.key) }.map { $0.value }
        guard !removed.isEmpty, view.window != nil else {
            rebuild()
            return
        }
        UIView.animate(withDuration: 0.26, animations: {
            removed.forEach {
                $0.alpha = 0
                $0.transform = CGAffineTransform(scaleX: 0.95, y: 0.95)
            }
        }, completion: { _ in
            self.rebuild()
        })
    }

    private func open(_ chatID: String) {
        store.update(chatID) { $0.unread = 0 }
        navigationController?.pushViewController(ChatsConversationViewController(store: store, chatID: chatID), animated: true)
    }

    private func showOptions(_ chatID: String) {
        ChatsActions.showOptions(for: chatID, store: store, from: self, includesRemoveContact: true)
    }

    private func presentCreateChat() {
        let form = ChatsCreateForm(store: store) { [weak self] chat in
            self?.dismiss(animated: true)
            self?.toast(DK.trf("Utworzono czat — %1$@", "Chat created — %1$@", "\(chat.name)"))
        }
        DKSheetViewController.present(from: self, title: DK.tr("Utwórz czat", "Create Chat"), large: true) { _ in form.views }
    }
}

// MARK: - Create chat form

/// Owns the inputs of the "Create Chat" sheet. Only the people list is refreshed while typing,
/// so the text fields keep the keyboard.
private final class ChatsCreateForm {

    private let store: ChatsStore
    private let onCreate: (ChatsChat) -> Void
    private var name = ""
    private var query = ""
    private var selected: [String] = []

    private let nameField = DKTextField(placeholder: DK.tr("np. Ekipa z basenu", "e.g. Pool buddies"))
    private let searchField = DKSearchField(placeholder: DK.tr("Szukaj", "Search"))
    private let counter = UILabel()
    private let people = DK.vstack([], spacing: 8)
    private let submit = DKButton(title: "")

    init(store: ChatsStore, onCreate: @escaping (ChatsChat) -> Void) {
        self.store = store
        self.onCreate = onCreate
        nameField.autocapitalizationType = .sentences
        nameField.onChange = { [weak self] in
            self?.name = $0
            self?.refreshSummary()
        }
        searchField.onChange = { [weak self] in
            self?.query = $0
            self?.refreshPeople()
        }
        submit.onTap = { [weak self] in self?.create() }
        refreshPeople()
        refreshSummary()
    }

    var views: [UIView] {
        let hint = DK.label(DK.tr("Podaj nazwę i wybierz co najmniej jedną osobę.", "Add a name and select at least one person."),
                            size: 11, color: DK.faint, alignment: .center)
        return [
            DK.field(DK.tr("Podaj nazwę czatu", "Enter chat name"), nameField),
            searchField,
            DK.vstack([counter, people], spacing: 8),
            DK.vstack([submit, hint], spacing: 8)
        ]
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func refreshPeople() {
        people.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let needle = query.trimmingCharacters(in: .whitespaces)
        let matches = ChatsStore.users.filter { needle.isEmpty || $0.localizedCaseInsensitiveContains(needle) }
        for user in matches {
            let isSelected = selected.contains(user)
            var check: UIView?
            if isSelected {
                let tile = DKIconTile(symbol: "checkmark", tint: .white, background: DK.blue, size: 24)
                tile.layer.cornerRadius = 12
                check = tile
            }
            people.addArrangedSubview(ChatsUI.personRow(user, title: DK.trf("Użytkownik: %1$@", "Username: %1$@", "\(user)"),
                                                        selected: isSelected, accessory: check) { [weak self] in
                self?.toggle(user)
            })
        }
        if matches.isEmpty {
            people.addArrangedSubview(ChatsUI.note(DK.tr("Nie znaleziono użytkowników.", "No users found.")))
        }
    }

    private func refreshSummary() {
        let text = NSMutableAttributedString(
            string: DK.tr("Wybierz osoby · ", "Select people · "),
            attributes: [.font: DK.font(12, .bold), .foregroundColor: DK.muted]
        )
        text.append(NSAttributedString(
            string: DK.trf("wybrano: %1$@", "%1$@ selected", "\(selected.count)"),
            attributes: [.font: DK.font(12, .bold), .foregroundColor: DK.blue]
        ))
        counter.attributedText = text

        let title = DK.tr("Utwórz czat", "Create Chat")
        submit.set(title: selected.isEmpty ? title : "\(title) · \(selected.count)")
        let isValid = !trimmedName.isEmpty && !selected.isEmpty
        // A disabled DKButton is drawn at 50% alpha, which turns this fill into the prototype's flat grey.
        submit.setStyle(isValid ? .primary : .soft(tint: .white, background: DK.faint))
        submit.isEnabled = isValid
    }

    private func toggle(_ user: String) {
        if let index = selected.firstIndex(of: user) {
            selected.remove(at: index)
        } else {
            selected.append(user)
        }
        refreshPeople()
        refreshSummary()
    }

    private func create() {
        guard !trimmedName.isEmpty, !selected.isEmpty else { return }
        onCreate(store.create(name: trimmedName, members: selected))
    }
}

// MARK: - Conversation

private final class ChatsConversationViewController: DKScreenViewController, UITextFieldDelegate {

    private let store: ChatsStore
    private let chatID: String
    private let messageField = UITextField()
    private let sendButton = DKButton(title: "", symbol: "paperplane.fill", height: 40)
    private var viewportHeight: CGFloat = 0

    init(store: ChatsStore, chatID: String) {
        self.store = store
        self.chatID = chatID
        super.init(nibName: nil, bundle: nil)
        title = DK.tr("Rozmowa", "Conversation")
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        content.spacing = 10
        if let chat = store.chat(chatID) { setPinnedTop(makeHeader(chat)) }
        setPinnedBottom(makeComposer())
        refreshSend()
        store.observe(self) { [weak self] in self?.storeChanged() }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // Keeps the newest message in view on first layout and whenever the keyboard resizes the list.
        guard scrollView.bounds.height != viewportHeight else { return }
        viewportHeight = scrollView.bounds.height
        if !scrollView.isTracking { scrollToEnd(animated: false) }
    }

    override func buildContent() -> [UIView] {
        guard let chat = store.chat(chatID) else { return [] }
        var views: [UIView] = [dayDivider()]
        if chat.messages.isEmpty {
            let empty = DKCard(padding: 16, cornerRadius: 16)
            empty.add(DK.label(DK.tr("Brak wiadomości — przywitaj się 👋", "No messages yet — say hello 👋"),
                               size: 12, color: DK.muted, alignment: .center))
            views.append(empty)
        }
        views += chat.messages.map { bubbleRow($0) }
        if store.replying.contains(chatID) {
            let typing = DK.label(DK.tr("Pisze…", "Typing…"), size: 12, color: DK.muted, lines: 1)
            views.append(aligned(ChatsBubbleView(mine: false, content: typing), trailing: false))
        }
        return views
    }

    private func storeChanged() {
        guard let chat = store.chat(chatID) else {
            if navigationController?.topViewController === self {
                navigationController?.popViewController(animated: true)
            }
            return
        }
        setPinnedTop(makeHeader(chat))
        rebuild()
        refreshSend()
        view.layoutIfNeeded()
        scrollToEnd(animated: true)
    }

    private func scrollToEnd(animated: Bool) {
        scrollView.layoutIfNeeded()
        let inset = scrollView.adjustedContentInset
        let end = scrollView.contentSize.height + inset.bottom - scrollView.bounds.height
        scrollView.setContentOffset(CGPoint(x: 0, y: max(end, -inset.top)), animated: animated)
    }

    // MARK: Pieces

    private func makeHeader(_ chat: ChatsChat) -> UIView {
        let name = DK.label(chat.name, size: 14, weight: .bold, lines: 1)
        let members = DK.label(chat.members.joined(separator: ", "), size: 11, color: DK.green, lines: 1)
        let more = ChatsUI.moreButton(size: 34, label: DK.tr("Opcje czatu", "Chat options")) { [weak self] in
            guard let self = self else { return }
            ChatsActions.showOptions(for: self.chatID, store: self.store, from: self, includesRemoveContact: false)
        }
        let card = DKCard(padding: 12)
        card.add(DK.hstack([ChatsUI.avatars(chat.members, size: 36, showsOverflow: false), DK.vstack([name, members], spacing: 0), more]))
        return card
    }

    private func dayDivider() -> UIView {
        func line() -> UIView {
            let view = UIView()
            view.backgroundColor = DK.line
            view.translatesAutoresizingMaskIntoConstraints = false
            view.heightAnchor.constraint(equalToConstant: 1).isActive = true
            return view
        }
        let leading = line()
        let trailing = line()
        let row = DK.hstack([leading, DKBadge(DK.tr("DZIŚ", "TODAY"), color: DK.muted, background: DK.tile), trailing], spacing: 12)
        leading.widthAnchor.constraint(equalTo: trailing.widthAnchor).isActive = true
        return row
    }

    private func bubbleRow(_ message: ChatsMessage) -> UIView {
        let mine = message.fromMe
        var lines: [UIView] = []
        if !mine {
            lines.append(DK.label(message.from, size: 11, weight: .bold, color: DK.blue, lines: 1))
        }
        lines.append(DK.label(message.text, size: 13, color: mine ? .white : DK.text))

        let time = DK.label(message.time, size: 10, color: mine ? UIColor.white.withAlphaComponent(0.8) : DK.faint, lines: 1)
        var meta: [UIView] = [DK.spacer(), time]
        if mine {
            // SF Symbols has no double check mark: two overlapping ticks stand in for lucide's CheckCheck.
            let ticks = (0..<2).map { _ in DK.icon("checkmark", size: 8, color: .white, weight: .bold) }
            meta.append(DK.hstack(ticks, spacing: -5))
        }
        lines.append(DK.hstack(meta, spacing: 4))
        return aligned(ChatsBubbleView(mine: mine, content: DK.vstack(lines, spacing: 3)), trailing: mine)
    }

    /// Pins a bubble to one side of a full-width row and caps it at 80% of the width.
    private func aligned(_ bubble: UIView, trailing: Bool) -> UIView {
        let row = UIView()
        bubble.translatesAutoresizingMaskIntoConstraints = false
        row.addSubview(bubble)
        NSLayoutConstraint.activate([
            bubble.topAnchor.constraint(equalTo: row.topAnchor),
            bubble.bottomAnchor.constraint(equalTo: row.bottomAnchor),
            bubble.widthAnchor.constraint(lessThanOrEqualTo: row.widthAnchor, multiplier: 0.8),
            trailing ? bubble.trailingAnchor.constraint(equalTo: row.trailingAnchor)
                     : bubble.leadingAnchor.constraint(equalTo: row.leadingAnchor)
        ])
        return row
    }

    // MARK: Composer

    private func makeComposer() -> UIView {
        messageField.attributedPlaceholder = NSAttributedString(
            string: DK.tr("Wpisz wiadomość", "Enter message"),
            attributes: [.foregroundColor: DK.faint, .font: DK.font(13, .medium)]
        )
        messageField.font = DK.font(13, .medium)
        messageField.textColor = DK.ink
        messageField.returnKeyType = .send
        messageField.enablesReturnKeyAutomatically = true
        messageField.delegate = self
        messageField.addAction(UIAction { [weak self] _ in self?.refreshSend() }, for: .editingChanged)

        sendButton.layer.cornerRadius = 20
        sendButton.layer.masksToBounds = true
        sendButton.widthAnchor.constraint(equalToConstant: 40).isActive = true
        sendButton.accessibilityLabel = DK.tr("Wyślij wiadomość", "Send message")
        sendButton.onTap = { [weak self] in self?.send() }

        let bar = DK.padded(DK.hstack([messageField, sendButton], alignment: .fill), UIEdgeInsets(top: 6, left: 16, bottom: 6, right: 6))
        bar.backgroundColor = .white
        bar.layer.cornerRadius = 26
        ChatsUI.applyCardShadow(to: bar.layer)
        return bar
    }

    private var draft: String {
        (messageField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func refreshSend() {
        sendButton.isEnabled = !draft.isEmpty && !store.replying.contains(chatID)
    }

    private func send() {
        let text = draft
        guard !text.isEmpty, !store.replying.contains(chatID) else { return }
        messageField.text = ""
        store.send(text, in: chatID)
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        send()
        return false
    }
}

// MARK: - Bubble

/// Message bubble with 16pt corners and a 6pt corner at the bottom on the sender's side:
/// brand gradient for my messages, white with the card shadow for everyone else.
private final class ChatsBubbleView: UIView {

    private let mine: Bool
    private let shape = CAShapeLayer()
    private let gradient: CAGradientLayer?

    init(mine: Bool, content: UIView) {
        self.mine = mine
        gradient = mine ? DK.gradientLayer() : nil
        super.init(frame: .zero)
        if let gradient = gradient {
            gradient.mask = shape
            layer.addSublayer(gradient)
        } else {
            shape.fillColor = UIColor.white.cgColor
            ChatsUI.applyCardShadow(to: shape)
            layer.addSublayer(shape)
        }
        content.translatesAutoresizingMaskIntoConstraints = false
        addSubview(content)
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: topAnchor, constant: 10),
            content.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10),
            content.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            content.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let path = outline()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        gradient?.frame = bounds
        shape.frame = bounds
        shape.path = path
        if gradient == nil { shape.shadowPath = path }
        CATransaction.commit()
    }

    private func outline() -> CGPath {
        let rect = bounds
        let radius = min(16, rect.height / 2)
        let tail = min(6, radius)
        // Clockwise from the top-left corner; `addArc` draws the connecting edges itself.
        let radii = [radius, radius, mine ? tail : radius, mine ? radius : tail]
        let centers = [
            CGPoint(x: rect.minX + radii[0], y: rect.minY + radii[0]),
            CGPoint(x: rect.maxX - radii[1], y: rect.minY + radii[1]),
            CGPoint(x: rect.maxX - radii[2], y: rect.maxY - radii[2]),
            CGPoint(x: rect.minX + radii[3], y: rect.maxY - radii[3])
        ]
        let path = UIBezierPath()
        for corner in 0..<4 {
            let start = CGFloat.pi * (1 + CGFloat(corner) / 2)
            path.addArc(withCenter: centers[corner], radius: radii[corner], startAngle: start, endAngle: start + .pi / 2, clockwise: true)
        }
        path.close()
        return path.cgPath
    }
}
