//
//  BlueBorderView.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 10.04.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//

import UIKit

class BlueBorderView: UIView {

     override func draw(_ rect: CGRect) {
        let width = rect.width;
        let height = rect.height;
        let iZarzadcaBlue = UIColor(red: 0.349, green: 0.788, blue: 0.969, alpha: 1.000)
        
        //// Rectangle Drawing
        let rectanglePath = UIBezierPath(roundedRect: CGRect(x: 1, y: 1, width: (width - 2), height: (height - 2)), cornerRadius: 2)
        iZarzadcaBlue.setStroke()
        rectanglePath.lineWidth = 1
        rectanglePath.stroke()
        

    }
    

}
class GrayBorderView: UIView {
    
    override func draw(_ rect: CGRect) {
        let width = rect.width;
        let height = rect.height;
        let Gray = UIColor.lightGray
        //// Rectangle Drawing
        let rectanglePath = UIBezierPath(roundedRect: CGRect(x: 1, y: 1, width: (width - 2), height: (height - 2)), cornerRadius: 2)
        Gray.setStroke()
        rectanglePath.lineWidth = 1
        rectanglePath.stroke()
        
        
    }
    
    
}
