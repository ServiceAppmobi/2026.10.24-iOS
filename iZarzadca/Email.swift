//
//  Email.swift
//
//  Created by Paweł Ryttel on 15.05.2017
//  Copyright (c) . All rights reserved.
//

import Foundation
import SwiftyJSON

public final class Email {

  // MARK: Declaration for string constants to be used to decode and also serialize.
  private struct SerializationKeys {
    static let emailTo = "emailTo"
    static let emailFrom = "emailFrom"
    static let messageBody = "messageBody"
    static let topic = "topic"
    static let createAt = "createAt"
  }

  // MARK: Properties
  public var emailTo: String?
  public var emailFrom: String?
  public var messageBody: String?
  public var topic: String?
  public var createAt: Date?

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
    emailTo = json[SerializationKeys.emailTo].string
    emailFrom = json[SerializationKeys.emailFrom].string
    messageBody = json[SerializationKeys.messageBody].string
    topic = json[SerializationKeys.topic].string
    
    let dateFormatter = ISO8601DateFormatter()
    
    let date = dateFormatter.date(from:json[SerializationKeys.createAt].stringValue)
    self.createAt = date
  }

}
