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
        buildDesign()
        // Do any additional setup after loading the view.
    }
    override func viewWillAppear(_ animated: Bool) {
        if let _email = email {
            self.titleLabel.text = _email.topic;
            if let body = _email.messageBody {
                self.messageBodyWebView.loadHTMLString(Self.styledBody(body), baseURL: nil)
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

    // MARK: - Design (app surface, white rounded card, gradient CLOSE)
    // Presentation only: the storyboard title label, web view and the
    // dismiss action are reused unchanged, so every received email is
    // shown and closed exactly as before, in the whole app's style.

    private func buildDesign() {
        overrideUserInterfaceStyle = .light
        // Keep the storyboard's (already localised) CLOSE caption.
        let closeTitle = allButtons(in: view).first?.title(for: .normal)
            ?? DK.tr("ZAMKNIJ", "CLOSE")
        view.subviews.forEach { $0.isHidden = true }
        view.backgroundColor = DK.surface

        // Title: bold dark navy, wraps in full instead of truncating.
        adopt(titleLabel)
        titleLabel.isHidden = false
        titleLabel.font = DK.font(18, .bold)
        titleLabel.textColor = DK.ink
        titleLabel.numberOfLines = 0
        titleLabel.lineBreakMode = .byWordWrapping
        view.addSubview(titleLabel)

        // Body: the same web view, inside a white rounded card; it
        // scrolls internally when the message is long.
        adopt(messageBodyWebView)
        messageBodyWebView.isHidden = false
        messageBodyWebView.backgroundColor = .white
        messageBodyWebView.isOpaque = true
        messageBodyWebView.layer.cornerRadius = 14
        messageBodyWebView.clipsToBounds = true
        messageBodyWebView.scrollView.showsVerticalScrollIndicator = false
        let card = DKCard([])
        card.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(messageBodyWebView)
        view.addSubview(card)

        // CLOSE: app primary button, pinned at the bottom like before.
        let close = DKButton(title: closeTitle, height: 54)
        close.onTap = { [weak self] in self?.dismissButtonClicked(self as Any) }
        view.addSubview(close)

        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            titleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            titleLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            card.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 12),
            card.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            card.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            card.bottomAnchor.constraint(equalTo: close.topAnchor, constant: -16),

            messageBodyWebView.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            messageBodyWebView.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            messageBodyWebView.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            messageBodyWebView.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16),

            close.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            close.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            close.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16)
        ])
    }

    /// Moves a storyboard view into the redesigned layout, dropping its
    /// storyboard constraints (the constraints above position it now).
    private func adopt(_ subview: UIView) {
        subview.removeFromSuperview()
        NSLayoutConstraint.deactivate(subview.constraints)
        subview.translatesAutoresizingMaskIntoConstraints = false
    }

    private func allButtons(in root: UIView) -> [UIButton] {
        root.subviews.flatMap { view -> [UIButton] in
            (view as? UIButton).map { [$0] } ?? allButtons(in: view)
        }
    }

    /// The received body, wording untouched, in the app font and colours
    /// instead of the web view's default serif. Full HTML documents keep
    /// their own markup (only a style block is added); fragments are
    /// wrapped; plain text keeps its line breaks.
    private static func styledBody(_ body: String) -> String {
        let style = """
        <style>
        body { font-family: -apple-system, 'Poppins', Helvetica, Arial, sans-serif !important;
               font-size: 15px; line-height: 1.6; color: #334155;
               margin: 0; padding: 0; word-wrap: break-word; overflow-wrap: break-word; }
        body * { font-family: -apple-system, 'Poppins', Helvetica, Arial, sans-serif !important; }
        p, li { color: #334155; }
        a { color: #2F80FF; }
        img, table { max-width: 100% !important; height: auto; }
        pre { white-space: pre-wrap; word-wrap: break-word; }
        </style>
        """
        let lower = body.lowercased()
        if lower.contains("<html") {
            if let headEnd = lower.range(of: "</head>") {
                let index = body.index(body.startIndex, offsetBy: lower.distance(from: lower.startIndex, to: headEnd.lowerBound))
                return String(body[..<index]) + style + String(body[index...])
            }
            return style + body
        }
        let isHTML = body.range(of: "<[a-zA-Z][^>]*>", options: .regularExpression) != nil
        let content = isHTML ? body : body
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\n", with: "<br>")
        return """
        <html><head><meta name="viewport" content="width=device-width, initial-scale=1">\(style)</head><body>\(content)</body></html>
        """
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
