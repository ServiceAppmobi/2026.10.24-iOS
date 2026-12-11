//
//  Validator.swift
//  iZarzadca
//
//  Created by Borowko, Lukasz on 05.04.2016.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import Foundation

enum CreditCardType {
    case Visa
    case AmericanExpress
    case MasterCard
    case DiscoverNetwork
}

class Validator {
    static func isValidEmail(_ string:String) -> Bool {
        // println("validate calendar: \(testStr)")
        let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}"
        
        let emailTest = NSPredicate(format:"SELF MATCHES %@", emailRegEx)
        return emailTest.evaluate(with: string)
    }
    
    static func isEmpty(_ string:String) -> Bool {
        if Helper.trim(string).characters.count == 0 {
            return true
        } else {
            return false
        }
    }
    
    static func isValidNIP(_ string:String) -> Bool {
        
        var str = Helper.trim(string)
        guard !isEmpty(str) else { return false }
        
        str = str.replacingOccurrences(of: "-", with: "")
        
        guard str.characters.count == 10 || str.characters.count == 13 else { return false }
        
        guard isNumber(str) else { return false }
        
        let helperArray = [6, 5, 7, 2, 3, 4, 5, 6, 7]
        
        var intSum = 0
        var int = 0
        var intControlNr = 0
        
        for i in 0 ..< helperArray.count {
            let number = String(str[str.characters.index(str.startIndex, offsetBy: i)])
            intSum += helperArray[i] * Int(number)!
        }
        
        int = intSum % 11
        
        intControlNr = (int == 10) ? 0 : int
        guard intControlNr == Int(String(str[str.characters.index(str.startIndex, offsetBy: 9)])) else { return false }
        
        return true
    }
    
    static func isNumber(_ string:String) -> Bool {
        let numberRegEx = "[0-9]{1,}"
        
        let numberTest = NSPredicate(format:"SELF MATCHES %@", numberRegEx)
        return numberTest.evaluate(with: string)
    }
    
    static func isValidPostalCode(_ string:String, locale:String = "") -> Bool {
        if let code = CountryCode(rawValue: locale.uppercased()) {
            switch code {
            case .PL:
                let postalCodeRegEx = "[0-9]{2}-[0-9]{3}"
                let postalCodeTest = NSPredicate(format:"SELF MATCHES %@", postalCodeRegEx)
                return postalCodeTest.evaluate(with: string)
            default:
                return true
            }
        }
        
        return true
    }
    
    static func containsNumbers(_ string:String) -> Bool {
        let numberRegEx  = ".*[0-9]+.*"
        let testCase = NSPredicate(format:"SELF MATCHES %@", numberRegEx)
        let containsNumber = testCase.evaluate(with: string)
        
        return containsNumber
    }
    
    static func validate(phoneNumber:String) -> String? {
        //Phone number
        guard phoneNumber.count >= Constants.MinPhoneNumberLength && phoneNumber.count < Constants.MaxPhoneNumberLength else {
            return String(format: NSLocalizedString("Numer telefonu powinien mieć od %1$@ do %2$@ znaków", comment: ""), String(Constants.MinPhoneNumberLength), String(Constants.MaxPhoneNumberLength))
        }
        
        return nil
    }
    
    static func validateCreditCard(number:String, month:String, year:String, cvv:String, name:String, surname:String) -> String? {
        
        //creditCard
        if (Helper.creditCardType(number) == nil) {
            return NSLocalizedString("Nieprawidłowy numer karty", comment: "")
        }
        
        
        let monthValue = Helper.trim(month)
        let yearValue = Helper.trim(year)
        let cvvValue = Helper.trim(cvv)
        
        guard let monthNumber = UInt(monthValue), (monthValue.characters.count == 1 || monthValue.characters.count == 2), (monthNumber  > 0 && monthNumber <= 12) else {
            return NSLocalizedString("Miesiąc jest nieprawidłowy", comment: "")
        }
        
        guard let yearNumber = UInt(yearValue), yearValue.characters.count == 2, (yearNumber > 10 && yearNumber <= 50) else {
            return NSLocalizedString("Rok jest nieprawidłowy", comment: "")
        }
        
        guard let cvvNumber = UInt(cvvValue), (cvvValue.characters.count == 3 || cvvValue.characters.count == 4), cvvNumber <= 1000 else {
            return NSLocalizedString("Numer cvv jest nieprawidłowy", comment: "")
        }
        
        
        //name
        if let nameValidation = validate(name: name) {
            return nameValidation
        }
        
        //surname
        if let surnameValidation = validate(surname: surname) {
            return surnameValidation
        }
        
        
        return nil
    }
    
    
    
    static func isMonth(month:UInt) -> Bool {
        return month > 0 && month <= 12
    }
    
    static func validate(name:String) ->String? {
        //name
        guard !Validator.containsNumbers(name) else {
            return NSLocalizedString("Imię nie może zawierać cyfr", comment: "")
        }
        
        guard name.characters.count >= Constants.MinUsernameLength && name.characters.count <= Constants.MaxUsernameLength else {
            let nameMessage = NSLocalizedString("Imię powinno składac sie z co najmniej %d i maksymalnie %d znaków.", comment: "")
            return String.localizedStringWithFormat(nameMessage, Constants.MinUsernameLength, Constants.MaxUsernameLength)
        }
        
        return nil
    }
    
    static func validate(surname:String) -> String? {
        guard !Validator.containsNumbers(surname) else {
            return NSLocalizedString("Nazwisko nie może zawierać cyfr", comment: "")
        }
        
        guard surname.characters.count >= Constants.MinSurnameLength && surname.characters.count <= Constants.MaxSurnameLength else {
            let surnameMessage = NSLocalizedString("Nazwisko powinno składac sie z co najmniej %d i maksymalnie %d znaków.", comment: "")
            return String.localizedStringWithFormat(surnameMessage, Constants.MinSurnameLength, Constants.MaxSurnameLength)
        }
        
        return nil
    }
    
    static func validate(email:String) -> String? {
        guard Validator.isValidEmail(email) else {
            return NSLocalizedString("E-mail jest nieprawidłowy", comment: "")
        }
        
        return nil
    }
    
    static func validate(streetName:String) -> String? {
        //streetName
        guard streetName.characters.count >= Constants.MinStreetNameLength && streetName.characters.count <= Constants.MaxStreetNameLength else {
            let streetNameMessage = NSLocalizedString("Nazwa ulicy powinna składac sie z co najmniej %d i maksymalnie %d znaków.", comment: "")
            return String.localizedStringWithFormat(streetNameMessage, Constants.MinStreetNameLength, Constants.MaxStreetNameLength)
        }
        
        return nil
    }
    
    static func validate(postalCode:String) -> String? {
        //postalCode
        guard Validator.isValidPostalCode(postalCode, locale: Helper.countryCode) else {
            return NSLocalizedString("Kod pocztowy jest nieprawidłowy", comment: "")
        }
        
        return nil
    }
    
    
    static func validateNewPasswordProcess(newPassword1:String?, newPassword2:String?) -> String? {
        let newPass1 = Helper.trim(newPassword1)
        let newPass2 = Helper.trim(newPassword2)
        
        if let result = validatePassword(password: newPassword1) {
            return result
        }
        
        if let result = validateTwoPasswordsEqualness(password1: newPass1, password2: newPass2) {
            return result
        }
        
        return nil
    }
    
    static func validateChangePasswordProcess(_ oldPassword:String?, _ newPassword1:String?,_ newPassword2:String?) -> String? {
        let oldPass = oldPassword ?? ""
        let newPass1 = newPassword1 ?? ""
        let newPass2 = newPassword2 ?? ""

        guard !oldPass.isEmpty, !newPass1.isEmpty else {
            return DK.tr("Wpisz hasło", "Please enter your password.")
        }

        if let result = validateTwoPasswordsEqualness(password1: newPass1, password2: newPass2) {
            return result
        }

        return nil
    }
    
    static func validatePassword(password:String?) -> String? {
        
        let password = password ?? ""
        
        guard password.characters.count >= Constants.MinPasswordLength && password.characters.count <= Constants.MaxPasswordLength else {
            
            let message = String.localizedStringWithFormat(NSLocalizedString("Hasło powinno składac sie z co najmniej %d i maksymalnie %d znaków.", comment: ""), Constants.MinPasswordLength, Constants.MaxPasswordLength)
            
            return message
        }
        
        return nil
    }
    
    static func validateTwoPasswordsEqualness(password1:String?, password2:String?) ->String? {
        
        guard Helper.trim(password1) == Helper.trim(password2) else {
            return NSLocalizedString("Wpisane hasła są różne.", comment: "")
            
        }
        
        return nil
    }
    
    static func validate(cityName:String) -> String? {
        //cityname
        guard !Validator.containsNumbers(cityName) else {
            return NSLocalizedString("Nazwa miasta nie może zawierać cyfr", comment: "")
        }
        
        guard cityName.characters.count >= Constants.MinCityNameLength && cityName.characters.count <= Constants.MaxCityNameLength else {
            let cityNameMessage = NSLocalizedString("Nazwa miasta powinna składac sie z co najmniej %d i maksymalnie %d znaków.", comment: "")
            return String.localizedStringWithFormat(cityNameMessage, Constants.MinCityNameLength, Constants.MaxCityNameLength)
        }
        
        return nil
    }
    
    static func validate(flatNumber:String) -> String? {
        //flatNumber
        guard flatNumber.characters.count >= Constants.MinAddressNumberLength && flatNumber.characters.count <= Constants.MaxAddressNumberLength else {
            let flatNumberMessage = NSLocalizedString("Nr budynku/mieszkania powinien składać sie z co najmniej %d i maksymalnie %d znaków.", comment: "")
            return String.localizedStringWithFormat(flatNumberMessage, Constants.MinAddressNumberLength, Constants.MaxAddressNumberLength)
        }
        
        return nil
    }
    
    
    static func validateServiceAddress(streetName: String, flatNumber: String, cityName: String, postalCode: String, country: String,   countries:[String:String]) -> String? {
        
        //city
        if let cityValidation = validate(cityName:cityName) {
            return cityValidation
        }
        
        //streetName
        if let streetValidation = validate(streetName:streetName) {
            return streetValidation
        }
        
        //flatNumber
        if let flatNumberValidation = validate(flatNumber:flatNumber) {
            return flatNumberValidation
        }
        
        //postalCode
        if let postalCodeValidation = validate(postalCode:postalCode) {
            return postalCodeValidation
        }
        
        //country
        guard countries.keys.contains(country) else {
            return NSLocalizedString("Wybierz państwo", comment: "")
        }
        
        return nil
    }
    
    static func validateUser(name:String, surname:String, phoneNumber:String, email:String, streetName:String, postalCode:String, cityName:String, flatNumber:String, accountTypes:[String:String]? = nil, userTypeName:String? = nil, companyDesc:String? = nil, companyName:String? = nil, nip:String? = nil, companyBusinessArea:String? = nil, distances:[String:String]? = nil, services:[Service]? = nil) -> String? {
        
        var accountType: AccountType?
        if let accountTypes = accountTypes, let userTypeName = userTypeName {
            let userTypeId = accountTypes[userTypeName] ?? ""
            accountType = AccountType(rawValue: userTypeId)
        }
        
        //name
        if let nameValidation = validate(name: name) {
            return nameValidation
        }
        
        //surname
        if let surnameValidation = validate(surname: surname) {
            return surnameValidation
        }
        
        //Email
        if let emailalValidation = validate(email:email) {
            return emailalValidation
        }
        
        //Phone number
        if let result = validate(phoneNumber:phoneNumber) {
            return result
        }
        
        if accountType == .ServiceProvider {
            //city
            if let cityValidation = validate(cityName:cityName) {
                return cityValidation
            }
            
            //streetName
            if let streetValidation = validate(streetName:streetName) {
                return streetValidation
            }
            
            //flatNumber
            if let flatNumberValidation = validate(flatNumber:flatNumber) {
                return flatNumberValidation
            }
            
            //postalCode
            if let postalCodeValidation = validate(postalCode:postalCode) {
                return postalCodeValidation
            }
        }
        
        //userType
        if let accountTypes = accountTypes, let userTypeName = userTypeName {
            guard accountTypes.keys.contains(userTypeName) else {
                
                let message = NSLocalizedString("Wybierz typ użytkownika", comment: "")
                //self.present(alert, animated: true, completion: nil)
                
                return message
            }
            
            if accountType == nil {
                return NSLocalizedString("Niezdefiniowany typ użytkownika.", comment: "")
            }
        }
        
        
        //NIP
        if let nip = nip {
            guard Validator.isValidNIP(nip) else {
                let message = NSLocalizedString("NIP jest nieprawidłowy", comment: "")
                return message
            }
        }
        
        
        //companyName
        if let companyName = companyName {
            guard companyName.characters.count >= Constants.MinCompanyNameLength && companyName.characters.count <= Constants.MaxCompanyNameLength else {
                let message = NSLocalizedString("Nazwa firmy powinna składac sie z co najmniej %d i maksymalnie %d znaków.", comment: "")
                
                return String.localizedStringWithFormat(message, Constants.MinCompanyNameLength, Constants.MaxCompanyNameLength)
            }
        }
        
        
        //companyBusinessArea
        if let companyBusinessArea = companyBusinessArea, let distances = distances {
            guard distances.keys.contains(companyBusinessArea) else {
                
                let message = NSLocalizedString("Wybierz promień obszaru świadczenia usług", comment: "")
                return message
            }
        }
        
        //Services
        if let services = services {
            guard services.count > 0 else {
                let alert = NSLocalizedString("Wybierz typ usługi", comment: "")
                return alert
            }
        }
        
        return nil
    }
}
