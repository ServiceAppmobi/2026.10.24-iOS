//
//  Constants.swift
//  iZarzadca
//
//  Created by Borowko, Lukasz on 17.03.2016.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import Foundation

struct IZURL {
        static let baseWebServiceUrl: String = {
            let configured = Bundle.main.object(forInfoDictionaryKey: "ServiceAppAPIBaseURL") as? String
            guard let configured, !configured.isEmpty, !configured.contains("$(") else {
                // Debug/staging builds fail closed until a dedicated test API is configured.
                return "https://staging-api-not-configured.invalid"
            }
            return configured
        }()
        static let tokenEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Account/Token") 
        static let appleLoginEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Account/AppleLogin")
        static let isTokenValidEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Authentication/IsTokenValid")

        static let accountVerificationSMSEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Register/AccountVerification")
        static let loginExistsEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Register/GetLoginExists")
        static let checkVerificationCodeEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Register/CheckVerificationCode")
        static let getUserDataByPhoneEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Account/GetUserDataByPhone")
        static let registerCustomerEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Register/RegisterCustomer")
        static let registerServiceProviderEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Register/RegisterServiceProvider")
        static let getServiceProvidersEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Service/GetServiceProviders")
        static let getServicesGroupsEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Service/GetServicesGroups")
        static let getServicesEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Service/GetServices")
        static let registerServiceEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Service/RegisterService")
        
        static let getAcceptedOrdersEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Client/GetAcceptedOrders")
        static let getPendingOrdersEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Client/GetPendingOrders")
        static let getFinishedOrdersEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Client/GetCompletedOrders")
        static let deletePendingOrderEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Client/DeletePendingOrder")
        static let closeOrderEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Client/CloseOrder")
        static let setOrderOpinionEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Client/SetOrderOpinion")
        static let setDatesAndIssueDescriptionEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Client/SetDatesAndIssueDescription")
        
        static let getFinishedServiceRequestsEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Provider/GetCompletedOrders")
        static let getPendingServiceRequestsEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Provider/GetPendingOrders")
        static let getPendingServiceRequestsDetails = Foundation.URL(string: baseWebServiceUrl + "/api/Provider/GetPendingOrderDetails")
    
    
        static let getAcceptedServiceRequestsEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Provider/GetAcceptedOrders")
        static let getAcceptedServiceRequestsDetails = Foundation.URL(string: baseWebServiceUrl + "/api/Provider/GetAcceptedOrderDetails")
        static let getCompletedServiceRequestsDetails = Foundation.URL(string: baseWebServiceUrl + "/api/Provider/GetCompletedOrderDetails")

    
        static let acceptOrderEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Provider/AcceptOrder")
        static let acceptServiceRequestEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Provider/AcceptOrder")
        static let rejectServiceRequestEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Provider/RejectOrder")
    
        
        static let getCountriesEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Dictionaries/GetCountries")
        static let getAllTypesServicesEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Dictionaries/GetAllTypesServices")
        static let getDistanceAreaEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Dictionaries/GetDistanceArea")
        static let getAccountTypeEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Dictionaries/GetAccountType")
        static let getUserDataEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Account/GetUserData")
        static let requestContactsEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Register/RequestContacts")
        static let registerServiceRequestEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Service/RegisterServiceRequest")
        static let getServiceProviderEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Service/GetServiceProvider")
        static let getServiceProviderOpinionsEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Service/GetServiceProviderOpinions")   
        
        static let updateUserDataEndpoint = Foundation.URL(string: baseWebServiceUrl + "/api/Account/UpdateUserData")
        static let creditCardEndPoint  = Foundation.URL(string: baseWebServiceUrl + "/api/Account/CreditCard")
        static let changePasswordEndPoint  = Foundation.URL(string: baseWebServiceUrl + "/api/Account/ChangePassword")
        static let registerOrUpdateDeviceEndPoint = Foundation.URL(string: baseWebServiceUrl + "/api/Notifications/RegisterOrUpdateDevice")
    
        static let communityContactDetailsEndPoint = Foundation.URL(string: baseWebServiceUrl + "/api/Community/GetContactDetails")
        static let communityBoardMemebersEndPoint = Foundation.URL(string: baseWebServiceUrl + "/api/Community/GetCommunityBoardMembers")
        static let getFailureReportsEndPoint = Foundation.URL(string: baseWebServiceUrl + "/api/Community/GetFailureReports")
        static let checkIfCommunityMemberEndPoint = Foundation.URL(string: baseWebServiceUrl + "/api/Community/checkIfCommunityMember")
    
        static let getFinancesEndPoint = Foundation.URL(string: baseWebServiceUrl + "/api/Finance/GetFinances")
    
        static let getFailureSubjects = Foundation.URL(string: baseWebServiceUrl + "/api/Dictionaries/GetFailureSubjects")
        static let newFailureReport = Foundation.URL(string: baseWebServiceUrl + "/api/Community/RegisterFailureReport")
        static let getAnnouncements = Foundation.URL(string: baseWebServiceUrl + "/api/Community/GetAnnouncements")
    
        static let paymentStatusEndpoint = baseWebServiceUrl + "/pl/payment/przelewy"
    
        static let getEmails = Foundation.URL(string: baseWebServiceUrl + "/api/Account/GetEmails")
        static let getOrderAcceptCost = Foundation.URL(string: baseWebServiceUrl + "/api/Account/contact/serviceEnabled")
    }

    struct ContentType {
        static let xwwwForm = "application/x-www-form-urlencoded"
        static let json = "application/json"
    }

    struct Constants {
        
        static let APIKey = "058b1cda-9f08-400b-9da7-dda747e91cd0"
        static let defaultErrorMessage = NSLocalizedString("Wystąpił błąd", comment: "")
        
        static let DefaultCulture = "pl-PL"
        static let DefaultCountryCode = "PL"
        
        static let MaxActivatingCodeLength = 12
        static let TokenPrefix = "Bearer"
        
        static let MinPhoneNumberLength = 9
        static let MaxPhoneNumberLength = 30
        
        static let MinPasswordLength = 6
        static let MaxPasswordLength = 30
        
        static let MinLoginLength = 5
        static let MaxLoginLength = 20
        
        static let MinUsernameLength = 2
        static let MaxUsernameLength = 50
        
        static let MinSurnameLength = 2
        static let MaxSurnameLength = 200
        
        static let MinStreetNameLength = 2
        static let MaxStreetNameLength = 300
        
        static let MinPostalCodeLength = 5
        static let MaxPostalCodeLength = 50
        
        static let MinCityNameLength = 1
        static let MaxCityNameLength = 200
        
        static let MinAddressNumberLength = 1
        static let MaxAddressNumberLength = 6

        static let MinDescriptionLength = 3
        static let MinCompanyNameLength = 1
        static let MaxCompanyNameLength = 300

        static let MaxCompanyDescriptionLength = 500
        
        static let MaxAttachedPhotosSize = 446000
        
        static let NIPLength = 10
        static let MaxEmailAddressLength = 200
        
        static let MaxExpiredYearLength = 2
        static let MaxExpiredMonthLength = 2
        
        static let MaxCVVLength = 3
        static let MaxCreditCardNumberLength = 16
        
        static let KeychainUsername = "IServicer"
        
        static let defaultSegmentFontSize:CGFloat = 11
        static let TabBarViewControllersCount = 4
        static let DefaultFont = "Poppins-Regular"
        static let DefaultMediumFont = "Poppins-Medium"
        static let DefaultSemiBoldFont = "Poppins-SemiBold"
        static let DefaultBoldFont = "Poppins-Bold"
        static let DefaultUIEdgeInsets = UIEdgeInsets(top:10,left:14,bottom:10,right:14)
        static let SmallUIEdgeInsets = UIEdgeInsets(top:4,left:10,bottom:4,right:10)
        static let CellButtonUIEdgeInsets = UIEdgeInsets(top:7,left:12,bottom:7,right:12)
        static let DefaultCornerRadius:CGFloat = 10
        static let DefaultViewBorderWidth:CGFloat = 1
        static let CellButtonBorderWidth:CGFloat = 1.2
        static let MarkedViewBorderWidth:CGFloat = 2
        static let DefaultDateTimeFormat = "yyyy-MM-dd HH:mm:ss"
        static let DefaultDateTimeFormat2 = "dd-MM-yyyy HH:mm:ss"
        static let LiteralDateTimeFormat = "d MMMM yyyy, HH:mm"
        static let LiteralDateTimeWithDotFormat = "d MMMM yyyy HH.mm"
        static let LiteralDateformat = "d MMMM yyyy"
        static let TimeFormat = "HH.mm"
        static let ShordDateFormat = "yyyy-MM-dd"
        
        static let InactiveTitleColor = UIColor(red: 122/255, green: 130/255, blue: 132/255, alpha: 1)
        static let InactiveSubtitleColor = UIColor(red: 174/255, green: 174/255, blue: 176/255, alpha: 1)
        static let InactiveBorderColor = UIColor(red: 227/255, green: 227/255, blue: 227/255, alpha: 1)
        static let ActiveSubtitleColor = UIColor(red: 112/255, green: 111/255, blue: 116/255, alpha: 1)
        static let BrandColor = UIColor(red: 63/255, green: 156/255, blue: 255/255, alpha: 1) // #3F9CFF (Android @color/main)
        static let SelectedBrandColor = UIColor(red: 6/255, green: 75/255, blue: 238/255, alpha: 1) // #064BEE (Android M3 primary)
        static let CustomGreenColor = UIColor(red: 8/255, green: 131/255, blue: 0/255, alpha: 1)
        
        static let ThumbnailSize = CGSize(width: 300, height: 300)
        static let NavBarTitleTextAttribute: [NSAttributedString.Key: Any] = [
            .foregroundColor: Constants.BrandColor,
            .font: UIFont(name: Constants.DefaultFont, size: 14) ?? UIFont.systemFont(ofSize: 14)
        ]
    }

    public struct TableViewMessage {
        static let NoInternetConnection = NSLocalizedString("Brak połączenia z internetem.", comment: "")
        static let EmptyPendingOrders = NSLocalizedString("Nie posiadasz w tej chwili żadnych oczekujących zleceń.", comment: "")
        static let EmptyAcceptedOrders = NSLocalizedString("Nie posiadasz w tej chwili żadnych zaakceptowanych zleceń.", comment: "")
        static let EmptyBoard = NSLocalizedString("Lista członków zarządu jest pusta.", comment: "")
        static let EmptyFinishedOrders = NSLocalizedString("Nie posiadasz w tej chwili żadnych zakończonych zleceń.", comment: "")
        
        static let EmptyPendingServiceRequests = NSLocalizedString("Nie posiadasz w tej chwili żadnych oczekujących zleceń, prosze zwiększyć swój obszar działalności w ustawieniu profilu aby powiększyć grono potencjalnych klientów.", comment: "")
        static let EmptyAcceptedServiceRequests = NSLocalizedString("Nie posiadasz w tej chwili żadnych zaakceptowanych zleceń.", comment: "")
        static let EmptyFinishedServiceRequests = NSLocalizedString("Nie posiadasz w tej chwili żadnych zakończonych zleceń.", comment: "")
        
        static let NoOpinions = NSLocalizedString("Wykonawca nie ma wystawionych żadnych opinii", comment: "")
        
        static let NoServiceProvidersFound = NSLocalizedString("Nie znaleziono wykonawców", comment: "")
    }

    enum CountryCode: String {
        case PL
        case EN
    }

    enum Keychain:String {
        case token
        case userData
        case accountTypeId
        case deviceToken
        case isCommunityMember
    }

    enum AccountType:String {
        case Customer = "100000009"
        case ServiceProvider = "100000006"
    }

    enum SegueIdentifier:String {
        case Welcome
        case Login
        case Register
        case Profile
        case RegisterStep1
        case RegisterStep2
        case RegisterStep3
        case RegisterStep4
        case RegisterStep5
        case RegisterStep6
        case RecommendApp
        case OrderServiceStep1
        case OrderServiceStep2
        case OrderServiceStep3
        case AttachedServiceImage
        case OrderServiceStep4
        case AddNewServiceAddress
        case OrderServiceStep5
        case ServiceProviderDescription
        case ServiceRequestSummary
        case PendingServiceRequests
        case ContactWithCustomer
        case MyOrders
        
        case SaveEventInCalendar
        case AskAgain
        case RateFinishedOrder
        case PendingServiceRequestDetails
        case AcceptedServiceRequestDetails
        case FinishedServiceRequestDetails
        
        case EditCustomerProfile
        case EditServiceProviderProfile
        
        case AddCreditCard
        case ShowCreditCardDetails
        
        case ChangePassword
        
        case ServiceMarket
        case Banner1
        case Banner2
        case Banner3
        case Banner4
    }

    enum CellIdentifier:String {
        case ServiceProvider
        case PendingOrder
        case FinishedOrder
        case AcceptedOrder
        case BoardMember
        case AcceptedServiceRequest
        case FinishedServiceRequest
        case PendingServiceRequest
        case ServiceCell
        case Rent
        case Failure
        case Announcement
        case Email
    }

    enum PlaceType : String {
        case OtherAddress = "100000000"
        case MyAddress = "100000001"
        case GPS = "100000002"
    }

    enum HTTPStatusCode : Int  {
        case continueRequest = 100
        case switchingProtocols = 101
        case connectionTimeout = 110
        case connectionRefused = 111
        
        case ok = 200
        case created = 201
        case accepted = 202
        case nonAuthoritativeInformation = 203
        case noContent = 204
        case resetContent = 205
        case partialContent = 206
        
        case multipleChoices = 300
        case movedPermanently = 301
        case found = 302
        case seeOther = 303
        case notModified = 304
        case useProxy = 305
        case switchProxy = 306
        case temporaryRedirect = 307
        case tooManyRedirects = 310
        
        case badRequest = 400
        case unAuthorized = 401
        case paymentRequired = 402
        case forbidden = 403
        case notFound = 404
        case methodNotAllowed = 405
        case notAcceptable = 406
        case proxyAuthenticationRequired = 407
        case requestTimeout = 408
        case conflict = 409
        case gone = 410
        case lengthRequired = 411
        case preconditionFailed = 412
        case requestEntityTooLarge = 413
        case requestURITooLong = 414
        case unsupportedMediaType = 415
        case requestedRangeNotSatisfiable = 416
        case expectationFailed = 417
        case imaTeapot = 418
        case unavailableForLegalReasons = 451
        
        case internalServerError = 500
        case notImplemented = 501
        case badGateway = 502
        case serviceUnavailable = 503
        case gatewayTimeout = 504
        case httpVersionNotSupported = 505
        case variantAlsoNegotiates = 506
        case insufficientStorage = 507
        case loopDetected = 508
        case notExtended = 510
        case networkAuthenticationRequired = 511
    }

    enum ButtonName {
        case cancelOrder
        case askAgain
        case closeOrder
        case acceptServiceRequest
        case rejectServiceRequest
        case rateOrder
        case showServiceRequestDetails
    }

let imageIndicators = ["A","B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P", "R", "S", "T", "U", "W", "X", "Y", "Z"]

let WSErrorDict = [
    
    HTTPStatusCode.unAuthorized.rawValue:
    NSLocalizedString("Sesja wygasła. Proszę zalogować się ponownie.", comment: ""),
        
    WSErrorCode.UnknownError.general.rawValue:
    NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.UnknownError.general.rawValue), comment: ""),
    
    WSErrorCode.UnknownError.undefined.rawValue:
    NSLocalizedString("Wystąpił błąd. Sprawdź czy jesteś podłączony do internetu.", comment: ""),

    
    //Token
    
    WSErrorCode.Token.incorrectLoginOrPassword.rawValue:
    NSLocalizedString("Nieprawidłowy login lub hasło.", comment: ""),
    
    WSErrorCode.Token.noUserDBConnection.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.Token.noUserDBConnection.rawValue), comment: ""),
    
    WSErrorCode.Token.noCRMConnection.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.Token.noCRMConnection.rawValue), comment: ""),
    
    //GetLoginExists
    
    WSErrorCode.GetLoginExists.general.rawValue:
    NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetLoginExists.general.rawValue), comment: ""),
    
    WSErrorCode.GetLoginExists.userExists.rawValue:
    NSLocalizedString("Użytkownik już istnieje.", comment: ""),
    
    WSErrorCode.GetLoginExists.loginEmpty.rawValue:
    NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetLoginExists.loginEmpty.rawValue), comment: ""),
    
    //GetCountries
    
    WSErrorCode.GetCountries.general.rawValue:
    NSLocalizedString("Wystąpił błąd. Nie udało się załadować listy państw", comment: ""),
    
    //AccountVerification
    
    WSErrorCode.AccountVerification.sendingSMSIssue.rawValue:
    NSLocalizedString("Podany kod jest błędny lub nieważny. Proszę wygenerować jeszcze raz.", comment: ""),
    
    
    //GetAccountType
    
    WSErrorCode.GetAccountType.general.rawValue:
    NSLocalizedString("Wystąpił błąd. Nie udało się pobrać listy typów użytkownika", comment: ""),
    
    //GetDistanceArea
    
    WSErrorCode.GetDistanceArea.general.rawValue:
    NSLocalizedString("Wystąpił błąd. Nie udało się pobrać listy odległości", comment: ""),
    
    //GetAllTypesServices
    
    WSErrorCode.GetAllTypesServices.general.rawValue:
    NSLocalizedString("Wystąpił błąd. Nie udało się pobrać listy usług", comment: ""),
    
    //CheckVerificationCode
    
    WSErrorCode.CheckVerificationCode.general.rawValue:
    NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.CheckVerificationCode.general.rawValue), comment: ""),

    WSErrorCode.CheckVerificationCode.invalidCode.rawValue:
    NSLocalizedString("Nieprawidłowy kod", comment: ""),

    WSErrorCode.CheckVerificationCode.codeEmpty.rawValue:
    NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.CheckVerificationCode.codeEmpty.rawValue), comment: ""),

    WSErrorCode.CheckVerificationCode.noParameter.rawValue:
    NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.CheckVerificationCode.noParameter.rawValue), comment: ""),

    //RegisterCustomer
    
    WSErrorCode.RegisterCustomer.general.rawValue:
    NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterCustomer.general.rawValue), comment: ""),
    
    WSErrorCode.RegisterCustomer.incorrectVerificationCode.rawValue:
    NSLocalizedString("Nieprawidłowy kod SMS.", comment: ""),
    
    WSErrorCode.RegisterCustomer.userExists.rawValue:
    NSLocalizedString("Użytkownik już istnieje. Podaj inny login.", comment: ""),
    
    WSErrorCode.RegisterCustomer.noContent.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterCustomer.noContent.rawValue), comment: ""),
    
    WSErrorCode.RegisterCustomer.languageNotFound.rawValue:
    NSLocalizedString("Niezdefiniowany język użytkownika.", comment: ""),
    
    WSErrorCode.RegisterCustomer.loginEmpty.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterCustomer.loginEmpty.rawValue), comment: ""),
    
    WSErrorCode.RegisterCustomer.incorrectLoginFormat.rawValue:
    NSLocalizedString("Niedozwolone znaki w loginie.", comment: ""),
    
    WSErrorCode.RegisterCustomer.incorrectLoginLength.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterCustomer.incorrectLoginLength.rawValue), comment: ""),
    
    WSErrorCode.RegisterCustomer.phoneNumberEmpty.rawValue:
    NSLocalizedString("Numer telefonu nie może być pusty.", comment: ""),
    
    WSErrorCode.RegisterCustomer.incorrectPhoneNumberFormat.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterCustomer.incorrectPhoneNumberFormat.rawValue), comment: ""),
    
    WSErrorCode.RegisterCustomer.incorrectPhoneNumberLength.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterCustomer.incorrectPhoneNumberLength.rawValue), comment: ""),
    
    WSErrorCode.RegisterCustomer.passwordEmpty.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterCustomer.passwordEmpty.rawValue), comment: ""),
    
    WSErrorCode.RegisterCustomer.tooShortPassword.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterCustomer.tooShortPassword.rawValue), comment: ""),
    
    WSErrorCode.RegisterCustomer.tooLongPassword.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterCustomer.tooLongPassword.rawValue), comment: ""),
    
    WSErrorCode.RegisterCustomer.nameEmpty.rawValue:
    NSLocalizedString("Imię nie może być puste.", comment: ""),
    
    WSErrorCode.RegisterCustomer.incorrectNameFormat.rawValue:
    NSLocalizedString("Niedozwolone znaki w imieniu.", comment: ""),
    
    WSErrorCode.RegisterCustomer.incorrectNameLength.rawValue:
    NSLocalizedString("Imię powinno mieć co najmniej " + String(Constants.MinUsernameLength) + " i maksymalnie " + String(Constants.MaxUsernameLength) + " znaków.", comment: ""),

    WSErrorCode.RegisterCustomer.surnameEmpty.rawValue:
    NSLocalizedString("Nazwisko nie może być puste.", comment: ""),
    
    WSErrorCode.RegisterCustomer.incorrectSurnameFormat.rawValue:
    NSLocalizedString("Niedozwolone znaki w nazwisku.", comment: ""),
    
    WSErrorCode.RegisterCustomer.incorrectSurnameLength.rawValue:
    NSLocalizedString("Nazwisko powinno mieć co najmniej " + String(Constants.MinSurnameLength) + " i maksymalnie " + String(Constants.MaxSurnameLength) + " znaków.", comment: ""),
    
    WSErrorCode.RegisterCustomer.streetNameEmpty.rawValue:
    NSLocalizedString("Nazwa ulicy nie może być pusta.", comment: ""),
    
    WSErrorCode.RegisterCustomer.incorrectStreetNameFormat.rawValue:
    NSLocalizedString("Niedozwolone znaki w nazwie ulicy.", comment: ""),
    
    WSErrorCode.RegisterCustomer.incorrectStreetNameLength.rawValue:
    NSLocalizedString("Nazwa ulicy powinna mieć co najmniej " + String(Constants.MinStreetNameLength) + " i maksymalnie " + String(Constants.MaxStreetNameLength) + " znaków.", comment: ""),
    
    WSErrorCode.RegisterCustomer.postalCodeEmpty.rawValue:
    NSLocalizedString("Kod pocztowy nie może być pusty.", comment: ""),
    
    WSErrorCode.RegisterCustomer.incorrectPostalCodeLength.rawValue:
    NSLocalizedString("Nieprawidłowa długość kodu pocztowego.", comment: ""),
    
    WSErrorCode.RegisterCustomer.verificationCodeEmpty.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterCustomer.verificationCodeEmpty.rawValue), comment: ""),
    
    WSErrorCode.RegisterCustomer.incorrectVerificationCodeLength.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterCustomer.incorrectVerificationCodeLength.rawValue), comment: ""),
    
    WSErrorCode.RegisterCustomer.cityNameEmpty.rawValue:
    NSLocalizedString("Nazwa miasta nie może być pusta.", comment: ""),
    
    WSErrorCode.RegisterCustomer.incorrectCityNameFormat.rawValue:
    NSLocalizedString("Nieprawidłowe znaki w nazwie miasta.", comment: ""),
    
    WSErrorCode.RegisterCustomer.incorrectCityNameLength.rawValue:
    NSLocalizedString("Nazwa miasta powinna mieć co najmniej " + String(Constants.MinCityNameLength) + " i maksymalnie " + String(Constants.MaxCityNameLength) + " znaków.", comment: ""),
    
    WSErrorCode.RegisterCustomer.accountTypeEmpty.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterCustomer.accountTypeEmpty.rawValue), comment: ""),
    
    WSErrorCode.RegisterCustomer.codeCountryEmpty.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterCustomer.codeCountryEmpty.rawValue), comment: ""),
    
    WSErrorCode.RegisterCustomer.addressNumberEmpty.rawValue:
    NSLocalizedString("Numer budynku/mieszkania nie może być pusty.", comment: ""),
    
    WSErrorCode.RegisterCustomer.incorrectAddressNumberFormat.rawValue:
    NSLocalizedString("Nieprawidłowy format numeru budynku/mieszkania.", comment: ""),
    
    WSErrorCode.RegisterCustomer.incorrectAddressNumberLength.rawValue:
    NSLocalizedString("Numer budynku/mieszkania powinien mieć co najmniej" + String(Constants.MinAddressNumberLength) + " i maksymalnie " + String(Constants.MaxAddressNumberLength) + " znaków.", comment: ""),
    
    WSErrorCode.RegisterCustomer.countryIdEmpty.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterCustomer.countryIdEmpty.rawValue), comment: ""),

    WSErrorCode.RegisterCustomer.incorrectCountryId.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterCustomer.incorrectCountryId.rawValue), comment: ""),

    WSErrorCode.RegisterCustomer.addressNotFoundInGoogleAPI.rawValue:
    NSLocalizedString("Nie znaleziono adresu. Sprawdź wprowadzone dane.", comment: ""),
    
    //RegisterServiceProvider
    
    WSErrorCode.RegisterServiceProvider.noContent.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterServiceProvider.noContent.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceProvider.languageNotFound.rawValue:
    NSLocalizedString("Niezdefiniowany język użytkownika.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.loginEmpty.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterServiceProvider.loginEmpty.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceProvider.incorrectLoginFormat.rawValue:
    NSLocalizedString("Niedozwolone znaki w loginie.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.incorrectLoginLength.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterServiceProvider.incorrectLoginLength.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceProvider.phoneNumberEmpty.rawValue:
    NSLocalizedString("Numer telefonu nie może być pusty.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.incorrectPhoneNumberFormat.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterServiceProvider.incorrectPhoneNumberFormat.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceProvider.incorrectPhoneNumberLength.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterServiceProvider.incorrectPhoneNumberLength.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceProvider.passwordEmpty.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterServiceProvider.passwordEmpty.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceProvider.tooShortPassword.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterServiceProvider.tooShortPassword.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceProvider.tooLongPassword.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterServiceProvider.tooLongPassword.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceProvider.nameEmpty.rawValue:
    NSLocalizedString("Imię nie może być puste.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.incorrectNameFormat.rawValue:
    NSLocalizedString("Niedozwolone znaki w imieniu.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.incorrectNameLength.rawValue:
    NSLocalizedString(NSLocalizedString("Imię powinno mieć co najmniej " + String(Constants.MinUsernameLength) + " i maksymalnie " + String(Constants.MaxUsernameLength) + " znaków.", comment: ""), comment: ""),
    
    WSErrorCode.RegisterServiceProvider.streetNameEmpty.rawValue:
    NSLocalizedString("Nazwa ulicy nie może być pusta.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.incorrectStreetNameFormat.rawValue:
    NSLocalizedString("Niedozwolone znaki w nazwie ulicy.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.incorrectStreetNameLength.rawValue:
    NSLocalizedString("Nazwa ulicy powinna mieć co najmniej " + String(Constants.MinStreetNameLength) + " i maksymalnie " + String(Constants.MaxStreetNameLength) + " znaków.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.surnameEmpty.rawValue:
    NSLocalizedString("Nazwisko nie może być puste.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.incorrectSurnameFormat.rawValue:
    NSLocalizedString("Niedozwolone znaki w nazwisku.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.incorrectSurnameLength.rawValue:
    NSLocalizedString("Nazwisko powinno mieć co najmniej" + String(Constants.MinSurnameLength) + " i maksymalnie " + String(Constants.MaxSurnameLength) + " znaków.", comment: ""),

    WSErrorCode.RegisterServiceProvider.postalCodeEmpty.rawValue:
    NSLocalizedString("Kodu pocztowy nie może być pusty.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.incorrectPostalCodeLength.rawValue:
    NSLocalizedString("Nieprawidłowa długość kodu pocztowego.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.verificationCodeEmpty.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterServiceProvider.verificationCodeEmpty.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceProvider.incorrectVerificationCodeLength.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterServiceProvider.incorrectVerificationCodeLength.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceProvider.cityNameEmpty.rawValue:
    NSLocalizedString("Nazwa miasta nie może być pusta.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.incorrectCityNameFormat.rawValue:
    NSLocalizedString("Nieprawidłowe znaki w nazwie miasta.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.incorrectCityNameLength.rawValue:
    NSLocalizedString("Nazwa miasta powinna mieć co najmniej " + String(Constants.MinCityNameLength) + " i maksymalnie " + String(Constants.MaxCityNameLength) + " znaków.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.accountTypeEmpty.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterServiceProvider.accountTypeEmpty.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceProvider.codeCountryEmpty.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterServiceProvider.codeCountryEmpty.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceProvider.addressNumberEmpty.rawValue:
    NSLocalizedString("Numer budynku/mieszkania nie może być pusty.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.incorrectAddressNumberFormat.rawValue:
    NSLocalizedString("Nieprawidłowy format numeru budynku/mieszkania.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.incorrectAddressNumberLength.rawValue:
    NSLocalizedString("Numer budynku/mieszkania powinien mieć co najmniej" + String(Constants.MinAddressNumberLength) + " i maksymalnie " + String(Constants.MaxAddressNumberLength) + " znaków.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.countryIdEmpty.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterServiceProvider.countryIdEmpty.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceProvider.incorrectCountryId.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterServiceProvider.incorrectCountryId.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceProvider.companyNameEmpty.rawValue:
    NSLocalizedString("Nazwa firmy nie może być pusta.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.companyNameTooLong.rawValue:
    NSLocalizedString("Nazwa firmy powinna mieć maksymalnie " + String(Constants.MaxCompanyNameLength) + " znaków.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.emailAddressEmpty.rawValue:
    NSLocalizedString("Adres e-mail nie może być pusty.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.incorrectEmailAddressFormat.rawValue:
    NSLocalizedString("Adres e-mail jest nieprawidłowy.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.companyDescriptionEmpty.rawValue:
    NSLocalizedString("Opis firmy nie może być pusty.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.companyDescriptionTooLong.rawValue:
    NSLocalizedString("Opis firmy powinien mieć maksymalnie " + String(Constants.MaxCompanyDescriptionLength) + " znaków.", comment: ""),

    WSErrorCode.RegisterServiceProvider.companyBusinessAreaEmpty.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterServiceProvider.companyBusinessAreaEmpty.rawValue), comment: ""),

    WSErrorCode.RegisterServiceProvider.incorrectBusinessAreaFormat.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterServiceProvider.incorrectBusinessAreaFormat.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceProvider.serviceTypeEmpty.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterServiceProvider.serviceTypeEmpty.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceProvider.incorrectServiceTypeFormat.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterServiceProvider.incorrectServiceTypeFormat.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceProvider.nipEmpty.rawValue:
    NSLocalizedString("NIP nie może być pusty.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.incorrectNIPLength.rawValue:
    NSLocalizedString("NIP powinien mieć " + String(Constants.NIPLength) + " znaków.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.incorrectNIPFormat.rawValue:
    NSLocalizedString("Nieprawidłowy format NIP.", comment: ""),
        
    WSErrorCode.RegisterServiceProvider.incorrectVerificationCode.rawValue:
    NSLocalizedString("Wystąpił błąd:" + String(WSErrorCode.RegisterServiceProvider.incorrectVerificationCode.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceProvider.general.rawValue:
    NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterServiceProvider.general.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceProvider.userExists.rawValue:
    NSLocalizedString("Użytkownik już istnieje. Podaj inny login.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.emailAddressTooLong.rawValue:
    NSLocalizedString("Adres e-mail powinien mieć maksymalnie" + String(Constants.NIPLength) + " znaków.", comment: ""),
    
    WSErrorCode.RegisterServiceProvider.addressNotFoundInGoogleAPI.rawValue:
    NSLocalizedString("Nie znaleziono adresu. Sprawdź wprowadzone dane.", comment: ""),
    
    //GetUser
    
    WSErrorCode.GetUser.general.rawValue:
    NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetUser.general.rawValue), comment: ""),
    
    WSErrorCode.GetUser.unAuthorized.rawValue:
    NSLocalizedString("Sesja wygasła. Zostaniesz przekierowany na strone logowania."  + String(WSErrorCode.GetUser.unAuthorized.rawValue), comment: ""),
    
    //GetServiceProviders
    
    WSErrorCode.GetServiceProviders.general.rawValue:
    NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProviders.general.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProviders.noServiceIdParameter.rawValue:
    NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProviders.noServiceIdParameter.rawValue), comment: ""),

    WSErrorCode.GetServiceProviders.incorrectServiceId.rawValue:
    NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProviders.incorrectServiceId.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProviders.unAuthorized.rawValue:
    NSLocalizedString("Sesja wygasła. Zostaniesz przekierowany do okna logowania.", comment: ""),
    
    WSErrorCode.GetServiceProviders.noParameters.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProviders.noParameters.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProviders.noPlaceTypeParameter.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProviders.noPlaceTypeParameter.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProviders.incorrectPlaceType.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProviders.incorrectPlaceType.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProviders.placeTypeNotInRange.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProviders.placeTypeNotInRange.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProviders.noCountryIdParameter.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProviders.noCountryIdParameter.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProviders.countryIdIncorrectFormat.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProviders.countryIdIncorrectFormat.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProviders.noStreetParameter.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProviders.noStreetParameter.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProviders.streetIncorrectLength.rawValue:
        NSLocalizedString("Nieprawidłowa długość nazwy ulicy", comment: ""),
    
    WSErrorCode.GetServiceProviders.noPostalCodeParameter.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProviders.noPostalCodeParameter.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProviders.postalCodeIncorrectLength.rawValue:
        NSLocalizedString("Nieprawidłowa długość kodu pocztowego", comment: ""),
    
    WSErrorCode.GetServiceProviders.noCityParameter.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProviders.noCityParameter.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProviders.cityIncorrectLength.rawValue:
        NSLocalizedString("Nieprawidłowa długość nazwy miasta", comment: ""),
    
    WSErrorCode.GetServiceProviders.noNumberParameter.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProviders.noNumberParameter.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProviders.numberIncorrectFormat.rawValue:
        NSLocalizedString("Nieprawidłowy format numeru mieszkania", comment: ""),
    
    WSErrorCode.GetServiceProviders.numberIncorrectLength.rawValue:
        NSLocalizedString("Nieprawidłowa długość numeru mieszkania", comment: ""),
    
    WSErrorCode.GetServiceProviders.coordinatesNotFound.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProviders.coordinatesNotFound.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProviders.noLongitudeParameter.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProviders.noLongitudeParameter.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProviders.longitudeIncorrectFormat.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProviders.longitudeIncorrectFormat.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProviders.noLatitudeParameter.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProviders.noLatitudeParameter.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProviders.latitudeIncorrectFormat.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProviders.latitudeIncorrectFormat.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProviders.incorrectCoordinates.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProviders.incorrectCoordinates.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProviders.serviceIdNotFound.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProviders.serviceIdNotFound.rawValue), comment: ""),
    
    //RequestContacts
    WSErrorCode.RequestContacts.unAuthorized.rawValue:
    NSLocalizedString("Sesja wygasła. Zostaniesz przekierowany do okna logowania.", comment: ""),
    
    //RegisterServiceRequest
    WSErrorCode.RegisterServiceRequest.general.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterServiceRequest.general.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceRequest.unAuthorized.rawValue:
        NSLocalizedString("Sesja wygasła. Zostaniesz przekierowany do okna logowania.", comment: ""),
    
    WSErrorCode.RegisterServiceRequest.noParameters.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterServiceRequest.noParameters.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceRequest.noPlaceTypeParameter.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterServiceRequest.noPlaceTypeParameter.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceRequest.incorrectPlaceType.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterServiceRequest.incorrectPlaceType.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceRequest.placeTypeNotInRange.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterServiceRequest.placeTypeNotInRange.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceRequest.noCountryIdParameter.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterServiceRequest.noCountryIdParameter.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceRequest.countryIdIncorrectFormat.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterServiceRequest.countryIdIncorrectFormat.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceRequest.noStreetParameter.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterServiceRequest.noStreetParameter.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceRequest.streetIncorrectLength.rawValue:
        NSLocalizedString("Nieprawidłowa długość nazwy ulicy", comment: ""),
    
    WSErrorCode.RegisterServiceRequest.noPostalCodeParameter.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterServiceRequest.noPostalCodeParameter.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceRequest.postalCodeIncorrectLength.rawValue:
        NSLocalizedString("Nieprawidłowa długość kodu pocztowego", comment: ""),
    
    WSErrorCode.RegisterServiceRequest.noCityParameter.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterServiceRequest.noCityParameter.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceRequest.cityIncorrectLength.rawValue:
        NSLocalizedString("Nieprawidłowa długość nazwy miasta", comment: ""),
    
    WSErrorCode.RegisterServiceRequest.noNumberParameter.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterServiceRequest.noNumberParameter.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceRequest.numberIncorrectFormat.rawValue:
        NSLocalizedString("Nieprawidłowy format numeru mieszkania", comment: ""),
    
    WSErrorCode.RegisterServiceRequest.numberIncorrectLength.rawValue:
        NSLocalizedString("Nieprawidłowa długość numeru mieszkania", comment: ""),
    
    WSErrorCode.RegisterServiceRequest.coordinatesNotFound.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterServiceRequest.coordinatesNotFound.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceRequest.noLongitudeParameter.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterServiceRequest.noLongitudeParameter.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceRequest.longitudeIncorrectFormat.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterServiceRequest.longitudeIncorrectFormat.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceRequest.noLatitudeParameter.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterServiceRequest.noLatitudeParameter.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceRequest.latitudeIncorrectFormat.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterServiceRequest.latitudeIncorrectFormat.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceRequest.incorrectCoordinates.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterServiceRequest.incorrectCoordinates.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceRequest.serviceIdNotFound.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterServiceRequest.serviceIdNotFound.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceRequest.incorrectStartDate.rawValue:
        NSLocalizedString("Nieprawidłowa data rozpoczęcia", comment: ""),
    
    WSErrorCode.RegisterServiceRequest.moreThan3Photos.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterServiceRequest.moreThan3Photos.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceRequest.photoIsNotJPG.rawValue:
    NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterServiceRequest.photoIsNotJPG.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceRequest.incorrectEndDate.rawValue:
        NSLocalizedString("Nieprawidłowa data zakończenia", comment: ""),
    
    WSErrorCode.RegisterServiceRequest.noServiceProviderIdParameter.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterServiceRequest.noServiceProviderIdParameter.rawValue), comment: ""),

    WSErrorCode.RegisterServiceRequest.incorrectServiceProviderId.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.RegisterServiceRequest.incorrectServiceProviderId.rawValue), comment: ""),
    
    WSErrorCode.RegisterServiceRequest.issueDescriptionLengthExceeded.rawValue:
        NSLocalizedString("Nieprawidłowa długość opisu problemu", comment: ""),
    
    //GetServicesGroups
    WSErrorCode.GetServicesGroups.general.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServicesGroups.general.rawValue), comment: ""),
    
    WSErrorCode.GetServicesGroups.unAuthorized.rawValue:
        NSLocalizedString("Sesja wygasła. Zostaniesz przekierowany do okna logowania.", comment: ""),
    
    //GetService
    WSErrorCode.GetService.general.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetService.general.rawValue), comment: ""),
    
    WSErrorCode.GetService.unAuthorized.rawValue:
        NSLocalizedString("Sesja wygasła. Zostaniesz przekierowany do okna logowania.", comment: ""),
    
    WSErrorCode.GetService.noServiceGroupIdParameter.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetService.noServiceGroupIdParameter.rawValue), comment: ""),
    
    WSErrorCode.GetService.incorrectServiceGroupId.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetService.incorrectServiceGroupId.rawValue), comment: ""),
    
    //GetServiceProvider
    WSErrorCode.GetServiceProvider.general.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProvider.general.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProvider.unAuthorized.rawValue:
        NSLocalizedString("Sesja wygasła. Zostaniesz przekierowany do okna logowania.", comment: ""),
    
    WSErrorCode.GetServiceProvider.incorrectCulture.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProvider.incorrectCulture.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProvider.noUserIdParameter.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProvider.noUserIdParameter.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProvider.incorrectUserId.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProvider.incorrectUserId.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProvider.userIdNotFound.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProvider.userIdNotFound.rawValue), comment: ""),
    
    //GetServiceProviderOpinions
    WSErrorCode.GetServiceProviderOpinions.general.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProviderOpinions.general.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProviderOpinions.unAuthorized.rawValue:
        NSLocalizedString("Sesja wygasła. Zostaniesz przekierowany do okna logowania.", comment: ""),
    
    WSErrorCode.GetServiceProviderOpinions.noUserIdParameter.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProviderOpinions.noUserIdParameter.rawValue), comment: ""),
    
    WSErrorCode.GetServiceProviderOpinions.incorrectUserId.rawValue:
        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.GetServiceProviderOpinions.incorrectUserId.rawValue), comment: ""),
    
//    //DeletePendingOrder
//    WSErrorCode.DeletePendingOrder.InvalidOrderId.rawValue:
//        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.DeletePendingOrder.InvalidOrderId.rawValue), comment: ""),
//    
//    WSErrorCode.DeletePendingOrder.NoOrderIdParameter.rawValue:
//        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.DeletePendingOrder.NoOrderIdParameter.rawValue), comment: ""),
//    
//    //CloseOrder
//    WSErrorCode.CloseOrder.InvalidOrderId.rawValue:
//        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.CloseOrder.InvalidOrderId.rawValue), comment: ""),
//    
//    WSErrorCode.CloseOrder.NoOrderIdParameter.rawValue:
//        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.CloseOrder.NoOrderIdParameter.rawValue), comment: ""),
//    
//    WSErrorCode.CloseOrder.NoInputParameter.rawValue:
//        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.CloseOrder.NoInputParameter.rawValue), comment: ""),
//    
//    //SetOrderOpinion
//    WSErrorCode.SetOrderOpinion.InvalidOrderId.rawValue:
//        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.SetOrderOpinion.InvalidOrderId.rawValue), comment: ""),
//    
//    WSErrorCode.SetOrderOpinion.NoOrderIdParameter.rawValue:
//        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.SetOrderOpinion.NoOrderIdParameter.rawValue), comment: ""),
//    
//    WSErrorCode.SetOrderOpinion.NoRatingParameter.rawValue:
//        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.SetOrderOpinion.NoRatingParameter.rawValue), comment: ""),
//    
//    WSErrorCode.SetOrderOpinion.InvalidRating.rawValue:
//        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.SetOrderOpinion.InvalidRating.rawValue), comment: ""),
//    
//    WSErrorCode.SetOrderOpinion.EmptyOpinion.rawValue:
//        NSLocalizedString("Opinia nie może być pusta", comment: ""),
//    
//    //SetDatesAndIssueDescription
//    WSErrorCode.SetDatesAndIssueDescription.InvalidOrderId.rawValue:
//        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.SetDatesAndIssueDescription.InvalidOrderId.rawValue), comment: ""),
//
//    WSErrorCode.SetDatesAndIssueDescription.NoOrderIdParameter.rawValue:
//        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.SetDatesAndIssueDescription.NoOrderIdParameter.rawValue), comment: ""),
//    
//    WSErrorCode.SetDatesAndIssueDescription.InvalidStartDate.rawValue:
//        NSLocalizedString("Nieprawidłowa data rozpoczęcia usługi", comment: ""),
//    
//    WSErrorCode.SetDatesAndIssueDescription.NoInputParameter.rawValue:
//        NSLocalizedString("Wystąpił błąd:"  + String(WSErrorCode.SetDatesAndIssueDescription.NoInputParameter.rawValue), comment: ""),

]


enum WSErrorCode {
    
    enum UnknownError :Int {
        case general = 0
        case undefined = -1
    }
    
    enum Token : Int {
        case incorrectLoginOrPassword = 107
        case noUserDBConnection = 109
        case noCRMConnection = 110
    }
    
    enum GetLoginExists : Int {
        case general = 014
        case userExists = 036
        case loginEmpty = 108
    }
    
    enum GetDistanceArea : Int {
        case general = 013
    }
    
    enum GetAllTypesServices : Int {
        case general = 012
    }
    
    enum AccountVerification : Int {
        case general = 005
        case sendingSMSIssue = 004
    }
    
    enum CheckVerificationCode : Int {
        case general = 008
        case invalidCode = 006
        case codeEmpty = 007
        case noParameter = 172
    }
    
    enum GetCountries : Int {
        case general = 009
    }
    
    enum GetAccountType : Int {
        case general = 048 
    }

    enum RegisterCustomer : Int {
        case general = 051
        case incorrectVerificationCode = 030
        case userExists = 031
        case noContent = 071
        case languageNotFound = 072
        case loginEmpty = 074
        case incorrectLoginFormat = 075
        case incorrectLoginLength = 076
        case phoneNumberEmpty = 077
        case incorrectPhoneNumberFormat = 078
        case incorrectPhoneNumberLength = 079
        case passwordEmpty = 080
        case tooShortPassword = 081
        case tooLongPassword = 082
        case nameEmpty = 084
        case incorrectNameFormat = 085
        case incorrectNameLength = 086
        case surnameEmpty = 087
        case incorrectSurnameFormat = 088
        case incorrectSurnameLength = 089
        case streetNameEmpty = 090
        case incorrectStreetNameFormat = 091
        case incorrectStreetNameLength = 092
        case postalCodeEmpty = 093
        case incorrectPostalCodeLength = 094
        case verificationCodeEmpty = 095
        case incorrectVerificationCodeLength = 096
        case cityNameEmpty = 097
        case incorrectCityNameFormat = 098
        case incorrectCityNameLength = 099
        case accountTypeEmpty = 100
        case codeCountryEmpty = 101
        case addressNumberEmpty = 102
        case incorrectAddressNumberFormat = 103
        case incorrectAddressNumberLength = 104
        case countryIdEmpty = 105
        case incorrectCountryId = 106
        case addressNotFoundInGoogleAPI = 167
    }
    
    enum RegisterServiceProvider :Int {
        case noContent = 111
        case languageNotFound = 112
        case serviceTypeNotFound = 113
        case distanceAreaNotFound = 114
        case loginEmpty = 116
        case incorrectLoginFormat = 117
        case incorrectLoginLength = 118
        case phoneNumberEmpty = 119
        case incorrectPhoneNumberFormat = 120
        case incorrectPhoneNumberLength = 121
        case passwordEmpty = 122
        case tooShortPassword = 123
        case tooLongPassword = 124
        case nameEmpty = 125
        case incorrectNameFormat = 126
        case incorrectNameLength = 127
        case surnameEmpty = 128
        case incorrectSurnameFormat = 129
        case incorrectSurnameLength = 130
        case streetNameEmpty = 131
        case incorrectStreetNameFormat = 132
        case incorrectStreetNameLength = 133
        case postalCodeEmpty = 134
        case incorrectPostalCodeLength = 135
        case verificationCodeEmpty = 136
        case incorrectVerificationCodeLength = 137
        case cityNameEmpty = 138
        case incorrectCityNameFormat = 139
        case incorrectCityNameLength = 140
        case accountTypeEmpty = 141
        case codeCountryEmpty = 142
        case addressNumberEmpty = 143
        case incorrectAddressNumberFormat = 144
        case incorrectAddressNumberLength = 145
        case countryIdEmpty = 146
        case incorrectCountryId = 147
        case companyNameEmpty = 148
        case companyNameTooLong = 149
        case emailAddressEmpty = 150
        case incorrectEmailAddressFormat = 151
        case companyDescriptionEmpty = 152
        case companyDescriptionTooLong = 153
        case companyBusinessAreaEmpty = 154
        case incorrectBusinessAreaFormat = 155
        case serviceTypeEmpty = 156
        case incorrectServiceTypeFormat = 157
        case nipEmpty = 158
        case incorrectNIPLength = 159
        case incorrectNIPFormat = 160
        case incorrectVerificationCode = 161
        case general = 162
        case userExists = 163
        case emailAddressTooLong = 165
        case addressNotFoundInGoogleAPI = 166
        
    }
    
    enum GetUser : Int {
        case general = 049
        case unAuthorized = 171
    }
    
    enum GetServicesGroups : Int {
        case general = 019
        case unAuthorized = 245
    }
    
    enum GetService : Int {
        case general = 020
        case unAuthorized = 240
        case noServiceGroupIdParameter = 238
        case incorrectServiceGroupId = 239
    }
    
    enum GetServiceProviders:Int {
        case general = 016
        case noServiceIdParameter = 168
        case incorrectServiceId = 169
        case unAuthorized = 170
        case noParameters = 215
        case noPlaceTypeParameter = 216
        case incorrectPlaceType = 217
        case placeTypeNotInRange = 234
        case noCountryIdParameter = 218
        case countryIdIncorrectFormat = 219
        case noStreetParameter = 220
        case streetIncorrectLength = 221
        case noPostalCodeParameter = 222
        case postalCodeIncorrectLength = 223
        case noCityParameter = 224
        case cityIncorrectLength = 225
        case noNumberParameter = 226
        case numberIncorrectFormat = 227
        case numberIncorrectLength = 228
        case coordinatesNotFound = 235
        case noLongitudeParameter = 229
        case longitudeIncorrectFormat = 230
        case noLatitudeParameter = 231
        case latitudeIncorrectFormat = 232
        case incorrectCoordinates = 233
        case serviceIdNotFound = 236
    }
    
    enum RegisterServiceRequest :Int {
        case general = 015
        case unAuthorized = 174
        case noParameters = 175
        case noPlaceTypeParameter = 176
        case incorrectPlaceType = 177
        case placeTypeNotInRange = 178
        case noCountryIdParameter = 179
        case countryIdIncorrectFormat = 180
        case noStreetParameter = 181
        case streetIncorrectLength = 182
        case noPostalCodeParameter = 183
        case postalCodeIncorrectLength = 184
        case noCityParameter = 185
        case cityIncorrectLength = 186
        case noNumberParameter = 187
        case numberIncorrectFormat = 188
        case numberIncorrectLength = 189
        case coordinatesNotFound = 195
        case noLongitudeParameter = 190
        case longitudeIncorrectFormat = 191
        case noLatitudeParameter = 192
        case latitudeIncorrectFormat = 193
        case incorrectCoordinates = 194
        case incorrectStartDate = 196
        case moreThan3Photos = 197
        case photoIsNotJPG = 200
        case serviceIdNotFound = 201
        case incorrectEndDate = 202
        case noServiceProviderIdParameter = 203
        case incorrectServiceProviderId = 204
        case issueDescriptionLengthExceeded = 237
    }
    
    enum GetServiceProvider : Int {
        case general = 210
        case unAuthorized = 209
        case incorrectCulture = 211
        case noUserIdParameter = 212
        case incorrectUserId = 213
        case userIdNotFound = 214
    }
    
    enum GetServiceProviderOpinions : Int {
        case general = 205
        case unAuthorized = 206
        case noUserIdParameter = 207
        case incorrectUserId = 208
    }
    
    enum RequestContacts : Int {
        case general = 010
        case unAuthorized = 173
    }
    
    enum GetPendingOrders : Int {
        case general = 500
    }
    
    enum GetAcceptedOrders : Int {
        case general = 500
    }
    
    enum GetFinishedOrders : Int {
        case general = 500
    }
    
    enum DeletePendingOrder : Int {
        case invalidOrderId = 039
        case noOrderIdParameter = 168
        case general = 500
    }
    
    enum CloseOrder : Int {
        case invalidOrderId = 039
        case noOrderIdParameter = 168
        case general = 500
        case noInputParameter = 502
    }
    
    enum SetOrderOpinion : Int {
        case invalidOrderId = 039
        case noOrderIdParameter = 168
        case noRatingParameter = 254
        case invalidRating = 255
        case emptyOpinion = 256
        case general = 500
        case noInputParameter = 502
    }
    
    enum SetDatesAndIssueDescription : Int {
        case invalidOrderId = 039
        case noOrderIdParameter = 168
        case invalidStartDate = 252
        case general = 500
        case noInputParameter = 502
    }
}
