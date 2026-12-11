//
//  VotingViewController.swift
//  ServiceApp — "Voting" module: community polls (results, single choice, multiple choice).
//

import UIKit

// MARK: - Model

private enum VotingKind {
    case finished, single, multiple
}

private enum VotingFilter: Int, CaseIterable {
    case all, active, finished

    var title: String {
        switch self {
        case .all: return DK.tr("Wszystkie", "All")
        case .active: return DK.tr("Aktywne", "Active")
        case .finished: return DK.tr("Zakończone", "Finished")
        }
    }
}

private struct VotingOption {
    let title: String
    let percent: Int
    /// Fill of the result bar; `nil` uses the brand gradient.
    let tint: UIColor?
}

private struct VotingPoll {
    let id: Int
    let name: String
    let kind: VotingKind
    /// Question of a finished poll, or the hint of an open one.
    let detail: String
    let options: [VotingOption]
    /// Voters before the user's own vote; `nil` when the poll does not show the number.
    let voters: Int?
    /// Indices of the chosen options, in the order they were picked.
    var picked: [Int] = []
    var isDone = false

    static func samples() -> [VotingPoll] {
        let yes = DK.tr("Tak", "Yes")
        let no = DK.tr("Nie", "No")
        return [
            VotingPoll(id: 1, name: DK.tr("Nazwa głosowania #1", "Voting name #1"), kind: .finished,
                       detail: DK.tr("Treść pytania?", "Question body?"),
                       options: [VotingOption(title: yes, percent: 25, tint: DK.blue),
                                 VotingOption(title: no, percent: 75, tint: DK.faint)],
                       voters: 165),
            VotingPoll(id: 2, name: DK.tr("Nazwa głosowania #2", "Voting name #2"), kind: .single,
                       detail: DK.tr("Możesz wybrać tylko jeden wariant", "You can choose only one variant"),
                       options: [VotingOption(title: yes, percent: 60, tint: DK.blue),
                                 VotingOption(title: no, percent: 40, tint: DK.blue)],
                       voters: 165),
            VotingPoll(id: 3, name: DK.tr("Nazwa głosowania #3", "Voting name #3"), kind: .multiple,
                       detail: DK.tr("Możesz wybrać kilka wariantów", "You can choose several variants"),
                       options: [VotingOption(title: DK.tr("Odpowiedź #1", "Answer#1"), percent: 45, tint: nil),
                                 VotingOption(title: DK.tr("Odpowiedź #2", "Answer#2"), percent: 35, tint: nil),
                                 VotingOption(title: DK.tr("Odpowiedź #3", "Answer#3"), percent: 20, tint: nil)],
                       voters: nil)
        ]
    }
}

// MARK: - Screen

final class VotingViewController: DKScreenViewController {

    private var polls = VotingPoll.samples()
    private var filter = VotingFilter.all

    /// Polls whose result bars start empty on the next `buildContent()` and then grow to their value.
    private var pollsToAnimate: Set<Int> = []
    private var pendingBars: [(bar: DKProgressBar, target: CGFloat)] = []

    init() {
        super.init(nibName: nil, bundle: nil)
        title = DK.tr("Głosowania", "Voting")
        pollsToAnimate = Set(polls.map { $0.id })
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        playBars()
    }

    // MARK: Content

    override func buildContent() -> [UIView] {
        pendingBars.removeAll()

        let count = polls.count
        let heading = DK.sectionTitle(DK.tr("Głosowania", "Voting"),
                                      subtitle: DK.trf("%1$@ głosowania", "%1$@ votings", "\(count)"))

        let chips = DKChipBar(titles: VotingFilter.allCases.map { $0.title }, selectedIndex: filter.rawValue)
        chips.onChange = { [weak self] index in
            guard let self = self, let picked = VotingFilter(rawValue: index) else { return }
            self.filter = picked
            self.rebuild()
        }
        // As in the prototype, the filter is informational: all polls stay on screen.
        let summary = DK.label(
            DK.trf("Wyświetlane wszystkie %1$@ głosowania · Filtr: %2$@", "Showing all %1$@ votings · Filter: %2$@", "\(count)", "\(filter.title)"),
            size: 11, color: DK.muted)

        let refresh = DKButton(title: DK.tr("Odśwież", "Refresh"), symbol: "arrow.clockwise", style: .outline)
        refresh.onTap = { [weak self] in self?.refreshList() }

        var views: [UIView] = [heading, DK.vstack([chips, summary], spacing: 8)]
        views += polls.map { card(for: $0) }
        views.append(DK.padded(refresh, UIEdgeInsets(top: 4, left: 0, bottom: 0, right: 0)))
        return views
    }

    private func card(for poll: VotingPoll) -> UIView {
        let card = DKCard(padding: 16, spacing: 12)
        card.add(header(for: poll))

        let animated = pollsToAnimate.contains(poll.id)
        switch poll.kind {
        case .finished:
            card.add(DK.vstack(poll.options.map { resultRow($0, animated: animated) }, spacing: 12))
        case .single, .multiple:
            card.add(poll.isDone ? resultsBlock(for: poll, animated: animated) : choiceBlock(for: poll))
        }
        return card
    }

    private func header(for poll: VotingPoll) -> UIView {
        let badge: DKBadge
        switch poll.kind {
        case .finished:
            badge = DKBadge(DK.tr("Wyniki", "Results").uppercased(), color: DK.muted, background: DK.tile)
        case .single:
            badge = DKBadge(DK.tr("Jednokrotny wybór", "Single choice").uppercased())
        case .multiple:
            badge = DKBadge(DK.tr("Wielokrotny wybór", "Multiple choice").uppercased())
        }
        let name = DK.label(poll.name, size: 15, weight: .bold)
        var lines: [UIView] = [DK.hstack([name, badge], spacing: 8, alignment: .top)]

        if poll.kind == .finished {
            lines.append(DK.label(poll.detail, size: 13, weight: .semibold, color: DK.text))
            if let voters = poll.voters {
                let text = NSMutableAttributedString(
                    string: DK.tr("Liczba głosujących: ", "Number of voters: "),
                    attributes: [.font: DK.font(12), .foregroundColor: DK.muted])
                text.append(NSAttributedString(
                    string: "\(voters)",
                    attributes: [.font: DK.font(12, .bold), .foregroundColor: DK.ink]))
                let votersLabel = UILabel()
                votersLabel.attributedText = text
                lines.append(DK.hstack([DK.icon("person.2", size: 12, color: DK.muted), votersLabel], spacing: 6))
            }
        } else {
            lines.append(DK.label(poll.detail, size: 12, weight: .semibold, color: DK.muted))
        }
        return DK.vstack(lines, spacing: 4)
    }

    /// Options to pick from plus the "Vote" button.
    private func choiceBlock(for poll: VotingPoll) -> UIView {
        let isMultiple = poll.kind == .multiple
        var views: [UIView] = poll.options.enumerated().map { index, option in
            let row = VotingOptionRow(title: option.title, isMultiple: isMultiple, isChecked: poll.picked.contains(index))
            row.onTap = { [weak self] in self?.toggle(option: index, inPoll: poll.id) }
            return row
        }

        let canVote = !poll.picked.isEmpty
        var voteTitle = DK.tr("Głosuj", "Vote")
        if isMultiple && canVote {
            voteTitle += DK.trf(" (wybrano: %1$@)", " (%1$@ selected)", "\(poll.picked.count)")
        }
        let vote = DKButton(title: voteTitle,
                            style: canVote ? .primary : .soft(tint: .white, background: DK.chevron),
                            height: 48, fontSize: 13)
        // Not `isEnabled = false`: the kit would dim the button, the design keeps it solid grey.
        vote.isUserInteractionEnabled = canVote
        vote.accessibilityTraits = canVote ? .button : [.button, .notEnabled]
        vote.onTap = { [weak self] in self?.submit(pollID: poll.id) }
        views.append(vote)

        if !isMultiple {
            views.append(DK.label(
                DK.tr("Wybierz jedną opcję, aby odblokować głosowanie.", "Select one option to enable Vote."),
                size: 11, color: DK.faint, alignment: .center))
        }
        return DK.vstack(views, spacing: 8)
    }

    /// Shown after voting: the user's choice, result bars and the reset action.
    private func resultsBlock(for poll: VotingPoll, animated: Bool) -> UIView {
        let chosen = poll.picked.map { poll.options[$0].title }.joined(separator: ", ")
        let summary = poll.kind == .multiple
            ? DK.trf("Twoje wybory: %1$@ · Głos policzony", "Your choices: %1$@ · Vote counted", "\(chosen)")
            : DK.trf("Twój wybór: %1$@ · Głos policzony", "Your choice: %1$@ · Vote counted", "\(chosen)")
        let banner = DK.padded(DK.label(summary, size: 12, weight: .bold, color: DK.green),
                               UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12))
        banner.backgroundColor = DK.greenSoft
        banner.layer.cornerRadius = 12

        var views: [UIView] = [banner]
        views += poll.options.map { resultRow($0, animated: animated) }

        let voted = DKButton(title: DK.tr("Zagłosowano ✓", "Voted ✓"),
                             style: .soft(tint: DK.green, background: DK.greenSoft), height: 48, fontSize: 13)
        voted.isUserInteractionEnabled = false
        voted.accessibilityTraits = [.button, .notEnabled]
        views.append(voted)

        if let voters = poll.voters {
            views.append(DK.label(
                DK.trf("Liczba głosujących: %1$@ · Twój głos został policzony", "Number of voters: %1$@ · Your vote counted", "\(voters + 1)"),
                size: 11, color: DK.muted, alignment: .center))
        }

        let reset = DKButton(title: DK.tr("Resetuj", "Reset"),
                             style: .soft(tint: DK.ink, background: DK.tile), height: 42, fontSize: 12)
        reset.onTap = { [weak self] in self?.reset(pollID: poll.id) }
        views.append(reset)
        return DK.vstack(views, spacing: 12)
    }

    private func resultRow(_ option: VotingOption, animated: Bool) -> UIView {
        let name = DK.label(option.title, size: 12, weight: .bold)
        let percent = DK.label("\(option.percent)%", size: 12, weight: .bold, lines: 1, alignment: .right)
        percent.setContentHuggingPriority(.required, for: .horizontal)
        percent.setContentCompressionResistancePriority(.required, for: .horizontal)

        let target = CGFloat(option.percent) / 100
        let bar = DKProgressBar(progress: animated ? 0 : target, tint: option.tint, height: 10)
        if animated {
            pendingBars.append((bar: bar, target: target))
        }
        return DK.vstack([DK.hstack([name, percent], spacing: 8, alignment: .firstBaseline), bar], spacing: 6)
    }

    // MARK: Actions

    private func toggle(option: Int, inPoll pollID: Int) {
        guard let index = polls.firstIndex(where: { $0.id == pollID }), !polls[index].isDone else { return }
        if polls[index].kind == .multiple {
            if let position = polls[index].picked.firstIndex(of: option) {
                polls[index].picked.remove(at: position)
            } else {
                polls[index].picked.append(option)
            }
        } else {
            polls[index].picked = [option]
        }
        rebuild()
    }

    private func submit(pollID: Int) {
        guard let index = polls.firstIndex(where: { $0.id == pollID }), !polls[index].picked.isEmpty else { return }
        polls[index].isDone = true
        pollsToAnimate = [pollID]
        rebuild()
        playBars()
        toast(DK.tr("Głos policzony", "Vote counted"))
    }

    private func reset(pollID: Int) {
        guard let index = polls.firstIndex(where: { $0.id == pollID }) else { return }
        polls[index].isDone = false
        polls[index].picked = []
        rebuild()
    }

    private func refreshList() {
        pollsToAnimate = Set(polls.map { $0.id })
        rebuild()
        playBars()
        toast(DK.tr("Lista odświeżona", "List refreshed"))
    }

    /// Grows the bars created empty by the last `buildContent()`.
    private func playBars() {
        // Off screen the kit would set the bars without animating, so keep them for `viewDidAppear`.
        guard view.window != nil else { return }
        pollsToAnimate.removeAll()
        guard !pendingBars.isEmpty else { return }
        let bars = pendingBars
        pendingBars.removeAll()
        // Commit the empty state first, otherwise there is nothing to animate from.
        view.layoutIfNeeded()
        bars.forEach { $0.bar.progress = $0.target }
    }
}

// MARK: - Option row

/// Selectable answer: radio mark for single choice, checkbox for multiple choice.
private final class VotingOptionRow: UIControl {

    var onTap: (() -> Void)?

    init(title: String, isMultiple: Bool, isChecked: Bool) {
        super.init(frame: .zero)
        backgroundColor = isChecked ? DK.blueSoft : .white
        layer.cornerRadius = 16
        layer.borderWidth = 1
        layer.borderColor = (isChecked ? DK.blue : DK.line).cgColor

        let mark = UIView()
        mark.layer.borderWidth = 2
        mark.layer.borderColor = (isChecked ? DK.blue : DK.chevron).cgColor
        mark.layer.cornerRadius = isMultiple ? 6 : 10
        mark.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            mark.widthAnchor.constraint(equalToConstant: 20),
            mark.heightAnchor.constraint(equalToConstant: 20)
        ])

        if isChecked {
            let inner: UIView
            if isMultiple {
                mark.backgroundColor = DK.blue
                inner = DK.icon("checkmark", size: 10, color: .white, weight: .bold)
            } else {
                inner = UIView()
                inner.backgroundColor = DK.blue
                inner.layer.cornerRadius = 5
                NSLayoutConstraint.activate([
                    inner.widthAnchor.constraint(equalToConstant: 10),
                    inner.heightAnchor.constraint(equalToConstant: 10)
                ])
            }
            inner.translatesAutoresizingMaskIntoConstraints = false
            mark.addSubview(inner)
            NSLayoutConstraint.activate([
                inner.centerXAnchor.constraint(equalTo: mark.centerXAnchor),
                inner.centerYAnchor.constraint(equalTo: mark.centerYAnchor)
            ])
        }

        let row = DK.hstack([mark, DK.label(title, size: 14, weight: .bold)], spacing: 12)
        row.isUserInteractionEnabled = false
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: topAnchor, constant: 14),
            row.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -14),
            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14)
        ])

        isAccessibilityElement = true
        accessibilityLabel = title
        accessibilityTraits = isChecked ? [.button, .selected] : .button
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
