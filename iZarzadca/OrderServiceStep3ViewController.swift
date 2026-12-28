//
//  OrderServiceStep3.swift
//  iZarzadca
//
//  Created by Borowko, Lukasz on 19.06.2016.
//  Copyright © 2016 iZarzadca. All rights reserved.
//

import UIKit

class OrderServiceStep3ViewController: UIViewController, UIImagePickerControllerDelegate, UINavigationControllerDelegate {

    var startDate:String?
    var endDate:String?
    var serviceId:String?
    var serviceName:String?
    var serviceGroupName:String?
    var issueDescription = ""
    
    @IBOutlet private weak var goForwardButton: UIButton! {
        didSet {
            goForwardButton.contentEdgeInsets = Constants.DefaultUIEdgeInsets
            goForwardButton.layer.cornerRadius = Constants.DefaultCornerRadius
        }
    }
    
    @IBOutlet private weak var rightMenuButton: UIBarButtonItem!
    @IBOutlet private weak var imageView1: UIImageView!
    @IBOutlet private weak var imageView2: UIImageView!
    @IBOutlet private weak var imageView3: UIImageView!
    @IBOutlet private weak var removePhotoButton: UIButton!
    
    var imageViews = [UIImageView]()
    
    let imagePicker = UIImagePickerController()
    var imageViewIndex = 0
    
    @IBAction private func removePhoto(_ sender: UIButton) {
        
        imageViewIndex -= 1
        let imageView = imageViews[imageViewIndex]
        
        imageView.image = UIImage(named: "icoADD_PHOTO03")
        
        if imageViewIndex == 0 {
            removePhotoButton.isEnabled = false
            removePhotoButton.setTitleColor(UIColor.white, for: .normal)
        }
        
    }
    
    @IBAction private func goForward(_ sender: UIButton) {
        
        var attachedImagesSize = 0
        
        for iv in imageViews {
            if let image = iv.image {
                if let imgData: Data = UIImageJPEGRepresentation(image, 0.2) {
                    attachedImagesSize += imgData.count
                }
            }
        }
        
        //print(attachedImagesSize)
        
        guard attachedImagesSize <= Constants.MaxAttachedPhotosSize else {
            let alert = Helper.standardAlert(NSLocalizedString("Całkowity rozmiar wszystkich zdjęć jest za duży", comment: ""))
             present(alert, animated: true, completion: nil)
            
            return
        }
        
        performSegue(withIdentifier: SegueIdentifier.OrderServiceStep4.rawValue, sender: self)
    }

    
    @IBAction private func takePhoto(_ sender: UIButton) {
        if self.imageViewIndex < 3 {
            if UIImagePickerController.isSourceTypeAvailable(UIImagePickerControllerSourceType.camera) {
                
                imagePicker.sourceType = UIImagePickerControllerSourceType.camera;
                imagePicker.allowsEditing = true
                self.present(imagePicker, animated: true, completion: nil)
            }
        }
    }
    
    
    @IBAction private func choosePhoto(_ sender: UIButton?) {
        if self.imageViewIndex < 3 {
            if UIImagePickerController.isSourceTypeAvailable(UIImagePickerControllerSourceType.photoLibrary) {
                
                imagePicker.sourceType = UIImagePickerControllerSourceType.photoLibrary;
                imagePicker.allowsEditing = true
                self.present(imagePicker, animated: true, completion: nil)
            }
        }
    }
    
    @IBAction private func displayPhoto1(_ sender:UITapGestureRecognizer){
        if imageViewIndex > 0 {
            if imageView1.image != nil {
                self.performSegue(withIdentifier: SegueIdentifier.AttachedServiceImage.rawValue, sender: imageView1)
            }
        } else {
            choosePhoto(nil)
        }
    }
    
    @IBAction private func displayPhoto2(_ sender:UITapGestureRecognizer){
        if imageViewIndex > 1 {
            if imageView2.image != nil {
                self.performSegue(withIdentifier: SegueIdentifier.AttachedServiceImage.rawValue, sender: imageView2)
            }
        } else {
            choosePhoto(nil)
        }
    }
    
    @IBAction private func displayPhoto3(_ sender:UITapGestureRecognizer){
        if imageViewIndex > 2 {
            if imageView3.image != nil {
                self.performSegue(withIdentifier: SegueIdentifier.AttachedServiceImage.rawValue, sender: imageView3)
            }
        } else {
            choosePhoto(nil)
        }
    }

    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ServiceTheme.androidInputBg

        Helper.AssignRevealMenuButton(self, menuButton: rightMenuButton, buttonBlueColor: true)
        
        imagePicker.delegate = self
        imageViews = [imageView1, imageView2, imageView3]
        for iv in imageViews {
            iv.layer.cornerRadius = 10
            iv.clipsToBounds = true
        }

        imageViewIndex = 0
        buildModernStep3UI()
        OrderServiceProgressHeader.install(on: self, step: 3)
    }

    // Same layout language as Steps 1/2/4: grey background, white cards,
    // bold title, card-style actions and the shared primary footer button.
    private func buildModernStep3UI() {
        let m = ResponsiveMetrics.forView(view)

        // Reuse the storyboard's localized texts before hiding legacy views.
        var labels: [UILabel] = []
        var actionTitles: [String] = []
        func collect(_ v: UIView) {
            if let l = v as? UILabel, let t = l.text, !t.isEmpty { labels.append(l) }
            if let b = v as? UIButton, b !== goForwardButton, b !== removePhotoButton,
               let t = b.title(for: .normal), !t.isEmpty { actionTitles.append(t) }
            v.subviews.forEach(collect)
        }
        collect(view)
        labels.sort { $0.frame.minY < $1.frame.minY }
        let titleText = labels.first?.text ?? NSLocalizedString("Krok 3: Załącz zdjęcia (opcjonalnie)", comment: "")
        let subtitleText = labels.dropFirst().first?.text ?? ""
        let takeTitle = actionTitles.first ?? NSLocalizedString("Zrób zdjęcie", comment: "")
        let selectTitle = actionTitles.dropFirst().first ?? NSLocalizedString("Wybierz zdjęcie", comment: "")
        let removeTitle = removePhotoButton.title(for: .normal) ?? NSLocalizedString("Usuń zdjęcie", comment: "")

        view.subviews.forEach { $0.isHidden = true }
        let footer = installOrderPrimaryFooter(button: goForwardButton)

        let scrollView = UIScrollView()
        scrollView.backgroundColor = ServiceTheme.androidInputBg
        scrollView.alwaysBounceVertical = true
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.insertSubview(scrollView, belowSubview: footer)

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stack)

        let title = UILabel()
        title.text = titleText
        title.font = ServiceTheme.boldFont(m.fontSize(20))
        title.textColor = ServiceTheme.androidText1
        title.numberOfLines = 0
        stack.addArrangedSubview(title)

        if !subtitleText.isEmpty {
            let subtitle = UILabel()
            subtitle.text = subtitleText
            subtitle.font = ServiceTheme.regularFont(m.fontSize(15))
            subtitle.textColor = ServiceTheme.androidText1
            subtitle.numberOfLines = 0
            stack.addArrangedSubview(subtitle)
        }

        // Thumbnails card (existing image views + tap gestures preserved)
        let thumbsCard = ServiceTheme.makeMaterialCard(cornerRadius: 14)
        let thumbsRow = UIStackView()
        thumbsRow.axis = .horizontal
        thumbsRow.distribution = .fillEqually
        thumbsRow.spacing = 12
        thumbsRow.translatesAutoresizingMaskIntoConstraints = false
        thumbsCard.addSubview(thumbsRow)
        for iv in imageViews {
            var owner: UIView? = iv.superview
            while let o = owner {
                NSLayoutConstraint.deactivate(o.constraints.filter {
                    ($0.firstItem as? UIView) === iv || ($0.secondItem as? UIView) === iv
                })
                owner = o.superview
            }
            NSLayoutConstraint.deactivate(iv.constraints)
            iv.removeFromSuperview()
            iv.isHidden = false
            iv.isUserInteractionEnabled = true
            iv.backgroundColor = ServiceTheme.androidInputBg
            iv.layer.cornerRadius = 12
            iv.layer.borderWidth = 1
            iv.layer.borderColor = UIColor(red: 226/255.0, green: 232/255.0, blue: 240/255.0, alpha: 1).cgColor
            iv.clipsToBounds = true
            iv.translatesAutoresizingMaskIntoConstraints = false
            iv.heightAnchor.constraint(equalTo: iv.widthAnchor).isActive = true
            thumbsRow.addArrangedSubview(iv)
        }
        NSLayoutConstraint.activate([
            thumbsRow.topAnchor.constraint(equalTo: thumbsCard.topAnchor, constant: 14),
            thumbsRow.bottomAnchor.constraint(equalTo: thumbsCard.bottomAnchor, constant: -14),
            thumbsRow.leadingAnchor.constraint(equalTo: thumbsCard.leadingAnchor, constant: 14),
            thumbsRow.trailingAnchor.constraint(equalTo: thumbsCard.trailingAnchor, constant: -14)
        ])
        stack.addArrangedSubview(thumbsCard)

        func actionCard(title: String, symbol: String, action: Selector) -> UIButton {
            let b = UIButton(type: .system)
            b.setTitle(title, for: .normal)
            b.setTitleColor(ServiceTheme.androidText1, for: .normal)
            b.titleLabel?.font = ServiceTheme.semiboldFont(m.fontSize(15))
            b.setImage(UIImage(systemName: symbol), for: .normal)
            b.tintColor = ServiceTheme.androidMain
            b.contentHorizontalAlignment = .left
            b.contentEdgeInsets = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
            b.imageEdgeInsets = UIEdgeInsets(top: 0, left: 0, bottom: 0, right: 12)
            b.backgroundColor = ServiceTheme.m3Surface
            b.layer.cornerRadius = 12
            b.layer.borderWidth = 1
            b.layer.borderColor = ServiceTheme.androidMain.withAlphaComponent(0.35).cgColor
            b.layer.shadowColor = UIColor.black.cgColor
            b.layer.shadowOpacity = 0.05
            b.layer.shadowRadius = 6
            b.layer.shadowOffset = CGSize(width: 0, height: 2)
            b.heightAnchor.constraint(equalToConstant: m.inputHeight).isActive = true
            b.addTarget(self, action: action, for: .touchUpInside)
            return b
        }
        stack.addArrangedSubview(actionCard(title: takeTitle, symbol: "camera.fill", action: #selector(takePhoto(_:))))
        stack.addArrangedSubview(actionCard(title: selectTitle, symbol: "photo.fill", action: #selector(choosePhoto(_:))))

        // Remove photo as a secondary card button (existing outlet/action)
        NSLayoutConstraint.deactivate(removePhotoButton.constraints)
        removePhotoButton.removeFromSuperview()
        removePhotoButton.isHidden = false
        removePhotoButton.setTitle(removeTitle, for: .normal)
        removePhotoButton.setTitleColor(Constants.BrandColor, for: .normal)
        removePhotoButton.titleLabel?.font = ServiceTheme.semiboldFont(m.fontSize(15))
        removePhotoButton.backgroundColor = ServiceTheme.m3Surface
        removePhotoButton.layer.cornerRadius = 12
        removePhotoButton.layer.borderWidth = 1
        removePhotoButton.layer.borderColor = UIColor(red: 226/255.0, green: 232/255.0, blue: 240/255.0, alpha: 1).cgColor
        removePhotoButton.translatesAutoresizingMaskIntoConstraints = false
        removePhotoButton.heightAnchor.constraint(equalToConstant: m.secondaryButtonHeight).isActive = true
        stack.addArrangedSubview(removePhotoButton)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: footer.topAnchor),
            stack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 14),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: m.horizontalMargin),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -m.horizontalMargin),
            stack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -18)
        ])
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        navigationItem.title = NSLocalizedString("Zamówienie zlecenia", comment: "")
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        navigationItem.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: self, action: #selector(self.goBackToPreviousController(_:)))
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if let btn = goForwardButton {
            ServiceTheme.refreshAndroidGradientFrame(btn)
        }
        if let remove = removePhotoButton {
            remove.alpha = remove.isEnabled ? 1.0 : 0.45
            remove.setTitleColor(Constants.BrandColor, for: .normal)
        }
    }
    
  
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        
        if let identifier = segue.identifier {
        
            if identifier == SegueIdentifier.AttachedServiceImage.rawValue {
                if let imagevc = segue.destination as? ImageViewController {
                    if let imageView = sender as? UIImageView {
                        imagevc.image = imageView.image
                    }
                }
            }
            
            if identifier == SegueIdentifier.OrderServiceStep4.rawValue {
                if let os4vc = segue.destination as? OrderServiceStep4ViewController {
                    os4vc.startDate = startDate
                    os4vc.endDate = endDate
                    os4vc.serviceId = serviceId
                    os4vc.serviceName = self.serviceName
                    os4vc.serviceGroupName = serviceGroupName
                    os4vc.issueDescription = issueDescription
                    
                    if imageViewIndex > 0 {
                        os4vc.imageViews = imageViews[0...imageViewIndex-1]
                    }
                }
            }
        
        }
        
    }
    
    
    // MARK: - UIImagePickerControllerDelegate Methods
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        
        if let pickedImage = info[.originalImage] as? UIImage {

            if let resizedImage = pickedImage.scaleImageToSize(size: Constants.ThumbnailSize) {
            
                let imageView = self.imageViews[self.imageViewIndex]
                
                imageView.contentMode = .scaleAspectFit
                imageView.image = resizedImage
                
                removePhotoButton.isEnabled = true
                removePhotoButton.setTitleColor(Constants.BrandColor, for: .normal)
                
                self.imageViewIndex += 1
            }
            dismiss(animated: true, completion: nil)
        }
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        dismiss(animated: true, completion: nil)
    }
    
    deinit {
        print("deinit - OrderServiceStep3ViewController")
    }
    
}
