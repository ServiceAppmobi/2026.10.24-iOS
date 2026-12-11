//
//  PendingOrderDetaisl.swift
//  iZarzadca
//
//  Created by Lukasz Borowko on 03/11/16.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import Foundation
import SwiftyJSON

class FinishedServiceRequestDetails {
    
    var photos: [String?] = []
    
    let issueDescription: String
    
    let id: String
    
    var closedDateTime: Date? = nil
    
    let distanceToCustomer: String

    let street: String
    
    let number: String
    
    let postalCode: String
    
    let city: String
    
    let country: String
    
    let serviceName: String
    
    init (_ json: JSON) {
        
        self.photos = json["photos"].arrayValue.map { $0.string }
        
        self.id = json["id"].stringValue
        
        self.issueDescription = json["issueDescription"].stringValue
        
        if let cDateTime = Helper.dateFormat(Constants.DefaultDateTimeFormat).date(from: json["closedDateTime"].stringValue) {
            self.closedDateTime = cDateTime
        }
        
        self.distanceToCustomer = json["distanceToCustomer"].stringValue
    
        self.street = json["street"].stringValue
        
        self.number = json["number"].stringValue
        
        self.postalCode = json["postalCode"].stringValue
        
        self.city = json["city"].stringValue
        
        self.country = json["country"].stringValue
        
        self.serviceName = json["serviceName"].stringValue
    }
}


