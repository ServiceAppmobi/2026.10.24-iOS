//
//  ServiceProvider.swift
//  iZarzadca
//
//  Created by Borowko, Lukasz on 26.06.2016.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import Foundation

class ServiceProvider {
    var name:String?
    var id:String?
    //var companyNIP:String?
    var service:String?
    var distance:Int?
    var address: Address?
    var rating:String?
    var ratingsNumber:String?
    
    init (name:String?, id:String?, service:String?, distance:Int?, rating:String?, ratingsNumber:String?, address:Address?) {
        self.name = name
        self.id = id
        self.service = service
        self.distance = distance
        self.rating = rating
        self.ratingsNumber = ratingsNumber
        self.address = address
    }
}