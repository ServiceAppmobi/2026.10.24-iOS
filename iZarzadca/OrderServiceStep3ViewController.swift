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
        ServiceTheme.styleAndroidGradientButton(goForwardButton)
        removePhotoButton.titleLabel?.font = ServiceTheme.mediumFont(14)

        Helper.AssignRevealMenuButton(self, menuButton: rightMenuButton, buttonBlueColor: true)
        
        imagePicker.delegate = self
        imageViews = [imageView1, imageView2, imageView3]
        for iv in imageViews {
            iv.layer.cornerRadius = 10
            iv.clipsToBounds = true
        }

        imageViewIndex = 0
        
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        navigationItem.title = NSLocalizedString("Zamówienie zlecenia", comment: "Tytul okienka do zamówienia zlecenia. Krok 3")
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        navigationItem.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: self, action: #selector(self.goBackToPreviousController(_:)))
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if let btn = goForwardButton {
            ServiceTheme.refreshAndroidGradientFrame(btn)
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
