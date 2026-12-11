//
//  LastRent.swift
//
//  Created by Paweł Ryttel on 10.04.2017
//  Copyright (c) . All rights reserved.
//

import Foundation
import SwiftyJSON

public class LastRent {

  // MARK: Declaration for string constants to be used to decode and also serialize.
  private struct SerializationKeys {
    static let createDate = "createDate"
    static let paymentDate = "paymentDate"
    static let amount = "amount"
  }

  // MARK: Properties
  public var createDate: Date?
  public var paymentDate: Date?
  public var amount: String?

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
   
    amount = json[SerializationKeys.amount].string
    let dateFormatter = ISO8601DateFormatter()
    
    let sDateTime = dateFormatter.date(from:json[SerializationKeys.createDate].stringValue)
    self.createDate = sDateTime
    let eDateTime = dateFormatter.date(from:json[SerializationKeys.paymentDate].stringValue)
    self.paymentDate = eDateTime
    

  }

}
