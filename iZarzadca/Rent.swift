//
//  Rent.swift
//
//  Created by Paweł Ryttel on 10.04.2017
//  Copyright (c) . All rights reserved.
//

import Foundation
import SwiftyJSON

/// One payment from Finance/GetFinances (`payments`).
public class Rent {

  // MARK: Declaration for string constants to be used to decode and also serialize.
  private struct SerializationKeys {
    static let createDate = "createDate"
    static let date = "date"
    static let paymentType = "paymentType"
    static let name = "name"
    static let payerName = "payerName"
    static let amount = "amount"
    static let currency = "currency"
    static let local = "local"
  }

  // MARK: Properties
    public var createDate: Date?
    public var paymentType: String?
    public var name: String?
    public var payerName: String?
    public var amount: Double?
    public var currency: String?
    public var local: String?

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
    // GetFinances payments carry `date`, the old GetPaidRents list `createDate`.
    createDate = FinanceJSON.date(json[SerializationKeys.date])
        ?? FinanceJSON.date(json[SerializationKeys.createDate])
    paymentType = json[SerializationKeys.paymentType].string
    payerName = json[SerializationKeys.payerName].string
    name = payerName ?? json[SerializationKeys.name].string
    amount = FinanceJSON.amount(json[SerializationKeys.amount])
    currency = json[SerializationKeys.currency].string
    local = json[SerializationKeys.local].string
  }

}
