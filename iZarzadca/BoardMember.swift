//
//  BoardMember.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 07.04.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//

import Foundation
import SwiftyJSON

class BoardMember {
    // MARK: Declaration for string constants to be used to decode and also serialize.
    private struct SerializationKeys {
        static let phone = "phone"
        static let position = "position"
        static let fullName = "fullName"
        static let email = "email"
    }
    
    // MARK: Properties
    public var phone: String?
    public var position: String?
    public var fullName: String?
    public var email: String?
    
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
        phone = json[SerializationKeys.phone].string
        position = json[SerializationKeys.position].string
        fullName = json[SerializationKeys.fullName].string
        email = json[SerializationKeys.email].string
    }
    
    /// Generates description of the object in the form of a NSDictionary.
    ///
    /// - returns: A Key value pair containing all valid values in the object.
    public func dictionaryRepresentation() -> [String: Any] {
        var dictionary: [String: Any] = [:]
        if let value = phone { dictionary[SerializationKeys.phone] = value }
        if let value = position { dictionary[SerializationKeys.position] = value }
        if let value = fullName { dictionary[SerializationKeys.fullName] = value }
        if let value = email { dictionary[SerializationKeys.email] = value }
        return dictionary
    }
}
