//
//  Address.swift
//  iZarzadca
//
//  Created by Borowko, Lukasz on 27.06.2016.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import Foundation
import MapKit

class Address : NSObject, NSCoding {
    var street:String?
    var number:String?
    var city:String?
    var postalCode:String?
    var country:String?
    var countryId:String?
    var coordinates:CLLocationCoordinate2D?
    
    init(street:String? = nil,number:String? = nil, city:String? = nil, postalCode: String? = nil, country:String? = nil, countryId:String? = nil, coordinates:CLLocationCoordinate2D? = nil) {
        self.street = street
        self.number = number
        self.city = city
        self.postalCode = postalCode
        self.country = country
        self.countryId = countryId
        self.coordinates = coordinates
    }
    
    convenience init(from placemark: CLPlacemark) {
        let locality = placemark.locality ?? ""
        let postalCode = placemark.postalCode ?? ""
        let country = placemark.country ?? ""
        let streetName = placemark.thoroughfare ?? ""
        let number = placemark.subThoroughfare ?? ""
        
        self.init(street: streetName, number: number, city: locality, postalCode: postalCode, country: country, countryId: nil, coordinates: placemark.location?.coordinate)
    }
    
    override var description : String {
        let address = "\(street ?? "") \(number ?? "") \(postalCode ?? "") \(city ?? "")"
        var coordinate:String = ""
        if let lat = coordinates?.latitude, let lng = coordinates?.longitude  {
            coordinate = "\(lat), \(lng)"
        }
        
        return "\(address) \(coordinate)"
    }
    
    required convenience init?(coder aDecoder: NSCoder) {
        self.init(
            street: aDecoder.decodeObject(forKey: "street") as? String,
            number: aDecoder.decodeObject(forKey: "number") as? String,
            city: aDecoder.decodeObject(forKey: "city") as? String,
            postalCode: aDecoder.decodeObject(forKey: "postalCode") as? String,
            country: aDecoder.decodeObject(forKey: "country") as? String,
            countryId: aDecoder.decodeObject(forKey: "countryId") as? String,
            coordinates: aDecoder.decodeObject(forKey: "coordinates") as? CLLocationCoordinate2D
        )
    }
    
    func encode(with aCoder: NSCoder) {
        aCoder.encode(self.street, forKey: "street")
        aCoder.encode(self.number, forKey: "number")
        aCoder.encode(self.city, forKey: "city")
        aCoder.encode(self.postalCode, forKey: "postalCode")
        aCoder.encode(self.country, forKey: "country")
        aCoder.encode(self.countryId, forKey: "countryId")
        aCoder.encode(self.coordinates!.longitude, forKey: "longitude")
        aCoder.encode(self.coordinates!.latitude, forKey: "coordinates")
    }
}
