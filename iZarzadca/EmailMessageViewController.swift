//
//  EmailMessageViewController.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 15.05.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//

import UIKit

class EmailMessageViewController: UIViewController {

    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var messageBodyWebView: UIWebView!
    @IBAction func dismissButtonClicked(_ sender: Any) {
        self.dismiss(animated: true, completion: nil)
    }
    var email : Email?
    override func viewDidLoad() {
        super.viewDidLoad()

        // Do any additional setup after loading the view.
    }
    override func viewWillAppear(_ animated: Bool) {
        if let _email = email {
            self.titleLabel.text = _email.topic;
            if let body = _email.messageBody {
                self.messageBodyWebView.loadHTMLString(body, baseURL: nil)
            }
        }
    }
    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        // Dispose of any resources that can be recreated.
    }
    
    func fillEmail(_ email : Email)
    {
        self.email = email
    }
    /*
    // MARK: - Navigation

    // In a storyboard-based application, you will often want to do a little preparation before navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        // Get the new view controller using segue.destinationViewController.
        // Pass the selected object to the new view controller.
    }
    */

}
