//
//  Constants.swift
//  iZarzadca
//
//  Created by Borowko, Lukasz on 17.03.2016.
//  Copyright © 2016 iZarzadca. All rights reserved.

import Foundation

struct IZURL {
        // EU production API: parallel .NET 10 service hosted on AWS ECS.
        static let baseWebServiceUrl = "https://api.serviceapp.mobi"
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
        static let creditCardEndPoint = Foundation.URL(string: baseWebServiceUrl + "/api/Account/CreditCard")
        static let changePasswordEndPoint = Foundation.URL(string: baseWebServiceUrl + "/api/Account/ChangePassword")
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