//
//  ReplaceSegue.swift
//  iZarzadca
//
//  Created by Lukasz Borowko on 27/11/16.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import Foundation
import UIKit

class ReplaceSegue: UIStoryboardSegue {
    override func perform() {
        
        if var stack = source.navigationController?.viewControllers {
            stack.remove(at: stack.count - 1)       // remove current VC
            stack.insert(destination, at: stack.count) // add the new one
            source.navigationController?.setViewControllers(stack, animated: true) // boom!
        }
    }
}
