//
//  AcceptedOrder.swift
//  iZarzadca
//

import Foundation
import SwiftyJSON

class AcceptedOrder {
    let serviceProvider: String
    let number: String
    let id: String
    var startDateTime: Date? = nil
    var endDateTime: Date? = nil
    let street: String
    let postalCode: String
    let city: String
    let country: String
    let serviceName: String
    let phone: String

    init(_ json: JSON) {
        self.id = json["id"].stringValue
        self.serviceProvider = json["serviceProvider"].stringValue
        self.number = json["number"].stringValue

        let startRaw = json["startDateTime"].stringValue
        self.startDateTime = Helper.dateFormat(Constants.DefaultDateTimeFormat).date(from: startRaw)
            ?? Helper.dateFormat(Constants.DefaultDateTimeFormat2).date(from: startRaw)

        let endRaw = json["endDateTime"].stringValue
        self.endDateTime = Helper.dateFormat(Constants.DefaultDateTimeFormat).date(from: endRaw)
            ?? Helper.dateFormat(Constants.DefaultDateTimeFormat2).date(from: endRaw)

        self.street = json["street"].stringValue
        self.postalCode = json["postalCode"].stringValue
        self.city = json["city"].stringValue
        self.country = json["country"].stringValue
        self.serviceName = json["serviceName"].stringValue
        self.phone = json["phone"].string
            ?? json["serviceProviderPhone"].string
            ?? json["providerPhone"].string
            ?? json["phoneNumber"].stringValue
    }
}
