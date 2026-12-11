//
//  PendingOrderDetaisl.swift
//  iZarzadca
//
//  Created by Lukasz Borowko on 03/11/16.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import Foundation
import SwiftyJSON

class PendingServiceRequestDetails {
    
    var photos: [String?] = []
    
    let issueDescription: String
    
    let id: String
    
    var startDateTime: Date? = nil
    
    var endDateTime: Date? = nil
    
    let street: String
    
    let postalCode: String
    
    let city: String
    
    let country: String
    
    let serviceName: String
    
    init (_ json: JSON) {
        
        self.photos = json["photos"].arrayValue.map { $0.string }
        
        self.id = json["id"].stringValue
        
        self.issueDescription = json["issueDescription"].stringValue

        if let sDateTime = Helper.dateFormat(Constants.DefaultDateTimeFormat).date(from: json["startDateTime"].stringValue) {
            self.startDateTime = sDateTime
        }
        
        if let eDateTime = Helper.dateFormat(Constants.DefaultDateTimeFormat).date(from: json["endDateTime"].stringValue) {
            self.endDateTime = eDateTime
        }
        
        self.street = json["street"].stringValue
        
        self.postalCode = json["postalCode"].stringValue
        
        self.city = json["city"].stringValue
        
        self.country = json["country"].stringValue
        
        self.serviceName = json["serviceName"].stringValue
    }
}


