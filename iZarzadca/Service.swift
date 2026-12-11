//
//  Service.swift
//  iZarzadca
//
//  Created by Lukasz Borowko on 22/09/16.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import Foundation

class Service{
    var id:String = ""
    var name:String = ""
    var groupName:String = ""

    init(_ id:String, _ name:String, _ groupName:String = "") {
        self.id = id
        self.name = name
        self.groupName = groupName
    }

    convenience init(id: String, name: String, groupName: String = "") {
        self.init(id, name, groupName)
    }
}
