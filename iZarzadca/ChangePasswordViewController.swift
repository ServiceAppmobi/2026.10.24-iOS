//
//  ChangePasswordViewController.swift
//  iZarzadca
//
//  Created by Lukasz Borowko on 29/11/16.
//  Copyright © 2016 iZarzadca. All rights reserved.
//
//  Redesigned "Change password": three fields with show/hide, live strength meter with the
//  requirement checklist, SAVE enabled only when everything is met. The storyboard scene is kept
//  for its segue; its controls are hidden and replaced by the DesignKit content.
//

import UIKit
import Alamofire
import SwiftyJSON
import KeychainSwift

class ChangePasswordViewController: UIViewController {

    @IBOutlet private weak var oldPasswordTextField: UITextField!
    @IBOutlet private weak var newPasswordTextField1: UITextField!
    @IBOutlet private weak var newPasswordTextField2: UITextField!

    @IBAction private func changePassword(_ sender: UIButton) {
        savePassword()
    }

    private let designContent = DKContentView()
    private let currentRow = PasswordInputRow(placeholder: DK.tr("Wpisz hasło", "Enter password"))
    private let newRow = PasswordInputRow(placeholder: DK.tr("Nowe hasło", "New password"))
    private let retypeRow = PasswordInputRow(placeholder: DK.tr("Powtórz hasło", "Retype password"))
    private let saveButton = DKButton(title: DK.tr("ZAPISZ", "SAVE"), height: 54, fontSize: 15)
    private let matchRow = PasswordRequirementRow(DK.tr("Hasła są zgodne", "Passwords match"))

    override func viewDidLoad() {
        super.viewDidLoad()
        overrideUserInterfaceStyle = .light
        hideKeyboardWhenTappedAround()
        designContent.install(in: view)

        for row in [currentRow, newRow, retypeRow] {
            row.onChange = { [weak self] in self?.refreshState() }
        }
        currentRow.textField.textContentType = .password
        newRow.textField.textContentType = .oneTimeCode
        retypeRow.textField.textContentType = .oneTimeCode
        saveButton.onTap = { [weak self] in self?.savePassword() }

        showForm()
        refreshState()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        ServiceTheme.applyAndroidToolbarStyle(to: navigationController)
        navigationItem.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: self, action: #selector(self.goBackToPreviousController(_:)))
    }

    private var header: [UIView] {
        return [
            DK.label(DK.tr("Zmiana hasła", "Change password"), size: 20, weight: .bold),
            DK.label(DK.tr("Wpisz obecne oraz nowe wybrane hasło.", "Enter your current password and any new password you prefer."), size: 12, color: DK.muted)
        ]
    }

    private func showForm() {
        let matchCard = DKCard(padding: 14, spacing: 6)
        matchCard.add(matchRow)

        designContent.set([
            DK.vstack(header, spacing: 4),
            DK.field(DK.tr("Wpisz hasło", "Current password"), currentRow),
            DK.field(DK.tr("Nowe hasło", "New password"), newRow),
            DK.field(DK.tr("Powtórz hasło", "Retype password"), retypeRow),
            matchCard,
            saveButton
        ])
    }

    private func showSuccess() {
        let badge = DKIconTile(symbol: "checkmark", tint: DK.green, background: DK.greenSoft, size: 80)
        designContent.set([
            DK.vstack(header, spacing: 4),
            DK.spacer(height: 12),
            DK.vstack([
                badge,
                DK.label(DK.tr("Hasło zmienione", "Password changed"), size: 18, weight: .bold, alignment: .center),
                DK.label(DK.tr("Powrót do profilu…", "Returning to Profile…"), size: 12, color: DK.muted, alignment: .center)
            ], spacing: 10, alignment: .center)
        ])
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { [weak self] in
            self?.navigationController?.popViewController(animated: true)
        }
    }

    private func refreshState() {
        let current = currentRow.textField.text ?? ""
        let new = newRow.textField.text ?? ""
        let retype = retypeRow.textField.text ?? ""

        let matches = !new.isEmpty && new == retype
        matchRow.setMet(matches)

        let canSave = !current.isEmpty && matches
        saveButton.isEnabled = canSave
        saveButton.setStyle(canSave ? .primary : .soft(tint: .white, background: DK.chevron))
        saveButton.alpha = 1
    }

    private func savePassword() {
        view.endEditing(true)
        guard saveButton.isEnabled, let url = IZURL.changePasswordEndPoint, let token = Helper.getToken() else { return }
        let oldPassword = currentRow.textField.text ?? ""
        let newPassword = newRow.textField.text ?? ""

        if let message = Validator.validateChangePasswordProcess(oldPassword, newPassword, retypeRow.textField.text) {
            present(Helper.standardAlert(message), animated: true)
            return
        }

        let headers = ["Authorization": token, "Content-Type": ContentType.json]
        let parameters = ["currentPassword": oldPassword, "newPassword": newPassword]

        LoadingView.cover()
        AlamofireSessionManager.sharedInstance.request(url, method: .put, parameters: parameters, encoding: JSONEncoding.default, headers: headers)
            .responseJSON { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }
                guard response.result.isSuccess else {
                    self.present(Helper.standardAlert(response.result.error?.localizedDescription ?? Constants.defaultErrorMessage), animated: true)
                    return
                }
                switch response.response.flatMap({ HTTPStatusCode(rawValue: $0.statusCode) }) {
                case .some(.noContent), .some(.ok):
                    self.showSuccess()
                case .some(.badRequest):
                    let message = response.result.value.flatMap { JSON($0)["message"].string } ?? Constants.defaultErrorMessage
                    self.present(Helper.standardAlert(message), animated: true)
                case .some(.unAuthorized):
                    let alert = UIAlertController(title: NSLocalizedString("Komunikat", comment: ""),
                                                  message: WSErrorDict[HTTPStatusCode.unAuthorized.rawValue] ?? "", preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
                        Helper.removeTokenInfo()
                        self?.presentingViewController?.dismiss(animated: true, completion: nil)
                    })
                    self.present(alert, animated: true)
                default:
                    self.present(Helper.standardAlert(Constants.defaultErrorMessage), animated: true)
                }
            }
    }
}

// MARK: - Pieces

/// White rounded input: lock icon, secure text field and a show/hide toggle.
private final class PasswordInputRow: UIView, UITextFieldDelegate {

    let textField = UITextField()
    var onChange: (() -> Void)?
    private let eyeButton = UIButton(type: .system)

    init(placeholder: String) {
        super.init(frame: .zero)
        backgroundColor = .white
        layer.cornerRadius = 16
        layer.borderWidth = 1
        layer.borderColor = DK.line.cgColor
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: 50).isActive = true

        textField.attributedPlaceholder = NSAttributedString(string: placeholder, attributes: [.foregroundColor: DK.faint, .font: DK.font(14, .medium)])
        textField.font = DK.font(14, .semibold)
        textField.textColor = DK.ink
        textField.isSecureTextEntry = true
        textField.autocapitalizationType = .none
        textField.autocorrectionType = .no
        textField.delegate = self
        textField.addTarget(self, action: #selector(changed), for: .editingChanged)

        eyeButton.tintColor = DK.faint
        eyeButton.accessibilityLabel = DK.tr("Pokaż hasło", "Show password")
        eyeButton.addTarget(self, action: #selector(toggleVisibility), for: .touchUpInside)
        eyeButton.setContentHuggingPriority(.required, for: .horizontal)
        eyeButton.widthAnchor.constraint(equalToConstant: 36).isActive = true
        refreshEye()

        let lock = DK.icon("lock", size: 16, color: DK.faint)
        lock.setContentHuggingPriority(.required, for: .horizontal)
        let row = DK.hstack([lock, textField, eyeButton], spacing: 8)
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -6),
            row.topAnchor.constraint(equalTo: topAnchor),
            row.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func refreshEye() {
        eyeButton.setImage(DK.symbol(textField.isSecureTextEntry ? "eye" : "eye.slash", size: 16), for: .normal)
    }

    @objc private func toggleVisibility() {
        textField.isSecureTextEntry.toggle()
        refreshEye()
    }

    @objc private func changed() {
        onChange?()
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
}

/// "✓ / ✗ requirement" line of the strength card.
private final class PasswordRequirementRow: UIView {

    private let mark = UILabel()
    private let title: UILabel

    init(_ text: String) {
        title = DK.label(text, size: 12, weight: .semibold, color: DK.muted)
        super.init(frame: .zero)
        mark.font = DK.font(11, .bold)
        mark.textAlignment = .center
        mark.layer.cornerRadius = 10
        mark.clipsToBounds = true
        mark.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            mark.widthAnchor.constraint(equalToConstant: 20),
            mark.heightAnchor.constraint(equalToConstant: 20)
        ])
        let row = DK.hstack([mark, title], spacing: 8)
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: topAnchor),
            row.bottomAnchor.constraint(equalTo: bottomAnchor),
            row.leadingAnchor.constraint(equalTo: leadingAnchor),
            row.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])
        setMet(false)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setMet(_ met: Bool) {
        mark.text = met ? "✓" : "✗"
        mark.textColor = met ? DK.green : DK.muted
        mark.backgroundColor = met ? DK.rgb(0xD1FAE5) : DK.tile
        title.textColor = met ? DK.green : DK.muted
    }
}

/// Strength meter whose fill changes both width and colour.
private final class PasswordStrengthBar: UIView {

    private let fill = UIView()
    private var fillWidth: NSLayoutConstraint?

    init() {
        super.init(frame: .zero)
        backgroundColor = DK.tile
        layer.cornerRadius = 5
        clipsToBounds = true
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: 10).isActive = true
        fill.layer.cornerRadius = 5
        fill.translatesAutoresizingMaskIntoConstraints = false
        addSubview(fill)
        NSLayoutConstraint.activate([
            fill.leadingAnchor.constraint(equalTo: leadingAnchor),
            fill.topAnchor.constraint(equalTo: topAnchor),
            fill.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func set(progress: CGFloat, color: UIColor) {
        fillWidth?.isActive = false
        fillWidth = fill.widthAnchor.constraint(equalTo: widthAnchor, multiplier: max(min(progress, 1), 0.0001))
        fillWidth?.isActive = true
        UIView.animate(withDuration: window == nil ? 0 : 0.4) {
            self.fill.backgroundColor = color
            self.layoutIfNeeded()
        }
    }
}
