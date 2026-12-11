//
//  UIControls.swift
//  iZarzadca
//
//  Created by Borowko, Lukasz on 15.07.2016.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import Foundation

extension UILabel {
    var substituteFontName : String {
        get { return self.font.fontName }
        set { self.font = UIFont(name: newValue, size: self.font.pointSize) }
    }
    
}

extension UIButton {
    var substituteFontName : String {
        get {
                if let titleLabel = self.titleLabel {
                    return titleLabel.font.fontName
                }
                return ""
            }
        
        set {
            if let titleLabel = self.titleLabel {
                titleLabel.font = UIFont(name: newValue, size: titleLabel.font.pointSize)
            }
        }
    }
}

private final class KeyboardDismissTapDelegate: NSObject, UIGestureRecognizerDelegate {
    static let shared = KeyboardDismissTapDelegate()

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        var current: UIView? = touch.view
        while let v = current {
            if v is UITextView || v is UITextField || v is UIControl || v.tag == 8801 {
                return false
            }
            current = v.superview
        }
        return true
    }
}

extension UIViewController {
    func hideKeyboardWhenTappedAround() {
        let tap = UITapGestureRecognizer(target: self, action: #selector(UIViewController.dismissKeyboard))
        tap.cancelsTouchesInView = false
        tap.delegate = KeyboardDismissTapDelegate.shared
        view.addGestureRecognizer(tap)
    }
    
    @objc func dismissKeyboard() {
        view.endEditing(true)
    }
    
    @objc func goBackToPreviousController(_ sender:UIBarButtonItem) {
        _ = navigationController?.popViewController(animated: true)
    }
}

extension UIImage {
    func makeImageWithColorAndSize(_ color: UIColor, size: CGSize) -> UIImage? {
        UIGraphicsBeginImageContextWithOptions(size, false, 0)
        color.setFill()
        UIRectFill(CGRect(x: 0, y: 0, width: size.width, height: size.height))
        let image = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return image
    }
    
    func scaleImageToSize(size: CGSize) -> UIImage? {
        UIGraphicsBeginImageContext(size)
        
        self.draw(in: CGRect(origin: CGPoint.zero, size: size))
        
        let scaledImage = UIGraphicsGetImageFromCurrentImageContext()
        
        UIGraphicsEndImageContext()
        
        return scaledImage
    }
}

