//
//  Swift5Compat.swift
//  ServiceApp
//
//  Swift 4 / Alamofire 4 -> Swift 5 / Alamofire 5 compatibility shims.
//

import Foundation
import UIKit
import Alamofire

// MARK: - Alamofire 5 Session Wrapper (Alamofire 4 API compatibility)

final class ServiceAppSession {
    let session: Session

    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 60
        config.timeoutIntervalForResource = 60
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.urlCache = nil
        var defaultHeaders = HTTPHeaders.default.dictionary
        defaultHeaders["culture"] = Helper.culture
        defaultHeaders["Api-Key"] = Constants.APIKey
        config.httpAdditionalHeaders = defaultHeaders
        self.session = Session(configuration: config)
    }

    private func mergedHeaders(_ headers: HTTPHeaders?) -> HTTPHeaders {
        var result = HTTPHeaders.default
        result.update(name: "culture", value: Helper.culture)
        result.update(name: "Api-Key", value: Constants.APIKey)
        if let headers = headers {
            for header in headers {
                result.update(header)
            }
        }
        return result
    }

    @discardableResult
    func request(
        _ convertible: URLConvertible,
        method: HTTPMethod = .get,
        parameters: Parameters? = nil,
        encoding: ParameterEncoding = URLEncoding.default,
        headers: [String: String]? = nil
    ) -> DataRequest {
        let afHeaders = mergedHeaders(headers.map { HTTPHeaders($0) })
        return session.request(convertible, method: method, parameters: parameters, encoding: encoding, headers: afHeaders)
    }

    @discardableResult
    func request(
        _ convertible: URLConvertible,
        method: HTTPMethod = .get,
        parameters: Parameters? = nil,
        encoding: ParameterEncoding = URLEncoding.default,
        headers: HTTPHeaders?
    ) -> DataRequest {
        let afHeaders = mergedHeaders(headers)
        return session.request(convertible, method: method, parameters: parameters, encoding: encoding, headers: afHeaders)
    }

    @discardableResult
    func upload(
        multipartFormData: @escaping (MultipartFormData) -> Void,
        to convertible: URLConvertible,
        method: HTTPMethod = .post,
        headers: [String: String]? = nil
    ) -> UploadRequest {
        let afHeaders = mergedHeaders(headers.map { HTTPHeaders($0) })
        return session.upload(multipartFormData: multipartFormData, to: convertible, method: method, headers: afHeaders)
    }
}

extension Swift.Result {
    var isSuccess: Bool {
        if case .success = self { return true }
        return false
    }

    var isFailure: Bool {
        return !isSuccess
    }

    var value: Success? {
        if case .success(let v) = self { return v }
        return nil
    }

    var error: Failure? {
        if case .failure(let e) = self { return e }
        return nil
    }
}

// MARK: - String.characters compatibility

extension String {
    var characters: String {
        return self
    }
}

// MARK: - UIKit Swift 4 -> Swift 5 renames

typealias UIViewContentMode = UIView.ContentMode
typealias UITextFieldViewMode = UITextField.ViewMode
typealias UIDatePickerMode = UIDatePicker.Mode
typealias UIControlEvents = UIControl.Event
typealias UIImagePickerControllerSourceType = UIImagePickerController.SourceType
typealias UIBarButtonItemStyle = UIBarButtonItem.Style

let UITableViewAutomaticDimension: CGFloat = UITableView.automaticDimension
let UIApplicationWillEnterForeground: Notification.Name = UIApplication.willEnterForegroundNotification
let NSForegroundColorAttributeName: NSAttributedString.Key = .foregroundColor
let NSFontAttributeName: NSAttributedString.Key = .font

func UIImageJPEGRepresentation(_ image: UIImage, _ compressionQuality: CGFloat) -> Data? {
    return image.jpegData(compressionQuality: compressionQuality)
}

extension UIViewController {
    func addChildViewController(_ childController: UIViewController) {
        self.addChild(childController)
    }

    func removeFromParentViewController() {
        self.removeFromParent()
    }

    func didMove(toParentViewController parent: UIViewController?) {
        self.didMove(toParent: parent)
    }
}

extension UISegmentedControl {
    func setTitleTextAttributes(_ attributes: [AnyHashable: Any]?, for state: UIControl.State) {
        guard let attributes = attributes else {
            self.setTitleTextAttributes(nil as [NSAttributedString.Key: Any]?, for: state)
            return
        }
        var converted: [NSAttributedString.Key: Any] = [:]
        for (k, v) in attributes {
            if let key = k as? NSAttributedString.Key {
                converted[key] = v
            } else if let str = k as? String {
                converted[NSAttributedString.Key(rawValue: str)] = v
            }
        }
        self.setTitleTextAttributes(converted, for: state)
    }
}
