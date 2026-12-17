//
//  LastRent.swift
//
//  Created by Paweł Ryttel on 10.04.2017
//  Copyright (c) . All rights reserved.
//

import Foundation
import SwiftyJSON

/// One advance payment (zaliczka) from Finance/GetFinances, also used for the
/// payload's `lastRent` summary.
public class LastRent {

  // MARK: Declaration for string constants to be used to decode and also serialize.
  private struct SerializationKeys {
    static let createDate = "createDate"
    static let issuedDate = "issuedDate"
    static let paymentDate = "paymentDate"
    static let dueDate = "dueDate"
    static let amount = "amount"
    static let currency = "currency"
    static let paymentDays = "paymentDays"
    static let status = "status"
  }

  // MARK: Properties
  public var createDate: Date?
  public var issuedDate: Date?
  public var paymentDate: Date?
  public var dueDate: Date?
  public var amount: Double?
  public var currency: String?
  public var paymentDays: Int?
  public var status: String?

  public var formattedAmount: String? {
    FinanceJSON.formattedAmount(amount, currency: currency)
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
  public required init(json: JSON) {
    amount = FinanceJSON.amount(json[SerializationKeys.amount])
    currency = json[SerializationKeys.currency].string
    issuedDate = FinanceJSON.date(json[SerializationKeys.issuedDate])
    // Advance payments carry issuedDate, the lastRent summary createDate.
    createDate = FinanceJSON.date(json[SerializationKeys.createDate]) ?? issuedDate
    paymentDate = FinanceJSON.date(json[SerializationKeys.paymentDate])
    dueDate = FinanceJSON.date(json[SerializationKeys.dueDate])
    paymentDays = json[SerializationKeys.paymentDays].int
    status = json[SerializationKeys.status].string
  }

}
