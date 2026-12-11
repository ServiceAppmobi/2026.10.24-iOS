//
//  PendingOrder.swift
//  iZarzadca
//
//  Created by Lukasz Borowko on 03/11/16.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import Foundation
import SwiftyJSON

class PendingOrder {
    
    /** issueDescription: "Gotowanie" */
    let issueDescription: String
    
    /** number: null */
    let number: String
    
    /** id: "e656b289-49a1-e611-9403-0003ff4a1748" */
    let id: String
    
    /** startDateTime: "2016-11-02 23:12:00" */
    var startDateTime: Date? = nil
    
    /** endDateTime: "2016-11-02 23:12:00" */
    var endDateTime: Date? = nil
    
    /** street: "marszalkowska" */
    let street: String
    
    /** postalCode: "00-950" */
    let postalCode: String
    
    /** city: "Warszawa" */
    let city: String
    
    /** country: "" */
    let country: String
    
    /** serviceName: "Gotowanie" */
    let serviceName: String
    
    init (_ json: JSON) {
        
        self.id = json["id"].stringValue
        
        self.issueDescription = json["issueDescription"].stringValue

        self.number = json["number"].stringValue
        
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


