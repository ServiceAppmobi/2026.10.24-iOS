//
//  CommunityContactDetails.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 10.04.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//
import Foundation
import SwiftyJSON

public class CommunityContactDetails {
    
    // MARK: Declaration for string constants to be used to decode and also serialize.
    private struct SerializationKeys {
        static let city = "city"
        static let name = "name"
        static let email = "email"
        static let address = "address"
        static let skype = "skype"
        static let postalCode = "postalCode"
        static let nr = "nr"
        static let region = "region"
        static let phone = "phone"
        static let contact = "contact"
        static let accountant = "accountant"
        static let country = "country"
    }
    
    // MARK: Properties
    public var city: String?
    public var name: String?
    public var email: String?
    public var address: String?
    public var skype: String?
    public var postalCode: String?
    public var nr: String?
    public var region: String?
    public var phone: String?
    public var contact: String?
    public var accountant: String?
    public var country: String?
    
    // MARK: SwiftyJSON Initializers
    /// Initiates the instance based on the object.
    ///
    /// - parameter object: The object of either Dictionary or Array kind that was passed.
    /// - returns: An initialized instance of the class.
    public convenience init(object: Any) {
        self.init(json: JSON(object))
    }
    
    /// Initiates the instance based on the JSON that was passed.
    ///
    /// - parameter json: JSON object from SwiftyJSON.
    public required init(json: JSON) {
        city = json[SerializationKeys.city].string
        name = json[SerializationKeys.name].string
        email = json[SerializationKeys.email].string
        address = json[SerializationKeys.address].string
        skype = json[SerializationKeys.skype].string
        postalCode = json[SerializationKeys.postalCode].string
        nr = json[SerializationKeys.nr].string
        region = json[SerializationKeys.region].string
        phone = json[SerializationKeys.phone].string
        contact = json[SerializationKeys.contact].string
        accountant = json[SerializationKeys.accountant].string
        country = json[SerializationKeys.country].string
    }
    
    /// Generates description of the object in the form of a NSDictionary.
    ///
    /// - returns: A Key value pair containing all valid values in the object.
    public func dictionaryRepresentation() -> [String: Any] {
        var dictionary: [String: Any] = [:]
        if let value = city { dictionary[SerializationKeys.city] = value }
        if let value = name { dictionary[SerializationKeys.name] = value }
        if let value = email { dictionary[SerializationKeys.email] = value }
        if let value = address { dictionary[SerializationKeys.address] = value }
        if let value = skype { dictionary[SerializationKeys.skype] = value }
        if let value = postalCode { dictionary[SerializationKeys.postalCode] = value }
        if let value = nr { dictionary[SerializationKeys.nr] = value }
        if let value = region { dictionary[SerializationKeys.region] = value }
        if let value = phone { dictionary[SerializationKeys.phone] = value }
        if let value = contact { dictionary[SerializationKeys.contact] = value }
        if let value = accountant { dictionary[SerializationKeys.accountant] = value }
        if let value = country { dictionary[SerializationKeys.country] = value }
        return dictionary
    }
    
}
