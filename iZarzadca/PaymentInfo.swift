//
//  PaymentInfo.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 06.04.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//

import Foundation

class PaymentInfo : NSObject{
    var clientName : String = "";
    
    var clientAddress : String = "";
    var clientCity : String = "";
    var clientZipCode : String = "";
    var clientCountry : String = "PL";
    var clientEmail : String = "";
    var clientPhone : String = "";
    var amount : Int32 = 0;
    var transactionDescription : String = "";
    var transferLabel : String = "";
}
