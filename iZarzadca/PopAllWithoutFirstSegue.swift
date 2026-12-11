//
//  PopAllWithoutFirstSegue.swift
//  iZarzadca
//
//  Created by Lukasz Borowko on 06/12/16.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import UIKit

class PopAllWithoutFirstSegue: UIStoryboardSegue {
    override func perform() {
        if var stack = source.navigationController?.viewControllers {
            //stack.removeAll()
            //stack.remove(at: stack.count - 1)       // remove current VC
            var index = stack.count
            while stack.count > 1 {
                stack.remove(at: index - 1)
                index = stack.count
            }

            stack.insert(destination, at: stack.count) // add the new one
            source.navigationController?.setViewControllers(stack, animated: true) // boom!
        }
    }
}
