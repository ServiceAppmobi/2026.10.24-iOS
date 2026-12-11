//
//  Company.swift
//  iZarzadca
//
//  Created by Lukasz Borowko on 22/09/16.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import Foundation

class Company {
    var name:String
    var nip:String?
    var description:String?
    var businessArea:BusinessArea
    var service:[Service]
    
    init(name:String, businessArea:BusinessArea, service:[Service]) {
        self.name = name
        self.businessArea = businessArea
        self.service = service
    }
}
