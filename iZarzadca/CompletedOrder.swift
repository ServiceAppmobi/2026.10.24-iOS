//
//  CompletedOrder.swift
//  iZarzadca
//
//  Created by Lukasz Borowko on 03/11/16.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import Foundation
import SwiftyJSON

class FinishedOrder {
    
    /** rating: 5 */
    let rating: Int
    
    /** opinion: "Super" */
    let opinion: String
    
    /** serviceProvider: "Firma usługowa" */
    let serviceProvider: String
    
    /** number: null */
    let number: String
    
    /** id: "442ffcf0-3980-e611-9401-0003ff43b8eb" */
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
    
    /** serviceName: "Sprzątanie" */
    let serviceName: String
    
    init (_ json: JSON) {
        
        self.rating = json["rating"].intValue
        
        self.opinion = json["opinion"].stringValue
        
        self.id = json["id"].stringValue
        
        self.serviceProvider = json["serviceProvider"].stringValue
        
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
