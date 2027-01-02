import UIKit

// CRM-managed notifications inbox.

final class NotificationInboxViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    private let tableView = UITableView(frame: .zero, style: .plain)
    private let refreshControl = UIRefreshControl()
    private let emptyLabel = UILabel()
    private var notifications: [ServiceAppNotificationInboxItem] = []
    private var unreadCount = 0

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = DK.surface
        title = DK.tr("Powiadomienia", "Notifications")
        setupTable()
        loadNotifications()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        loadNotifications()
    }

    private func setupTable() {
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.backgroundColor = DK.surface
        tableView.separatorStyle = .none
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 112
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "notificationCell")

        refreshControl.tintColor = DK.blue
        refreshControl.addTarget(self, action: #selector(refresh), for: .valueChanged)
        tableView.refreshControl = refreshControl

        emptyLabel.text = DK.tr("Brak powiadomień.", "No notifications yet.")
        emptyLabel.textColor = DK.muted
        emptyLabel.textAlignment = .center
        emptyLabel.font = ServiceTheme.regularFont(15)
        emptyLabel.numberOfLines = 0
        emptyLabel.isHidden = true
        emptyLabel.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(tableView)
        view.addSubview(emptyLabel)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            emptyLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            emptyLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 28),
            emptyLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -28)
        ])
    }

    @objc private func refresh() {
        loadNotifications()
    }

    private func loadNotifications() {
        ServiceAppNotificationInboxService.shared.fetch(page: 1, pageSize: 50) { [weak self] result in
            guard let self else { return }
            DispatchQueue.main.async {
                self.refreshControl.endRefreshing()
                switch result {
                case .success(let inbox):
                    self.notifications = inbox.items
                    self.unreadCount = inbox.unreadCount
                    self.title = self.unreadCount > 0
                        ? "\(ServiceAppI18n.tr("notifications_title")) (\(self.unreadCount))"
                        : ServiceAppI18n.tr("notifications_title")
                    self.emptyLabel.isHidden = !self.notifications.isEmpty
                    self.tableView.reloadData()
                case .failure:
                    self.emptyLabel.text = DK.tr("Nie udało się pobrać powiadomień.", "Could not load notifications.")
                    self.emptyLabel.isHidden = false
                }
            }
        }
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        notifications.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "notificationCell", for: indexPath)
        let item = notifications[indexPath.row]
        var content = cell.defaultContentConfiguration()
        content.text = item.title
        content.secondaryText = item.message
        content.textProperties.font = ServiceTheme.boldFont(15)
        content.textProperties.color = DK.ink
        content.secondaryTextProperties.font = ServiceTheme.regularFont(14)
        content.secondaryTextProperties.color = DK.muted
        content.secondaryTextProperties.numberOfLines = 0
        if let date = item.createdUtc {
            let formatter = DateFormatter()
            formatter.locale = Locale.current
            formatter.dateStyle = .medium
            formatter.timeStyle = .short
            content.secondaryText = "\(item.message)\n\(formatter.string(from: date))"
        }
        cell.contentConfiguration = content
        cell.backgroundColor = item.isRead ? .white : DK.blueSoft
        cell.selectionStyle = .default
        cell.accessoryType = item.isRead ? .none : .detailButton
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let item = notifications[indexPath.row]
        guard !item.isRead else {
            openDeepLinkIfSupported(item.deepLink, notificationId: item.id)
            return
        }
        ServiceAppNotificationInboxService.shared.markRead(notificationId: item.id) { [weak self] _ in
            DispatchQueue.main.async {
                self?.loadNotifications()
                self?.openDeepLinkIfSupported(item.deepLink, notificationId: item.id)
            }
        }
    }

    private func openDeepLinkIfSupported(_ value: String, notificationId: String) {
        if value.hasPrefix("serviceapp://promotion/") {
            ServiceAppNotificationInboxService.shared.presentPromotion(notificationId: notificationId, from: self)
            return
        }
        guard let url = URL(string: value),
              ["https", "http"].contains(url.scheme?.lowercased() ?? "") else { return }
        UIApplication.shared.open(url)
    }
}
