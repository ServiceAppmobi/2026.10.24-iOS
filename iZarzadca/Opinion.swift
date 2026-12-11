//
//  Opinion.swift
//  iZarzadca
//
//  Created by Lukasz Borowko on 05/12/16.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import Foundation
import SwiftyJSON

class Opinion {
    
    let customerName: String
    
    let rating: Int?
    
    let description: String
    
    init (_ json: JSON) {
        
        self.customerName = json["name"].stringValue
        
        self.rating = json["rating"].int
        
        self.description = json["opinion"].stringValue
    }
}

