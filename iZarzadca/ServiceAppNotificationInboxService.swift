import Foundation
import UIKit
import Alamofire
import SwiftyJSON

struct ServiceAppNotificationInboxItem {
    let id: String
    let title: String
    let message: String
    let language: String
    let deepLink: String
    let createdUtc: Date?
    let isRead: Bool

    init(_ json: JSON) {
        id = json["id"].stringValue
        title = json["title"].stringValue
        message = json["message"].stringValue
        language = json["language"].stringValue
        deepLink = json["deepLink"].stringValue
        isRead = json["isRead"].boolValue
        let formatter = ISO8601DateFormatter()
        createdUtc = formatter.date(from: json["createdUtc"].stringValue)
    }
}

struct ServiceAppNotificationInbox {
    let unreadCount: Int
    let items: [ServiceAppNotificationInboxItem]

    init(_ json: JSON) {
        unreadCount = json["unreadCount"].intValue
        items = json["items"].arrayValue.map(ServiceAppNotificationInboxItem.init)
    }
}

/// Authenticated API client for the persistent, CRM-backed ServiceApp inbox.
/// The caller owns presentation, refresh, unread badge and read-state UI.
final class ServiceAppNotificationInboxService {
    static let shared = ServiceAppNotificationInboxService()
    private init() {}

    func fetch(page: Int = 1, pageSize: Int = 30,
               completion: @escaping (Result<ServiceAppNotificationInbox, Error>) -> Void) {
        guard let token = Helper.getToken(),
              let url = IZURL.notificationInboxEndpoint else {
            completion(.failure(NSError(domain: "ServiceAppNotifications", code: 401,
                                         userInfo: [NSLocalizedDescriptionKey: "Authentication required"])))
            return
        }

        AlamofireSessionManager.sharedInstance
            .request(url, method: .get,
                     parameters: ["page": page, "pageSize": pageSize],
                     encoding: URLEncoding.queryString,
                     headers: ["Authorization": token])
            .responseJSON { response in
                guard response.result.isSuccess,
                      let status = response.response?.statusCode,
                      status == 200,
                      let value = response.result.value else {
                    completion(.failure(response.result.error
                        ?? NSError(domain: "ServiceAppNotifications",
                                   code: response.response?.statusCode ?? -1)))
                    return
                }
                completion(.success(ServiceAppNotificationInbox(JSON(value))))
            }
    }

    func markRead(notificationId: String,
                  completion: @escaping (Result<Void, Error>) -> Void) {
        guard let token = Helper.getToken(),
              let url = IZURL.markNotificationReadEndpoint else {
            completion(.failure(NSError(domain: "ServiceAppNotifications", code: 401,
                                         userInfo: [NSLocalizedDescriptionKey: "Authentication required"])))
            return
        }

        AlamofireSessionManager.sharedInstance
            .request(url, method: .post,
                     parameters: ["notificationId": notificationId],
                     encoding: URLEncoding.queryString,
                     headers: ["Authorization": token])
            .responseData { response in
                if let status = response.response?.statusCode, status == 204 {
                    completion(.success(()))
                } else {
                    completion(.failure(response.result.error
                        ?? NSError(domain: "ServiceAppNotifications",
                                   code: response.response?.statusCode ?? -1)))
                }
            }
    }
}


extension ServiceAppNotificationInboxService {
    func presentPromotion(notificationId: String, from presenter: UIViewController) {
        guard UUID(uuidString: notificationId) != nil,
              let token = Helper.getToken(), let inbox = IZURL.notificationInboxEndpoint,
              let base = URL(string: String(describing: inbox))?.deletingLastPathComponent() else { return }
        let headers: HTTPHeaders = ["Authorization": token]
        func showMessage(_ message: String) {
            let alert = UIAlertController(title: "ServiceApp", message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            presenter.present(alert, animated: true)
        }
        AlamofireSessionManager.sharedInstance
            .request(base.appendingPathComponent("GetPromotion"), method: .get,
                     parameters: ["notificationId": notificationId], encoding: URLEncoding.queryString, headers: headers)
            .responseJSON { response in
                DispatchQueue.main.async {
                    guard response.response?.statusCode == 200, let value = response.result.value else {
                        showMessage(response.response?.statusCode == 410 ? NSLocalizedString("Promotion expired", comment: "") : NSLocalizedString("Unable to open promotion. Check your saved address.", comment: ""))
                        return
                    }
                    let data = JSON(value)
                    let start = Date().addingTimeInterval(900)
                    let end = start.addingTimeInterval(3600)
                    let display = DateFormatter()
                    display.dateStyle = .medium
                    display.timeStyle = .short
                    let message = data["message"].stringValue + "\n\n" + data["address"].stringValue + "\n" + display.string(from: start) + " – " + display.string(from: end)
                    let alert = UIAlertController(title: data["title"].stringValue, message: message, preferredStyle: .alert)
                    alert.addTextField { $0.placeholder = NSLocalizedString("Description (optional)", comment: "") }
                    alert.addAction(UIAlertAction(title: NSLocalizedString("Cancel", comment: ""), style: .cancel))
                    alert.addAction(UIAlertAction(title: NSLocalizedString("Request Service", comment: ""), style: .default) { [weak alert] _ in
                        let formatter = ISO8601DateFormatter()
                        let body: Parameters = ["notificationId": notificationId, "startDateTime": formatter.string(from: start),
                                                "endDateTime": formatter.string(from: end), "description": alert?.textFields?.first?.text ?? ""]
                        AlamofireSessionManager.sharedInstance
                            .request(base.appendingPathComponent("RequestPromotion"), method: .post, parameters: body,
                                     encoding: JSONEncoding.default, headers: headers)
                            .responseJSON { result in
                                DispatchQueue.main.async {
                                    let success = result.response?.statusCode == 200 && result.result.value.map { !JSON($0)["orderId"].stringValue.isEmpty } == true
                                    showMessage(success ? NSLocalizedString("Service requested", comment: "") : NSLocalizedString("Unable to request service. Please try again.", comment: ""))
                                }
                            }
                    })
                    presenter.present(alert, animated: true)
                }
            }
    }
}
