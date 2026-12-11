//
//  ImageViewController.swift
//  iZarzadca
//
//  Created by Borowko, Lukasz on 22.06.2016.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import UIKit

class ImageViewController: UIViewController {
    
    private var imageView = UIImageView()
    
    var image:UIImage? {
        get {
            return imageView.image
        }
        
        set {
            imageView.image = newValue
            imageView.sizeToFit()
        }
    }
    
    let color = UIColor.white
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        imageView.center = self.view.center
        view.addSubview(imageView)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        navigationItem.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: self, action: #selector(self.goBackToPreviousController(_:)))
    }
}
