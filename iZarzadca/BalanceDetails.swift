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

  /// The ISO 4217 code in `currency` (" eur " -> "EUR"), or nil when the
  /// value is missing, empty or not a three-letter code.
  static func normalizedCurrencyCode(_ currency: String?) -> String? {
    let code = (currency ?? "")
      .trimmingCharacters(in: .whitespacesAndNewlines)
      .uppercased()
    guard code.count == 3,
          code.unicodeScalars.allSatisfy({ $0.value >= 65 && $0.value <= 90 }) else {
      return nil
    }
    return code
  }

  /// The currency of the property's country, for payloads that carry
  /// `country` but no `currency` yet. Accepts an ISO region code ("IE",
  /// "BR") or a country name in the app's languages ("Ireland", "Brasil").
  /// Foundation supplies the mapping, so no currency is hardcoded here:
  /// IE resolves to EUR, BR to BRL, and so on.
  static func currencyCode(forCountry country: String?) -> String? {
    let value = (country ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    guard !value.isEmpty else { return nil }

    var regionCode: String?
    let uppercased = value.uppercased()
    if uppercased.count == 2, Locale.isoRegionCodes.contains(uppercased) {
      regionCode = uppercased
    } else {
      let languageIds = [Locale.current.languageCode, "en", "pl", "pt", "es", "de", "fr"]
        .compactMap { $0 }
      regionCode = Locale.isoRegionCodes.first { code in
        languageIds.contains { languageId in
          Locale(identifier: languageId)
            .localizedString(forRegionCode: code)?
            .caseInsensitiveCompare(value) == .orderedSame
        }
      }
    }
    guard let regionCode = regionCode else { return nil }

    let formatter = NumberFormatter()
    formatter.numberStyle = .currency
    formatter.locale = Locale(identifier: "en_\(regionCode)")
    guard let code = normalizedCurrencyCode(formatter.currencyCode),
          Locale.isoCurrencyCodes.contains(code) else {
      return nil
    }
    return code
  }

  /// The apartment currency: the currency of the property's country
  /// (`countryCode` first, then the `country` name) whenever the API
  /// sent the country, else the code the API returned. The country
  /// wins over a disagreeing API code because the backend sends its
  /// globally configured fallback currency (e.g. CAD) when it cannot
  /// map the country, and that fallback must not relabel a balance
  /// that belongs to a property in another country (IE -> EUR).
  static func resolvedCurrency(currency: String?, country: String?,
                               countryCode: String? = nil) -> String? {
    currencyCode(forCountry: countryCode)
      ?? currencyCode(forCountry: country)
      ?? normalizedCurrencyCode(currency)
  }

  /// `amount` in the apartment currency, formatted by NumberFormatter with
  /// that currency code so the symbol and placement follow the user's locale
  /// (EUR -> "€123.45" / "123,45 €", BRL -> "R$ 123,45"). If the formatter
  /// cannot render the code, the code itself is appended as text. A missing
  /// currency (and country) shows the plain amount; nothing is hardcoded.
  static func formattedAmount(_ amount: Double?, currency: String?,
                              country: String? = nil,
                              countryCode: String? = nil) -> String? {
    guard let amount = amount else { return nil }

    let plainFormatter = NumberFormatter()
    plainFormatter.numberStyle = .decimal
    plainFormatter.locale = Locale.current
    plainFormatter.minimumFractionDigits = 2
    plainFormatter.maximumFractionDigits = 2
    let plain = plainFormatter.string(from: NSNumber(value: amount))
      ?? String(format: "%.2f", amount)

    if let code = resolvedCurrency(currency: currency, country: country,
                                   countryCode: countryCode) {
      let formatter = NumberFormatter()
      formatter.numberStyle = .currency
      formatter.locale = Locale.current
      formatter.currencyCode = code
      if let formatted = formatter.string(from: NSNumber(value: amount)),
         !formatted.isEmpty {
        return formatted
      }
      return "\(plain) \(code)"
    }

    // Not a code (e.g. a symbol the backend sent): keep it as trailing text.
    let text = (currency ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    return text.isEmpty ? plain : "\(plain) \(text)"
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
    static let country = "country"
    static let countryCode = "countryCode"
    static let lastRent = "lastRent"
    static let advancePayments = "advancePayments"
    static let payments = "payments"
  }

  // MARK: Properties
  public var apartmentId: String?
  public var apartmentName: String?
  public var balance: String?
  public var balanceAmount: Double?
  /// Apartment currency code from the API, or the currency of `country`
  /// when the API sent no code.
  public var currency: String?
  /// Country of the property, as sent by the API (code or name).
  public var country: String?
  /// ISO country code of the property, as sent by the API ("IE").
  public var countryCode: String?
  public var lastRent: LastRent?
  public var advancePayments: [LastRent] = []
  public var payments: [Rent] = []

  /// The apartment balance (`balanceAmount`) in the apartment currency.
  /// The preformatted `balance` string is deliberately not used: it can
  /// carry a stale, globally configured currency instead of the property's.
  public var formattedBalance: String? {
    FinanceJSON.formattedAmount(balanceAmount, currency: currency,
                                country: country, countryCode: countryCode)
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
    country = json[SerializationKeys.country].string
    countryCode = json[SerializationKeys.countryCode].string
    let apiCurrency = json[SerializationKeys.currency].string
    currency = FinanceJSON.resolvedCurrency(currency: apiCurrency, country: country,
                                            countryCode: countryCode)
      ?? apiCurrency?.trimmingCharacters(in: .whitespacesAndNewlines)
    if currency?.isEmpty == true {
      currency = nil
    }

    if json[SerializationKeys.lastRent].dictionary != nil {
      lastRent = LastRent(json: json[SerializationKeys.lastRent])
    }

    advancePayments = (json[SerializationKeys.advancePayments].array ?? []).map {
      LastRent(json: $0)
    }

    payments = (json[SerializationKeys.payments].array ?? []).map {
      Rent(json: $0)
    }

    // Balance, advance payments and payments are all in the one apartment
    // currency. It replaces any per-item value, which may be missing, empty
    // or a stale globally configured currency rather than the property's.
    if let currency = currency {
      lastRent?.currency = currency
      advancePayments.forEach { $0.currency = currency }
      payments.forEach { $0.currency = currency }
    }
  }

}
