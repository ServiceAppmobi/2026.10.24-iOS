//
//  BalanceDetails.swift
//
//  Created by Paweł Ryttel on 10.04.2017
//  Copyright (c) . All rights reserved.
//

import Foundation
import SwiftyJSON

/// Shared parsing for the Finance/GetFinances payload: amounts arrive as JSON
/// numbers (older payloads used strings) and dates may be ISO8601 with or
/// without fractional seconds, a naive date-time, or date-only.
enum FinanceJSON {

  static func amount(_ json: JSON) -> Double? {
    if let value = json.double {
      return value
    }
    let text = json.stringValue.trimmingCharacters(in: .whitespaces)
    guard !text.isEmpty else { return nil }
    return Double(text.replacingOccurrences(of: ",", with: "."))
  }

  static func date(_ json: JSON) -> Date? {
    let text = json.stringValue.trimmingCharacters(in: .whitespaces)
    guard !text.isEmpty else { return nil }

    let fractional = ISO8601DateFormatter()
    fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    if let date = fractional.date(from: text) {
      return date
    }
    if let date = ISO8601DateFormatter().date(from: text) {
      return date
    }

    // Naive date-time and date-only values are read in the local time zone so
    // the displayed calendar day matches the value the backend sent.
    for format in ["yyyy-MM-dd'T'HH:mm:ss.SSS", "yyyy-MM-dd'T'HH:mm:ss",
                   "yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd"] {
      let formatter = DateFormatter()
      formatter.locale = Locale(identifier: "en_US_POSIX")
      formatter.timeZone = TimeZone.current
      formatter.dateFormat = format
      if let date = formatter.date(from: text) {
        return date
      }
    }
    return nil
  }

  static func formattedAmount(_ amount: Double?, currency: String?) -> String? {
    guard let amount = amount else { return nil }
    let value = String(format: "%.2f", amount)
    if let currency = currency, !currency.isEmpty {
      return "\(value) \(currency)"
    }
    return value
  }
}

public class BalanceDetails {

  // MARK: Declaration for string constants to be used to decode and also serialize.
  private struct SerializationKeys {
    static let apartmentId = "apartmentId"
    static let apartmentName = "apartmentName"
    static let balance = "balance"
    static let balanceAmount = "balanceAmount"
    static let currency = "currency"
    static let lastRent = "lastRent"
    static let advancePayments = "advancePayments"
    static let payments = "payments"
  }

  // MARK: Properties
  public var apartmentId: String?
  public var apartmentName: String?
  public var balance: String?
  public var balanceAmount: Double?
  public var currency: String?
  public var lastRent: LastRent?
  public var advancePayments: [LastRent] = []
  public var payments: [Rent] = []

  /// Numeric balance with its currency, falling back to the preformatted
  /// `balance` string the backend also sends (e.g. "123.45 CAD").
  public var formattedBalance: String? {
    FinanceJSON.formattedAmount(balanceAmount, currency: currency) ?? balance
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
    apartmentId = json[SerializationKeys.apartmentId].string
      ?? json[SerializationKeys.apartmentId].int.map { String($0) }
    apartmentName = json[SerializationKeys.apartmentName].string
    balance = json[SerializationKeys.balance].string
    balanceAmount = FinanceJSON.amount(json[SerializationKeys.balanceAmount])
    currency = json[SerializationKeys.currency].string

    if json[SerializationKeys.lastRent].dictionary != nil {
      lastRent = LastRent(json: json[SerializationKeys.lastRent])
      // lastRent carries no currency of its own; it is in the apartment currency.
      if lastRent?.currency == nil {
        lastRent?.currency = currency
      }
    }

    advancePayments = (json[SerializationKeys.advancePayments].array ?? []).map { item in
      let advance = LastRent(json: item)
      if advance.currency == nil {
        advance.currency = currency
      }
      return advance
    }

    payments = (json[SerializationKeys.payments].array ?? []).map { item in
      let payment = Rent(json: item)
      if payment.currency == nil {
        payment.currency = currency
      }
      return payment
    }
  }

}
