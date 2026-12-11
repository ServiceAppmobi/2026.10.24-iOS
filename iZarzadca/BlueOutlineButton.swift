//
//  BlueOutlineButton.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 07.04.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//

import UIKit

class BlueOutlineButton: UIButton {

    override init(frame: CGRect) {
        super.init(frame: frame)
        configureUnifiedStyle()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        configureUnifiedStyle()
    }

    private func configureUnifiedStyle() {
        backgroundColor = .white
        titleLabel?.font = ServiceTheme.boldFont(13)
        setTitleColor(DK.blue, for: .normal)
        layer.cornerRadius = 16
        layer.borderWidth = 1.2
        layer.borderColor = DK.blue.cgColor
        clipsToBounds = false
        layer.shadowColor = DK.blueGlow.cgColor
        layer.shadowOffset = CGSize(width: 0, height: 4)
        layer.shadowRadius = 6
        layer.shadowOpacity = 0.9
    }

    override public func layoutSubviews() {
        super.layoutSubviews()
        let r = min(16, bounds.height / 2)
        layer.cornerRadius = r
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: r).cgPath
    }
}
