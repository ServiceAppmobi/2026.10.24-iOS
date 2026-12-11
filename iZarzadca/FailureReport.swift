//
//  FailureReport.swift
//
//  Created by Paweł Ryttel on 11.04.2017
//  Copyright (c) . All rights reserved.
//

import Foundation
import SwiftyJSON

public class FailureReport {

  // MARK: Declaration for string constants to be used to decode and also serialize.
  private struct SerializationKeys {
    static let statusCode = "statusCode"
    static let id = "id"
    static let ticket = "ticket"
    static let createDate = "createDate"
    static let descriptionValue = "description"
    static let title = "title"
    static let priority = "priority"
  }

  // MARK: Properties
  public var statusCode: String?
  public var id: String?
  public var ticket: String?
  public var createDate: Date?
  public var descriptionValue: String?
  public var title: String?
  public var priority: String?

 public required init() {
    }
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
  public convenience init(json: JSON) {
    self.init()
    statusCode = json[SerializationKeys.statusCode].string
    id = json[SerializationKeys.id].string
    ticket = json[SerializationKeys.ticket].string
    let dateFormatter = ISO8601DateFormatter()
    
    let sDateTime = dateFormatter.date(from:json[SerializationKeys.createDate].stringValue)
    self.createDate = sDateTime

    descriptionValue = json[SerializationKeys.descriptionValue].string
    title = json[SerializationKeys.title].string
    priority = json[SerializationKeys.priority].string
  }

 
}
