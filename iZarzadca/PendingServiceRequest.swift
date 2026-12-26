//
//  PendingServiceRequest.swift
//  iZarzadca
//

import Foundation
import SwiftyJSON

class PendingServiceRequest {
    let distanceToCustomer: String
    let street: String
    let number: String
    let postalCode: String
    let city: String
    let lat: Double
    let lng: Double
    let id: String
    var isPaymentRequired: Bool = false
    let serviceName: String
    var startDateTime: Date? = nil
    var endDateTime: Date? = nil

    init(_ json: JSON) {
        self.distanceToCustomer = json["distanceToCustomer"].stringValue
        self.street = json["street"].stringValue
        self.number = json["number"].stringValue
        self.postalCode = json["postalCode"].stringValue
        self.city = json["city"].stringValue
        self.serviceName = json["serviceName"].stringValue
        self.lat = AndroidMapHelper.parseCoordinate(json, keys: ["lat", "latitude", "Lat", "Latitude"])
        self.lng = AndroidMapHelper.parseCoordinate(json, keys: ["lng", "longitude", "Lng", "Longitude"])
        self.id = json["id"].stringValue
        self.isPaymentRequired = json["isPaymentRequired"].boolValue

        let startRaw = json["startDateTime"].stringValue
        self.startDateTime = Helper.dateFormat(Constants.DefaultDateTimeFormat2).date(from: startRaw)
            ?? Helper.dateFormat(Constants.DefaultDateTimeFormat).date(from: startRaw)

        let endRaw = json["endDateTime"].stringValue
        self.endDateTime = Helper.dateFormat(Constants.DefaultDateTimeFormat2).date(from: endRaw)
            ?? Helper.dateFormat(Constants.DefaultDateTimeFormat).date(from: endRaw)
    }
}
