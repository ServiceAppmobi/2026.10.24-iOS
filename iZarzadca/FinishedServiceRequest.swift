//
//  FinishedServiceRequest.swift
//  iZarzadca
//

import Foundation
import SwiftyJSON

class FinishedServiceRequest {
    let rating: Int
    let opinion: String
    let lat: Double
    let lng: Double
    let id: String
    let serviceName: String

    init(_ json: JSON) {
        self.rating = json["rating"].intValue
        self.opinion = json["opinion"].stringValue
        self.lat = AndroidMapHelper.parseCoordinate(json, keys: ["lat", "latitude", "Lat", "Latitude"])
        self.lng = AndroidMapHelper.parseCoordinate(json, keys: ["lng", "longitude", "Lng", "Longitude"])
        self.id = json["id"].stringValue
        self.serviceName = json["serviceName"].stringValue
    }
}
