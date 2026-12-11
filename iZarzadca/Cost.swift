//
//  Price.swift
//  iZarzadca
//
//  Created by Lukasz Borowko on 05/03/2018.
//  Copyright © 2018 iZarzadca. All rights reserved.
//

import Foundation
import SwiftyJSON

struct Cost {
    var price: Double?
    var currency: String?
    
    init (_ json: JSON) {
        self.price = json["price"].double
        self.currency = json["currency"].string
    }
}
