//
//  Rent.swift
//
//  Created by Paweł Ryttel on 10.04.2017
//  Copyright (c) . All rights reserved.
//

import Foundation
import SwiftyJSON

public class Rent {

  // MARK: Declaration for string constants to be used to decode and also serialize.
  private struct SerializationKeys {
    static let createDate = "createDate"
    static let paymentType = "paymentType"
    static let name = "name"
    static let amount = "amount"
    static let local = "local"
  }

  // MARK: Properties
    public var createDate: Date?
    public var paymentType: String?
    public var name: String?
    public var amount: Float?
    public var local: String?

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
    let dateFormatter = ISO8601DateFormatter()
    
    let date = dateFormatter.date(from:json[SerializationKeys.createDate].stringValue)
    self.createDate = date
 
    paymentType = json[SerializationKeys.paymentType].string
    name = json[SerializationKeys.name].string
    amount = json[SerializationKeys.amount].float
    local = json[SerializationKeys.local].string  }

 
}
