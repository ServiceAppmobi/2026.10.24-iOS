//
//  User.swift
//  iZarzadca
//
//  Created by Borowko, Lukasz on 24.06.2016.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import Foundation
import SwiftyJSON

struct UserProperty {
    static let userId = "userId"
    static let name = "name"
    static let lastname = "lastName"
    static let email = "email"
    static let street = "street"
    static let number = "number"
    static let postalCode = "postalCode"
    static let city = "city"
    static let country = "country"
    static let countryId = "countryId"
    static let phone = "phone"
    static let companyName = "companyName"
    static let nip = "nip"
    static let companyDescription = "companyDescription"
    static let accountType = "accountType"
    static let accountName = "accountName"
    static let companyBusinessAreaId = "companyBusinessAreaId"
    static let companyBusinessArea = "companyBusinessArea"
    static let providedServices = "providedServices"
    static let lng = "lng"
    static let lat = "lat"
    static let creditCard = "creditCard"
    static let image = "image"
}

class User:NSObject, NSCoding {
    
    var userId: String
    
    var name: String
    
    var lastname: String
    
    var email: String
    
    var street: String
    
    var number: String
    
    var postalCode: String
    
    var city: String
    
    var country: String
    
    var countryId: String

    var phone: String
    
    var companyName: String
    
    var nip: String
    
    var companyDescription: String
    
    var accountType: String
    
    var accountName: String
    
    var companyBusinessAreaId: String
    
    var companyBusinessArea: String
    
    var providedServices: [ProvidedService]
    
    var lng: Double
    
    var lat: Double
    
    var creditCard: CreditCard?
    
    var image: String = ""
    
    init (_ json: JSON) {
        
        self.userId = json[UserProperty.userId].stringValue
        
        self.name = json[UserProperty.name].stringValue
        
        self.lastname = json[UserProperty.lastname].stringValue
        
        self.email = json[UserProperty.email].stringValue
        
        self.street = json[UserProperty.street].stringValue
        
        self.number = json[UserProperty.number].stringValue
        
        self.postalCode = json[UserProperty.postalCode].stringValue
        
        self.city = json[UserProperty.city].stringValue
        
        self.country = json[UserProperty.country].stringValue
        
        self.countryId = json[UserProperty.countryId].stringValue
        
        self.phone = json[UserProperty.phone].stringValue
        
        self.companyName = json[UserProperty.companyName].stringValue
        
        self.nip = json[UserProperty.nip].stringValue
        
        self.companyDescription = json[UserProperty.companyDescription].stringValue
        
        self.accountType = json[UserProperty.accountType].stringValue
        
        self.accountName = json[UserProperty.accountName].stringValue
        
        self.companyBusinessAreaId = json[UserProperty.companyBusinessAreaId].stringValue
        
        self.companyBusinessArea = json[UserProperty.companyBusinessArea].stringValue
        
        if let providedServices = json[UserProperty.providedServices].array {
            var result = [ProvidedService]()
            for obj in providedServices {
                result.append(ProvidedService(obj))
            }
            self.providedServices = result
        } else {
            self.providedServices = [ProvidedService]()
        }
        
        let lngStr = json[UserProperty.lng].stringValue.replacingOccurrences(of: ",", with: ".")
        let latStr = json[UserProperty.lat].stringValue.replacingOccurrences(of: ",", with: ".")
        self.lng = Double(lngStr) ?? json[UserProperty.lng].doubleValue
        self.lat = Double(latStr) ?? json[UserProperty.lat].doubleValue
        
        self.creditCard = CreditCard(json[UserProperty.creditCard])
        let rawImg = json[UserProperty.image].string
            ?? json["Image"].string
            ?? json["entityImage"].string
            ?? json["EntityImage"].string
            ?? ""
        self.image = rawImg.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    
    func encode(with aCoder: NSCoder) {
        aCoder.encode(self.userId, forKey: UserProperty.userId)
        aCoder.encode(self.name, forKey: UserProperty.name)
        aCoder.encode(self.lastname, forKey: UserProperty.lastname)
        aCoder.encode(self.email, forKey: UserProperty.email)
        
        aCoder.encode(self.street, forKey: UserProperty.street)
        aCoder.encode(self.number, forKey: UserProperty.number)
        aCoder.encode(self.postalCode, forKey: UserProperty.postalCode)
        aCoder.encode(self.city, forKey: UserProperty.city)
        
        aCoder.encode(self.country, forKey: UserProperty.country)
        aCoder.encode(self.countryId, forKey: UserProperty.countryId)
        aCoder.encode(self.phone, forKey: UserProperty.phone)
        
        aCoder.encode(self.companyName, forKey: UserProperty.companyName)
        aCoder.encode(self.nip, forKey: UserProperty.nip)
        aCoder.encode(self.companyDescription, forKey: UserProperty.companyDescription)
        aCoder.encode(self.accountType, forKey: UserProperty.accountType)
        
        aCoder.encode(self.accountName, forKey: UserProperty.accountName)
        aCoder.encode(self.companyBusinessAreaId, forKey: UserProperty.companyBusinessAreaId)
        aCoder.encode(self.companyBusinessArea, forKey: UserProperty.companyBusinessArea)
        aCoder.encode(self.providedServices, forKey: UserProperty.providedServices)
        
        aCoder.encode(self.lng, forKey: UserProperty.lng)
        aCoder.encode(self.lat, forKey: UserProperty.lat)
        aCoder.encode(self.creditCard, forKey: UserProperty.creditCard)
        aCoder.encode(self.image, forKey: UserProperty.image)
    }

    required convenience init?(coder aDecoder: NSCoder) {
        let userId = aDecoder.decodeObject(forKey: UserProperty.userId) as? String ?? ""
        let name = aDecoder.decodeObject(forKey: UserProperty.name) as? String ?? ""
        let lastname = aDecoder.decodeObject(forKey: UserProperty.lastname) as? String ?? ""
        let email = aDecoder.decodeObject(forKey: UserProperty.email) as? String ?? ""
        
        let street = aDecoder.decodeObject(forKey: UserProperty.street) as? String ?? ""
        let number = aDecoder.decodeObject(forKey: UserProperty.number) as? String ?? ""
        let postalCode = aDecoder.decodeObject(forKey: UserProperty.postalCode) as? String ?? ""
        let city = aDecoder.decodeObject(forKey: UserProperty.city) as? String ?? ""
        
        let country = aDecoder.decodeObject(forKey: UserProperty.country) as? String ?? ""
        let countryId = aDecoder.decodeObject(forKey: UserProperty.countryId) as? String ?? ""
        let phone = aDecoder.decodeObject(forKey: UserProperty.phone) as? String ?? ""
        
        let companyName = aDecoder.decodeObject(forKey: UserProperty.companyName) as? String ?? ""
        let nip = aDecoder.decodeObject(forKey: UserProperty.nip) as? String ?? ""
        let companyDescription = aDecoder.decodeObject(forKey: UserProperty.companyDescription) as? String ?? ""
        let accountType = aDecoder.decodeObject(forKey: UserProperty.accountType) as? String ?? ""
        
        let accountName = aDecoder.decodeObject(forKey: UserProperty.accountName) as? String ?? ""
        let companyBusinessAreaId = aDecoder.decodeObject(forKey: UserProperty.companyBusinessAreaId) as? String ?? ""
        let companyBusinessArea = aDecoder.decodeObject(forKey: UserProperty.companyBusinessArea) as? String ?? ""
        let providedServices = aDecoder.decodeObject(forKey: UserProperty.providedServices) as? [ProvidedService] ?? [ProvidedService]()
        
        let lng = aDecoder.decodeObject(forKey: UserProperty.lng) as? Double ?? 0
        let lat = aDecoder.decodeObject(forKey: UserProperty.lat) as? Double ?? 0
        let creditCard = aDecoder.decodeObject(forKey: UserProperty.creditCard) as? CreditCard ?? CreditCard(expirationDate: "",cardType: "",number: "",countryCode: "")
        let image = aDecoder.decodeObject(forKey: UserProperty.image) as? String ?? ""
        
        self.init(userId: userId, name: name, lastname: lastname, email: email, street: street, number: number,
                  postalCode: postalCode, city: city, country: country, countryId: countryId, phone: phone, companyName: companyName, nip: nip, companyDescription: companyDescription, accountType: accountType, accountName: accountName, companyBusinessAreaId: companyBusinessAreaId, companyBusinessArea: companyBusinessArea, providedServices: providedServices, lng: lng, lat: lat, creditCard: creditCard, image: image)
    }
    
    init(userId:String, name:String, lastname:String, email:String, street:String, number:String,
          postalCode:String, city:String, country:String, countryId:String, phone:String, companyName:String, nip:String, companyDescription:String, accountType:String, accountName:String, companyBusinessAreaId:String, companyBusinessArea:String, providedServices:[ProvidedService], lng:Double, lat:Double, creditCard:CreditCard, image: String = "") {
            
            
            self.userId = userId

            self.name = name
            
            self.lastname = lastname
            
            self.email = email
            
            self.street = street
            
            self.number = number
            
            self.postalCode = postalCode
            
            self.city = city
            
            self.country = country
            
            self.countryId = countryId
            
            self.phone = phone
            
            self.companyName = companyName
            
            self.nip = nip
            
            self.companyDescription = companyDescription
            
            self.accountType = accountType
            
            self.accountName = accountName
            
            self.companyBusinessAreaId = companyBusinessAreaId
            
            self.companyBusinessArea = companyBusinessArea
            
            self.providedServices = providedServices
                
            self.lng = lng
            self.lat = lat
            
            self.creditCard = creditCard
            self.image = image
        
    }
}

struct ProvidedServiceProperty {
    static let serviceId = "serviceId"
    static let name = "name"
}

class ProvidedService: NSObject, NSCoding {
    
    let serviceId: String
    let name: String
    
    init (serviceId:String, name:String) {
        self.serviceId = serviceId
        self.name = name
    }
    
    init (_ json: JSON) {
        
        self.serviceId = json[ProvidedServiceProperty.serviceId].stringValue
        self.name = json[ProvidedServiceProperty.name].stringValue
    }
    
    required convenience init?(coder aDecoder: NSCoder) {
        let serviceId = aDecoder.decodeObject(forKey: ProvidedServiceProperty.serviceId) as? String ?? ""
        let name = aDecoder.decodeObject(forKey: ProvidedServiceProperty.name) as? String ?? ""
        
        self.init(serviceId: serviceId, name: name)
    }
    
    func encode(with aCoder: NSCoder) {
        aCoder.encode(self.serviceId, forKey: ProvidedServiceProperty.serviceId)
        aCoder.encode(self.name, forKey: ProvidedServiceProperty.name)
    }
}


struct CreditCardProperty {
    static let expirationDate = "expirationDate"
    static let cardType = "cardType"
    static let number = "number"
    static let countryCode = "countryCode"
}

class CreditCard:NSObject, NSCoding {
    let expirationDate:String
    let cardType:String
    let number:String
    let countryCode:String
    
    init (expirationDate:String, cardType:String, number:String, countryCode:String) {
        self.expirationDate = expirationDate
        self.cardType = cardType
        self.number = number
        self.countryCode = countryCode
    }
    
    required convenience init?(coder aDecoder: NSCoder) {
        let expirationDate = aDecoder.decodeObject(forKey: CreditCardProperty.expirationDate) as? String ?? ""
        let cardType = aDecoder.decodeObject(forKey: CreditCardProperty.cardType) as? String ?? ""
        let number = aDecoder.decodeObject(forKey: CreditCardProperty.number) as? String ?? ""
        let countryCode = aDecoder.decodeObject(forKey: CreditCardProperty.countryCode) as? String ?? ""
        
        self.init(expirationDate: expirationDate, cardType: cardType, number:number, countryCode:countryCode)
    }
    
    init? (_ json: JSON) {
        
        guard json[CreditCardProperty.expirationDate].string != nil else {
            return nil
        }
        
        self.expirationDate = json[CreditCardProperty.expirationDate].stringValue
        self.cardType = json[CreditCardProperty.cardType].stringValue
        self.number = json[CreditCardProperty.number].stringValue
        self.countryCode = json[CreditCardProperty.countryCode].stringValue
    }
    
    func encode(with aCoder: NSCoder) {
        aCoder.encode(self.expirationDate, forKey: CreditCardProperty.expirationDate)
        aCoder.encode(self.cardType, forKey: CreditCardProperty.cardType)
        aCoder.encode(self.number, forKey: CreditCardProperty.number)
        aCoder.encode(self.countryCode, forKey: CreditCardProperty.countryCode)
    }
}



//class User : NSObject, NSCoding {
//    var name : String
//    var lastname : String
//    var email : String
//    var phone : String
//    var address:Address?
//    
//    init(name:String, lastname:String, email:String, phone:String, address: Address?) {
//        self.name = name
//        self.lastname = lastname
//        self.email = email
//        self.phone = phone
//        self.address = address
//    }
//    
//    required convenience init?(coder aDecoder: NSCoder) {
//        self.init(
//            name: (aDecoder.decodeObject(forKey: "name") as? String)!,
//            lastname: (aDecoder.decodeObject(forKey: "lastname") as? String)!,
//            email:(aDecoder.decodeObject(forKey: "email") as? String)!,
//            phone: (aDecoder.decodeObject(forKey: "phone") as? String)!,
//            address: (aDecoder.decodeObject(forKey: "address") as? Address)!
//        )
//    }
//    
//    func encode(with aCoder: NSCoder) {
//        aCoder.encode(self.name, forKey: "name")
//        aCoder.encode(self.lastname, forKey: "lastname")
//        aCoder.encode(self.email, forKey: "email")
//        aCoder.encode(self.phone, forKey: "phone")
//        aCoder.encode(self.address, forKey: "address")
//    }
//}
