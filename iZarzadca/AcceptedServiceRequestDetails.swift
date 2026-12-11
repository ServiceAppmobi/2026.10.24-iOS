//
//  AcceptedServiceRequestDetails.swift
//  iZarzadca
//

import Foundation
import SwiftyJSON

class AcceptedServiceRequestDetails {
    let id: String
    let name: String
    let lastname: String
    let email: String
    let phone: String
    var photos: [String?] = []
    let issueDescription: String
    var startDateTime: Date? = nil
    var endDateTime: Date? = nil
    let number: String
    let street: String
    let postalCode: String
    let city: String
    let country: String
    let serviceName: String
    let lat: Double
    let lng: Double

    private static func pickString(_ json: JSON, keys: [String]) -> String {
        if let dict = json.dictionary {
            for k in keys {
                if let val = dict[k], val != .null {
                    let s = val.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !s.isEmpty { return s }
                }
            }
            let lower = Dictionary(uniqueKeysWithValues: dict.map { ($0.key.lowercased(), $0.value) })
            for k in keys {
                if let val = lower[k.lowercased()], val != .null {
                    let s = val.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !s.isEmpty { return s }
                }
            }
        }
        return ""
    }

    private static func parseServerDate(_ raw: String) -> Date? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let formats = [
            Constants.DefaultDateTimeFormat,
            Constants.DefaultDateTimeFormat2,
            "yyyy-MM-dd'T'HH:mm:ss",
            "yyyy-MM-dd'T'HH:mm:ss.SSS",
            "yyyy-MM-dd'T'HH:mm:ssZ",
            "yyyy-MM-dd'T'HH:mm:ss.SSSZ",
            "yyyy-MM-dd'T'HH:mm:ssXXXXX",
            "yyyy-MM-dd'T'HH:mm:ss.SSSXXXXX",
            "dd.MM.yyyy HH:mm:ss",
            "dd.MM.yyyy HH:mm",
            "yyyy-MM-dd HH:mm"
        ]
        for fmt in formats {
            if let d = Helper.dateFormat(fmt).date(from: trimmed) {
                return d
            }
        }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = iso.date(from: trimmed) { return d }
        iso.formatOptions = [.withInternetDateTime]
        return iso.date(from: trimmed)
    }

    init(_ json: JSON) {
        self.photos = json["photos"].arrayValue.map { $0.string }
        self.name = Self.pickString(json, keys: ["name", "firstName", "customerName"])
        self.lastname = Self.pickString(json, keys: ["lastname", "lastName", "surname", "customerLastName"])
        self.email = Self.pickString(json, keys: ["email", "customerEmail"])
        self.phone = Self.pickString(json, keys: ["phone", "phoneNumber", "customerPhone", "phoneNo", "mobile", "telephone", "tel"])
        self.id = Self.pickString(json, keys: ["id", "orderId", "serviceRequestId"])
        self.issueDescription = Self.pickString(json, keys: ["issueDescription", "description"])

        let startRaw = Self.pickString(json, keys: ["startDateTime", "startDate", "fromDate"])
        self.startDateTime = Self.parseServerDate(startRaw)

        let endRaw = Self.pickString(json, keys: ["endDateTime", "endDate", "toDate"])
        self.endDateTime = Self.parseServerDate(endRaw)

        self.street = Self.pickString(json, keys: ["street"])
        self.number = Self.pickString(json, keys: ["number", "houseNumber", "buildingNumber"])
        self.postalCode = Self.pickString(json, keys: ["postalCode", "zipCode"])
        self.city = Self.pickString(json, keys: ["city"])
        self.country = Self.pickString(json, keys: ["country"])
        self.serviceName = Self.pickString(json, keys: ["serviceName", "categoryName"])
        self.lat = AndroidMapHelper.parseCoordinate(json, keys: ["lat", "latitude", "Lat", "Latitude"])
        self.lng = AndroidMapHelper.parseCoordinate(json, keys: ["lng", "longitude", "Lng", "Longitude"])
    }
}
