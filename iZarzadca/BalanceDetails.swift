//
//  BalanceDetails.swift
//
//  Created by Paweł Ryttel on 10.04.2017
//  Copyright (c) . All rights reserved.
//

import Foundation
import SwiftyJSON

public class BalanceDetails {

  // MARK: Declaration for string constants to be used to decode and also serialize.
  private struct SerializationKeys {
    static let balance = "balance"
    static let lastRent = "lastRent"
  }

  // MARK: Properties
  public var balance: String?
  public var lastRent: LastRent?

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
    balance = json[SerializationKeys.balance].string
    lastRent = LastRent(json: json[SerializationKeys.lastRent])
  }

}
