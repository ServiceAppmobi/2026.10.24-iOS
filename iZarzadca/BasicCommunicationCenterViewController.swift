import UIKit

/// Basic-tier property-manager communication hub.
/// Uses the same Poppins typography and Material 3 blue palette as ServiceApp.
final class BasicCommunicationCenterViewController: UIViewController {

    private let modules: [(String, String, String)] = [
        ("megaphone.fill", "Ogłoszenia", "Publikuj informacje dla mieszkańców"),
        ("paperplane.fill", "Wysyłanie wiadomości", "InApp, e-mail, SMS i WhatsApp"),
        ("folder.fill", "Dokumenty wspólnoty", "Udostępniaj regulaminy i pliki"),
        ("clock.arrow.circlepath", "Historia komunikacji", "Sprawdzaj status wysyłek"),
        ("tray.full.fill", "Zgłoszenia mieszkańców", "Odpowiadaj i aktualizuj statusy"),
        ("person.crop.circle.badge.checkmark", "Samoobsługa mieszkańca", "Kieruj do właściwych funkcji aplikacji")
    ]

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Centrum komunikacji"
        view.backgroundColor = ServiceTheme.m3Background
        buildScreen()
    }

    private func buildScreen() {
        let scroll = UIScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        let content = UIStackView()
        content.axis = .vertical
        content.spacing = 14
        content.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(content)
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 20),
            content.leadingAnchor.constraint(equalTo: scroll.frameLayoutGuide.leadingAnchor, constant: 18),
            content.trailingAnchor.constraint(equalTo: scroll.frameLayoutGuide.trailingAnchor, constant: -18),
            content.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -24)
        ])

        let heading = UILabel()
        heading.text = "Komunikacja z mieszkańcami"
        heading.font = ServiceTheme.boldFont(20)
        heading.textColor = ServiceTheme.m3OnSurface
        heading.numberOfLines = 0
        content.addArrangedSubview(heading)

        let subtitle = UILabel()
        subtitle.text = "Podstawowe narzędzia Zarządcy dostępne w pakiecie Basic."
        subtitle.font = ServiceTheme.regularFont(13)
        subtitle.textColor = ServiceTheme.m3OnSurfaceVariant
        subtitle.numberOfLines = 0
        content.addArrangedSubview(subtitle)

        for module in modules {
            let card = ServiceTheme.makeMaterialCard(cornerRadius: 18)
            card.layer.borderWidth = 1
            card.layer.borderColor = ServiceTheme.m3Outline.withAlphaComponent(0.55).cgColor
            let icon = UIImageView(image: UIImage(systemName: module.0))
            icon.tintColor = ServiceTheme.m3Primary
            icon.contentMode = .scaleAspectFit
            icon.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([icon.widthAnchor.constraint(equalToConstant: 25), icon.heightAnchor.constraint(equalToConstant: 25)])

            let titleLabel = UILabel()
            titleLabel.text = module.1
            titleLabel.font = ServiceTheme.semiboldFont(14)
            titleLabel.textColor = ServiceTheme.m3OnSurface
            titleLabel.numberOfLines = 0

            let detail = UILabel()
            detail.text = module.2
            detail.font = ServiceTheme.regularFont(12)
            detail.textColor = ServiceTheme.m3OnSurfaceVariant
            detail.numberOfLines = 0

            let labels = UIStackView(arrangedSubviews: [titleLabel, detail])
            labels.axis = .vertical
            labels.spacing = 3
            let row = UIStackView(arrangedSubviews: [icon, labels])
            row.axis = .horizontal
            row.alignment = .center
            row.spacing = 14
            row.translatesAutoresizingMaskIntoConstraints = false
            card.addSubview(row)
            NSLayoutConstraint.activate([
                row.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
                row.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16),
                row.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
                row.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16)
            ])
            content.addArrangedSubview(card)
        }
    }
}
