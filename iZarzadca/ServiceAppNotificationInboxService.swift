import Foundation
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
