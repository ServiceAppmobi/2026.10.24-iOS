//
//  NotificationContact.swift
//  iZarzadca
//
//  Created by Lukasz Borowko on 20/11/16.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import Foundation
import SwiftyJSON

class NotificationContact {
    
    let name: String
    
    let surname: String
    
    let phone: String
    
    let email: String
    
    var notificationType: String = "1"
    
    init (name:String, surname:String, phone:String, email:String, notificationType:String) {
        
        self.name = name
        
        self.surname = surname
        
        self.phone = phone
        
        self.email = email

        self.notificationType = notificationType
        
    }
}
