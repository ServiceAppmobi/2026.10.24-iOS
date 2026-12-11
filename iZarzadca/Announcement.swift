//
//  Announcement.swift
//
//  Created by Paweł Ryttel on 19.04.2017
//  Copyright (c) . All rights reserved.
//

import Foundation
import SwiftyJSON

public class Announcement {

  // MARK: Declaration for string constants to be used to decode and also serialize.
  private struct SerializationKeys {
    static let createDate = "createDate"
    static let number = "number"
    static let messageBody = "messageBody"
    static let name = "name"
    static let community = "community"
    static let validUntil = "validUntil"
  }

  // MARK: Properties
  public var createDate: Date?
  public var number: Int?
  public var messageBody: String?
  public var name: String?
  public var community: String?
  public var validUntil: Date?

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
    
    number = json[SerializationKeys.number].int
    messageBody = json[SerializationKeys.messageBody].string
    name = json[SerializationKeys.name].string
    community = json[SerializationKeys.community].string

    let dateFormatter = ISO8601DateFormatter()
    
    let date = dateFormatter.date(from:json[SerializationKeys.createDate].stringValue)
    self.createDate = date
    let dateUntil = dateFormatter.date(from:json[SerializationKeys.validUntil].stringValue)
    self.validUntil = dateUntil

  }

  /// Generates description of the object in the form of a NSDictionary.
  ///
  /// - returns: A Key value pair containing all valid values in the object.
  public func dictionaryRepresentation() -> [String: Any] {
    var dictionary: [String: Any] = [:]
    if let value = createDate { dictionary[SerializationKeys.createDate] = value }
    if let value = number { dictionary[SerializationKeys.number] = value }
    if let value = messageBody { dictionary[SerializationKeys.messageBody] = value }
    if let value = name { dictionary[SerializationKeys.name] = value }
    if let value = community { dictionary[SerializationKeys.community] = value }
    if let value = validUntil { dictionary[SerializationKeys.validUntil] = value }
    return dictionary
  }

}
