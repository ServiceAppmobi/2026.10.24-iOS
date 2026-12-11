//
//  ProfileFormViewController.swift
//  ServiceApp
//
//  One profile form in the redesigned style, used for:
//  - "Edit profile" of customers and service providers,
//  - completing the data that ordering a service or becoming a provider needs,
//  - signing up with Apple ID (only the phone number is mandatory there).
//

import UIKit
import Alamofire
import SwiftyJSON

// MARK: - Profile completeness

/// What an account needs before it may order a service or become a service provider.
enum ProfileCompletion {

    /// Sent instead of a missing name: the backend refuses to create an account without one.
    static let placeholderFirstName = "ServiceApp"
    static let placeholderLastName = "User"

    static var cachedUser: User? {
        return Helper.getUserData().flatMap { (try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData($0)) as? User }
    }

    static func hasPlaceholderName(_ user: User) -> Bool {
        return user.name == placeholderFirstName && user.lastname == placeholderLastName
    }

    static func isIncomplete(_ user: User) -> Bool {
        if hasPlaceholderName(user) { return true }
        return [user.name, user.lastname, user.phone, user.email, user.street, user.number, user.postalCode, user.city]
            .contains { Helper.trim($0).isEmpty }
    }

    /// Returns true when the cached profile is complete (or unknown). Otherwise asks the user to
    /// complete it and returns false; `onCompleted` runs after the missing data was saved.
    static func requireCompleteProfile(from presenter: UIViewController, onCompleted: @escaping () -> Void) -> Bool {
        guard let user = cachedUser, isIncomplete(user) else { return true }

        let alert = UIAlertController(
            title: DK.tr("Uzupełnij dane", "Complete your details"),
            message: DK.tr("Aby zamówić usługę, uzupełnij brakujące dane w swoim profilu.",
                           "To order a service, complete the missing details in your profile."),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: DK.tr("Uzupełnij dane", "Complete your details"), style: .default) { [weak presenter] _ in
            guard let presenter = presenter else { return }
            let form = ProfileFormViewController(mode: .completeData(user))
            form.onSaved = onCompleted
            form.show(from: presenter)
        })
        alert.addAction(UIAlertAction(title: DK.tr("Zamknij", "Close"), style: .cancel))
        presenter.present(alert, animated: true)
        return false
    }
}

// MARK: - Form

final class ProfileFormViewController: DKScreenViewController {

    enum Mode {
        case edit(User)
        case completeData(User)
        case appleSignUp(AppleIDProfile, termsAccepted: Bool)
    }

    /// Runs after the data was saved or, for Apple sign-up, after the account was created.
    var onSaved: (() -> Void)?

    private let mode: Mode
    private let user: User?
    private let startsAsProvider: Bool
    private var isProvider: Bool

    private let firstNameField = DKTextField(placeholder: DK.tr("Imię", "First name"))
    private let lastNameField = DKTextField(placeholder: DK.tr("Nazwisko", "Surname"))
    private let phoneField = DKTextField(placeholder: DK.tr("Nr telefonu", "Phone number"), keyboard: .phonePad)
    private let emailField = DKTextField(placeholder: "E-mail", keyboard: .emailAddress)
    private let streetField = DKTextField(placeholder: DK.tr("Ulica", "Street"))
    private let numberField = DKTextField(placeholder: DK.tr("Numer", "Number"))
    private let postalCodeField = DKTextField(placeholder: DK.tr("Kod pocztowy", "Postal code"))
    private let cityField = DKTextField(placeholder: DK.tr("Miasto", "City"))
    private let companyNameField = DKTextField(placeholder: DK.tr("Nazwa firmy", "Company name"))
    private let taxIdField = DKTextField(placeholder: "NIP")
    private let companyDescriptionView = DKTextView(height: 96)

    private let prefixButton = UIButton(type: .system)
    private let areaButton = UIButton(type: .system)
    private let servicesButton = UIButton(type: .system)
    private lazy var accountTypeTabs = DKPillTabs(
        titles: [ServiceAppI18n.tr("customer_label"), ServiceAppI18n.tr("drawer_role_provider")],
        selectedIndex: 0
    )
    private lazy var termsRow = DKSwitchRow(
        title: DK.tr("Akceptuję regulamin i politykę prywatności", "I accept the terms and privacy policy"),
        isOn: false
    )

    private var countries: [(name: String, areaCode: String, isoCode: String)] = []
    private var areaCode = "+48"
    private var areaIsoCode: String?
    private var businessAreas: [(title: String, id: String)] = []
    private var selectedAreaId = ""
    private var allServices: [Service] = []
    private var selectedServices: [Service] = []
    private var didLoadProviderDictionaries = false

    init(mode: Mode) {
        self.mode = mode
        switch mode {
        case .edit(let user), .completeData(let user):
            self.user = user
            startsAsProvider = (user.accountType == AccountType.ServiceProvider.rawValue)
        case .appleSignUp:
            user = nil
            startsAsProvider = false
        }
        isProvider = startsAsProvider
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private var appleProfile: AppleIDProfile? {
        if case .appleSignUp(let profile, _) = mode { return profile }
        return nil
    }

    /// Pushes the form when the presenter sits in a navigation stack, otherwise presents it full screen.
    func show(from presenter: UIViewController) {
        if let navigation = presenter.navigationController {
            navigation.pushViewController(self, animated: true)
        } else {
            let navigation = UINavigationController(rootViewController: self)
            navigation.modalPresentationStyle = .fullScreen
            presenter.present(navigation, animated: true)
        }
    }

    /// Apple sign-up on top of `presenter`; enters the app once the account exists.
    static func presentAppleSignUp(_ profile: AppleIDProfile, termsAccepted: Bool, from presenter: UIViewController) {
        Helper.installDesignKitHost()
        let form = ProfileFormViewController(mode: .appleSignUp(profile, termsAccepted: termsAccepted))
        let navigation = UINavigationController(rootViewController: form)
        navigation.modalPresentationStyle = .fullScreen
        form.onSaved = { [weak navigation] in
            guard let navigation = navigation else { return }
            let reveal = UIStoryboard(name: "Main", bundle: nil).instantiateViewController(withIdentifier: "SWRevealViewController")
            reveal.modalPresentationStyle = .fullScreen
            navigation.present(reveal, animated: true)
        }
        presenter.present(navigation, animated: true)
    }

    // MARK: Lifecycle

    override func viewDidLoad() {
        configureFields()
        fillFields()
        super.viewDidLoad()

        switch mode {
        case .appleSignUp:
            navigationItem.title = DK.tr("Rejestracja", "Sign up")
            loadCountries()
        case .edit, .completeData:
            navigationItem.title = NSLocalizedString("Edycja profilu", comment: "")
        }
        navigationItem.leftBarButtonItem = ServiceTheme.makeAndroidBackButton(target: self, action: #selector(cancelTapped))
        if isProvider { loadProviderDictionaries() }
    }

    private func configureFields() {
        firstNameField.textContentType = .givenName
        firstNameField.autocapitalizationType = .words
        lastNameField.textContentType = .familyName
        lastNameField.autocapitalizationType = .words
        // iOS offers the owner's own number above the keyboard, so it can be inserted with one tap.
        phoneField.textContentType = .telephoneNumber
        emailField.textContentType = .emailAddress
        emailField.autocapitalizationType = .none
        streetField.textContentType = .streetAddressLine1
        streetField.autocapitalizationType = .words
        numberField.autocapitalizationType = .allCharacters
        postalCodeField.textContentType = .postalCode
        cityField.textContentType = .addressCity
        cityField.autocapitalizationType = .words
        companyNameField.textContentType = .organizationName

        for field in inputFields {
            field.onChange = { [weak field] _ in field?.layer.borderColor = DK.line.cgColor }
        }
        phoneField.onChange = { [weak self] text in
            self?.phoneField.layer.borderColor = DK.line.cgColor
            self?.adoptAreaCode(from: text)
        }

        for button in [prefixButton, areaButton, servicesButton] {
            button.backgroundColor = .white
            button.layer.cornerRadius = 16
            button.layer.borderWidth = 1
            button.layer.borderColor = DK.line.cgColor
            button.titleLabel?.font = DK.font(14, .semibold)
            button.titleLabel?.lineBreakMode = .byTruncatingTail
            button.setTitleColor(DK.ink, for: .normal)
            button.contentHorizontalAlignment = .leading
            button.contentEdgeInsets = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
            button.translatesAutoresizingMaskIntoConstraints = false
            button.heightAnchor.constraint(equalToConstant: 48).isActive = true
        }
        prefixButton.contentHorizontalAlignment = .center
        prefixButton.contentEdgeInsets = UIEdgeInsets(top: 0, left: 10, bottom: 0, right: 10)
        prefixButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 86).isActive = true
        prefixButton.setContentHuggingPriority(.required, for: .horizontal)
        prefixButton.setContentCompressionResistancePriority(.required, for: .horizontal)
        prefixButton.showsMenuAsPrimaryAction = true
        areaButton.showsMenuAsPrimaryAction = true
        servicesButton.addTarget(self, action: #selector(pickServices), for: .touchUpInside)
        refreshPickerTitles()

        accountTypeTabs.onChange = { [weak self] index in self?.accountTypeChanged(toProvider: index == 1) }
        termsRow.toggle.setContentCompressionResistancePriority(.required, for: .horizontal)
    }

    /// A number inserted from the iOS suggestion carries its own country code; show that country.
    private func adoptAreaCode(from input: String) {
        guard let code = PhoneNumberNormalizer.internationalAreaCode(in: input, knownAreaCodes: countries.map { $0.areaCode }),
              code != areaCode, let country = countries.first(where: { $0.areaCode == code }) else { return }
        areaCode = country.areaCode
        areaIsoCode = country.isoCode
        refreshPickerTitles()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // The phone number is the one thing sign-up needs; opening its keyboard brings up the iOS suggestion.
        if appleProfile != nil && Helper.trim(phoneField.text).isEmpty {
            phoneField.becomeFirstResponder()
        }
    }

    private var inputFields: [DKTextField] {
        return [firstNameField, lastNameField, phoneField, emailField, streetField, numberField,
                postalCodeField, cityField, companyNameField, taxIdField]
    }

    private func fillFields() {
        if let profile = appleProfile {
            firstNameField.text = profile.firstName
            lastNameField.text = profile.lastName
            emailField.text = profile.email
            lockEmailField()
            if case .appleSignUp(_, let termsAccepted) = mode {
                termsRow.toggle.isOn = termsAccepted
            }
            return
        }
        guard let user = user else { return }
        if !ProfileCompletion.hasPlaceholderName(user) {
            firstNameField.text = user.name
            lastNameField.text = user.lastname
        }
        phoneField.text = user.phone
        emailField.text = user.email
        streetField.text = user.street
        numberField.text = user.number
        postalCodeField.text = user.postalCode
        cityField.text = user.city
        companyNameField.text = user.companyName
        taxIdField.text = user.nip
        companyDescriptionView.text = user.companyDescription
        selectedAreaId = user.companyBusinessAreaId
        selectedServices = user.providedServices.map { Service($0.serviceId, $0.name) }
        if AppleIDAccount.isLinked(toEmail: user.email) {
            lockEmailField()
        }
        refreshPickerTitles()
    }

    /// Sign in with Apple finds the account by this exact e-mail, so it must not be changed.
    private func lockEmailField() {
        emailField.isEnabled = false
        emailField.textColor = DK.muted
        emailField.backgroundColor = DK.soft
    }

    // MARK: Content

    override func buildContent() -> [UIView] {
        var views: [UIView] = []
        if let banner = makeBanner() { views.append(banner) }

        let card = DKCard(padding: 16, spacing: 12)
        if user != nil && !startsAsProvider {
            card.add(DK.field(DK.tr("Typ konta", "Account type"), accountTypeTabs))
        }
        card.add(
            DK.field(DK.tr("Imię", "First name"), firstNameField),
            DK.field(DK.tr("Nazwisko", "Surname"), lastNameField)
        )
        if appleProfile != nil {
            card.add(DK.field(DK.tr("Telefon", "Phone"), DK.hstack([prefixButton, phoneField], spacing: 8)))
        } else {
            card.add(DK.field(DK.tr("Telefon", "Phone"), phoneField))
        }
        var emailViews: [UIView] = [emailField]
        if !emailField.isEnabled {
            emailViews.append(DK.label(DK.tr("Adres powiązany z Apple ID — nie można go zmienić.",
                                             "Linked to your Apple ID — it cannot be changed."), size: 11, color: DK.muted))
        }
        card.add(
            DK.field("E-mail", DK.vstack(emailViews, spacing: 4)),
            DK.field(DK.tr("Ulica", "Street"), streetField),
            DK.hstack([
                DK.field(DK.tr("Numer", "Number"), numberField),
                DK.field(DK.tr("Kod pocztowy", "Postal code"), postalCodeField)
            ], spacing: 10, alignment: .top, distribution: .fillEqually),
            DK.field(DK.tr("Miasto", "City"), cityField)
        )
        if isProvider {
            card.add(
                DK.field(DK.tr("Firma", "Company"), companyNameField),
                DK.field(DK.tr("NIP", "Tax ID"), taxIdField),
                DK.field(DK.tr("Opis firmy", "Company description"), companyDescriptionView),
                DK.field(DK.tr("Obszar działania", "Service area"), areaButton),
                DK.field(DK.tr("Świadczone usługi", "Provided services"), servicesButton)
            )
        }
        if appleProfile != nil {
            card.add(termsRow, makeTermsLinks())
        }

        let cancel = DKButton(title: DK.tr("Anuluj", "Cancel"), style: .outline)
        cancel.onTap = { [weak self] in self?.cancelTapped() }
        let save = DKButton(title: appleProfile != nil ? DK.tr("Zapisz", "Save") : DK.tr("Zapisz zmiany", "Save Changes"))
        save.onTap = { [weak self] in self?.saveTapped() }
        card.add(DK.hstack([cancel, save], spacing: 8, distribution: .fillEqually))

        views.append(card)
        return views
    }

    private func makeBanner() -> UIView? {
        let symbol: String
        let title: String
        let text: String
        switch mode {
        case .edit:
            return nil
        case .completeData:
            symbol = "person.crop.circle.badge.exclamationmark"
            title = DK.tr("Uzupełnij dane", "Complete your details")
            text = DK.tr("Te dane są potrzebne, aby zamówić usługę lub zostać usługodawcą.",
                         "These details are needed to order a service or to become a service provider.")
        case .appleSignUp(let profile, _):
            symbol = "applelogo"
            title = DK.tr("Rejestracja przez Apple ID", "Sign up with Apple ID")
            text = DK.trf("Konto dla %1$@. Wystarczy numer telefonu — pozostałe dane możesz uzupełnić później.",
                          "Account for %1$@. Your phone number is enough — you can add the other details later.",
                          profile.email)
        }
        let labels = DK.vstack([
            DK.label(title, size: 15, weight: .bold),
            DK.label(text, size: 12, color: DK.muted)
        ], spacing: 3)
        return DKCard([DK.hstack([DKIconTile(symbol: symbol, tint: DK.blue, background: DK.blueSoft), labels], spacing: 12)])
    }

    private func makeTermsLinks() -> UIView {
        func link(_ title: String, _ address: String) -> UIButton {
            let button = UIButton(type: .system)
            button.setTitle(title, for: .normal)
            button.titleLabel?.font = DK.font(12, .bold)
            button.setTitleColor(DK.blue, for: .normal)
            button.addAction(UIAction { _ in
                if let url = URL(string: address) { UIApplication.shared.open(url) }
            }, for: .touchUpInside)
            return button
        }
        return DK.hstack([
            link(DK.tr("Regulamin", "Terms"), "https://serviceapp.mobi/#/terms"),
            link(DK.tr("Polityka prywatności", "Privacy policy"), "https://serviceapp.mobi/#/privacy-policy"),
            UIView()
        ], spacing: 16)
    }

    private func refreshPickerTitles() {
        prefixButton.setTitle("\(CountryFlagHelper.flag(explicitIso: areaIsoCode, name: "", areaCode: areaCode)) \(areaCode)", for: .normal)
        areaButton.layer.borderColor = DK.line.cgColor

        let areaTitle = businessAreas.first { $0.id == selectedAreaId }?.title
            ?? (selectedAreaId == user?.companyBusinessAreaId ? Helper.trim(user?.companyBusinessArea) : "")
        areaButton.setTitle(areaTitle.isEmpty ? DK.tr("Wybierz", "Choose") : areaTitle, for: .normal)
        areaButton.setTitleColor(areaTitle.isEmpty ? DK.faint : DK.ink, for: .normal)

        let names = selectedServices.map { $0.name }.joined(separator: ", ")
        servicesButton.setTitle(names.isEmpty ? DK.tr("Wybierz", "Choose") : names, for: .normal)
        servicesButton.setTitleColor(names.isEmpty ? DK.faint : DK.ink, for: .normal)
    }

    // MARK: Dictionaries

    private func loadCountries() {
        guard let url = IZURL.getCountriesEndpoint else { return }
        AlamofireSessionManager.sharedInstance.request(url, method: .get).responseJSON { [weak self] response in
            guard let self = self, response.result.isSuccess,
                  let items = response.result.value.flatMap({ JSON($0).array }) else { return }
            self.countries = items.map { item in
                let name = item["name"].stringValue
                let areaCode = item["areaCode"].stringValue
                let explicitIso = item["isoCode"].string ?? item["countryCode"].string ?? item["iso"].string
                    ?? item["code"].string ?? item["alpha2"].string
                let isoCode = CountryFlagHelper.isoCode(explicitIso: explicitIso, name: name, areaCode: areaCode) ?? ""
                return (name: name, areaCode: areaCode, isoCode: isoCode)
            }
            .filter { !$0.areaCode.isEmpty }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

            let region = Locale.current.regionCode?.uppercased() ?? ""
            if let match = self.countries.first(where: { !$0.isoCode.isEmpty && $0.isoCode.uppercased() == region }) {
                self.areaCode = match.areaCode
                self.areaIsoCode = match.isoCode
            }
            self.prefixButton.menu = UIMenu(children: self.countries.map { country in
                UIAction(title: CountryFlagHelper.displayTitle(name: country.name, areaCode: country.areaCode, explicitIso: country.isoCode)) { [weak self] _ in
                    self?.areaCode = country.areaCode
                    self?.areaIsoCode = country.isoCode
                    self?.refreshPickerTitles()
                }
            })
            self.refreshPickerTitles()
        }
    }

    private func loadProviderDictionaries() {
        guard !didLoadProviderDictionaries else { return }
        didLoadProviderDictionaries = true

        if let url = IZURL.getDistanceAreaEndpoint {
            AlamofireSessionManager.sharedInstance.request(url, method: .get, encoding: JSONEncoding.default).responseJSON { [weak self] response in
                guard let self = self, response.result.isSuccess,
                      let items = response.result.value.flatMap({ JSON($0).array }) else { return }
                self.businessAreas = items.map { (title: $0["value"].stringValue, id: $0["id"].stringValue) }
                self.areaButton.menu = UIMenu(children: self.businessAreas.map { area in
                    UIAction(title: area.title) { [weak self] _ in
                        self?.selectedAreaId = area.id
                        self?.refreshPickerTitles()
                    }
                })
                self.refreshPickerTitles()
            }
        }
        if let url = IZURL.getAllTypesServicesEndpoint {
            AlamofireSessionManager.sharedInstance.request(url, method: .get, encoding: JSONEncoding.default).responseJSON { [weak self] response in
                guard let self = self, response.result.isSuccess,
                      let items = response.result.value.flatMap({ JSON($0).array }) else { return }
                self.allServices = items.map { Service($0["serviceId"].stringValue, $0["name"].stringValue) }
            }
        }
    }

    // MARK: Actions

    @objc private func cancelTapped() {
        view.endEditing(true)
        if let navigation = navigationController, navigation.viewControllers.first !== self {
            navigation.popViewController(animated: true)
        } else {
            dismiss(animated: true)
        }
    }

    @objc private func pickServices() {
        view.endEditing(true)
        guard !allServices.isEmpty else {
            toast(DK.tr("Lista usług jeszcze się wczytuje.", "The list of services is still loading."))
            return
        }
        let picker = AndroidServicesSelectionViewController(allServices: allServices, selected: selectedServices) { [weak self] picked in
            self?.selectedServices = picked
            self?.refreshPickerTitles()
        }
        picker.modalPresentationStyle = .fullScreen
        present(picker, animated: true)
    }

    private func accountTypeChanged(toProvider: Bool) {
        view.endEditing(true)
        if toProvider, let missing = firstEmptyBasicField() {
            accountTypeTabs.select(0)
            let alert = UIAlertController(
                title: DK.tr("Uzupełnij dane", "Complete your details"),
                message: DK.tr("Aby zostać usługodawcą, najpierw uzupełnij swoje dane.",
                               "To become a service provider, complete your details first."),
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: DK.tr("Uzupełnij dane", "Complete your details"), style: .default) { [weak self] _ in
                self?.markInvalid(missing)
                missing.becomeFirstResponder()
            })
            alert.addAction(UIAlertAction(title: DK.tr("Zamknij", "Close"), style: .cancel))
            present(alert, animated: true)
            return
        }
        isProvider = toProvider
        if toProvider { loadProviderDictionaries() }
        rebuild()
    }

    private func firstEmptyBasicField() -> DKTextField? {
        return [firstNameField, lastNameField, phoneField, emailField, streetField, numberField, postalCodeField, cityField]
            .first { Helper.trim($0.text).isEmpty }
    }

    private func markInvalid(_ field: UIView) {
        field.layer.borderColor = DK.red.cgColor
        scrollView.scrollRectToVisible(field.convert(field.bounds, to: scrollView).insetBy(dx: 0, dy: -40), animated: true)
    }

    private func fail(_ message: String, at field: UIView? = nil) {
        if let field = field { markInvalid(field) }
        present(Helper.standardAlert(message), animated: true)
    }

    private func saveTapped() {
        view.endEditing(true)
        if let profile = appleProfile {
            signUp(with: profile)
        } else if let user = user {
            update(user)
        }
    }

    // MARK: Apple sign-up

    /// Full international number for the backend (`+` and digits), or nil when the input is not a phone number.
    private func internationalPhone(from input: String, areaCode: String?) -> String? {
        let raw = Helper.trim(input)
        guard PhoneNumberNormalizer.hasOnlyAllowedChars(raw) else { return nil }
        let digits = raw.filter { $0.isNumber }
        let phone: String
        if raw.hasPrefix("+") {
            phone = "+" + digits
        } else if digits.hasPrefix("00") {
            phone = "+" + digits.dropFirst(2)
        } else if let areaCode = areaCode {
            phone = PhoneNumberNormalizer.e164(raw: raw, areaCode: areaCode)
        } else {
            phone = "+" + digits
        }
        return Validator.validate(phoneNumber: phone) == nil ? phone : nil
    }

    /// Checks the optional fields the user did fill in; returns false after reporting the first problem.
    private func validateFilledOptionalFields(first: String, last: String, street: String, number: String,
                                              postalCode: String, city: String) -> Bool {
        let checks: [(String, UIView, (String) -> String?)] = [
            (first, firstNameField, { Validator.validate(name: $0) }),
            (last, lastNameField, { Validator.validate(surname: $0) }),
            (street, streetField, { Validator.validate(streetName: $0) }),
            (number, numberField, { Validator.validate(flatNumber: $0) }),
            (postalCode, postalCodeField, { Validator.validate(postalCode: $0) }),
            (city, cityField, { Validator.validate(cityName: $0) })
        ]
        for (value, field, validate) in checks where !value.isEmpty {
            if let message = validate(value) {
                fail(message, at: field)
                return false
            }
        }
        return true
    }

    private func signUp(with profile: AppleIDProfile) {
        guard let phone = internationalPhone(from: phoneField.text ?? "", areaCode: areaCode) else {
            fail(NSLocalizedString("Wprowadź poprawny numer telefonu.", comment: ""), at: phoneField)
            return
        }
        let first = Helper.trim(firstNameField.text)
        let last = Helper.trim(lastNameField.text)
        let street = Helper.trim(streetField.text)
        let number = Helper.trim(numberField.text)
        let postalCode = Helper.trim(postalCodeField.text)
        let city = Helper.trim(cityField.text)
        guard validateFilledOptionalFields(first: first, last: last, street: street, number: number,
                                           postalCode: postalCode, city: city) else { return }
        guard termsRow.toggle.isOn else {
            fail(NSLocalizedString("Zaakceptuj regulamin i politykę prywatności, aby kontynuować.", comment: ""))
            return
        }

        // The backend needs both names; a missing one is replaced as a pair so it stays recognisable.
        let hasName = !first.isEmpty && !last.isEmpty
        var parameters: Parameters = [
            "phone": phone,
            "password": "",
            "code": "",
            "name": hasName ? first : ProfileCompletion.placeholderFirstName,
            "surname": hasName ? last : ProfileCompletion.placeholderLastName,
            "street": street,
            "number": number,
            "postalCode": postalCode,
            "city": city,
            "email": profile.email,
            "accountType": AccountType.Customer.rawValue
        ]

        LoadingView.cover()
        reserveLogin(from: Self.loginCandidates(forEmail: profile.email), email: profile.email) { [weak self] login, errorMessage in
            guard let self = self else { return }
            guard let login = login, let url = IZURL.registerCustomerEndpoint else {
                LoadingView.hide()
                self.fail(errorMessage ?? Constants.defaultErrorMessage)
                return
            }
            parameters["login"] = login
            AlamofireSessionManager.sharedInstance
                .request(url, method: .post, parameters: parameters, encoding: JSONEncoding.default, headers: ["Content-Type": ContentType.json])
                .responseJSON { [weak self] response in
                    LoadingView.hide()
                    guard let self = self else { return }
                    let json = response.result.value.map { JSON($0) } ?? JSON.null
                    let status = response.response?.statusCode ?? 0
                    let token = json["access_token"].string ?? json["accessToken"].string ?? json["token"].string ?? ""
                    guard response.result.isSuccess, (200...299).contains(status), !token.isEmpty else {
                        self.fail(json["message"].string ?? json["Message"].string ?? response.result.error?.localizedDescription ?? Constants.defaultErrorMessage)
                        return
                    }
                    Helper.saveToken(token)
                    Helper.saveAccountTypeId(AccountType.Customer.rawValue)
                    AppleIDAccount.markLinked(email: profile.email)
                    AppDelegate.getAppDelegate().syncPushTokenWithBackendIfLoggedIn()
                    WhatsAppInviteCampaign.shared.onSessionStart()
                    self.onSaved?()
                }
        }
    }

    /// Logins to try for an Apple account: the e-mail local part (as Android does), then the same with a random suffix.
    static func loginCandidates(forEmail email: String) -> [String] {
        let localPart = email.split(separator: "@").first.map(String.init) ?? ""
        var base = localPart.filter { $0.isASCII && ($0.isLetter || $0.isNumber || "._-".contains($0)) }
        if base.count < Constants.MinLoginLength { base += "apple" }
        let stem = String(base.prefix(Constants.MaxLoginLength - 4))
        return [String(base.prefix(Constants.MaxLoginLength))] + (0..<2).map { _ in
            stem + String(format: "%04d", Int.random(in: 0...9999))
        }
    }

    /// Calls back with the first candidate the backend reports as free, or with its last error message.
    private func reserveLogin(from candidates: [String], email: String, completion: @escaping (String?, String?) -> Void) {
        guard let login = candidates.first, let url = IZURL.loginExistsEndpoint else {
            completion(nil, nil)
            return
        }
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: ["login": login, "email": email], encoding: JSONEncoding.default, headers: ["Content-Type": ContentType.json])
            .responseJSON { [weak self] response in
                let status = response.response?.statusCode ?? 0
                if response.result.isSuccess, status == 200 || status == 204 {
                    completion(login, nil)
                    return
                }
                let message = response.result.value.flatMap { JSON($0)["message"].string } ?? response.result.error?.localizedDescription
                let remaining = Array(candidates.dropFirst())
                guard let self = self, !remaining.isEmpty, response.response != nil else {
                    completion(nil, message)
                    return
                }
                self.reserveLogin(from: remaining, email: email) { login, nextMessage in
                    completion(login, nextMessage ?? message)
                }
            }
    }

    // MARK: Update

    private func update(_ user: User) {
        guard let url = IZURL.updateUserDataEndpoint, let token = Helper.getToken() else { return }

        let first = Helper.trim(firstNameField.text)
        let last = Helper.trim(lastNameField.text)
        let email = Helper.trim(emailField.text)
        let street = Helper.trim(streetField.text)
        let number = Helper.trim(numberField.text)
        let postalCode = Helper.trim(postalCodeField.text)
        let city = Helper.trim(cityField.text)
        let companyName = Helper.trim(companyNameField.text)
        let taxId = Helper.trim(taxIdField.text)
        let companyDescription = Helper.trim(companyDescriptionView.text)

        // The backend only saves a profile with a full name and address.
        let required: [(String, UIView, (String) -> String?)] = [
            (first, firstNameField, { Validator.validate(name: $0) }),
            (last, lastNameField, { Validator.validate(surname: $0) }),
            (email, emailField, { Validator.validate(email: $0) }),
            (street, streetField, { Validator.validate(streetName: $0) }),
            (number, numberField, { Validator.validate(flatNumber: $0) }),
            (postalCode, postalCodeField, { Validator.validate(postalCode: $0) }),
            (city, cityField, { Validator.validate(cityName: $0) })
        ]
        for (value, field, validate) in required {
            if let message = validate(value) {
                fail(message, at: field)
                return
            }
        }
        guard let phone = internationalPhone(from: phoneField.text ?? "", areaCode: nil) else {
            fail(NSLocalizedString("Wprowadź poprawny numer telefonu.", comment: ""), at: phoneField)
            return
        }

        var parameters: Parameters = [
            "phone": phone,
            "name": first,
            "lastName": last,
            "email": email,
            "street": street,
            "number": number,
            "postalCode": postalCode,
            "city": city,
            "accountType": isProvider ? AccountType.ServiceProvider.rawValue : AccountType.Customer.rawValue
        ]

        var areaTitle = ""
        if isProvider {
            let areas = Dictionary(businessAreas.map { ($0.title, $0.id) }, uniquingKeysWith: { first, _ in first })
            areaTitle = businessAreas.first { $0.id == selectedAreaId }?.title ?? Helper.trim(user.companyBusinessArea)
            if let message = Validator.validateUser(
                name: first, surname: last, phoneNumber: phone, email: email, streetName: street, postalCode: postalCode,
                cityName: city, flatNumber: number, companyDesc: companyDescription, companyName: companyName,
                companyBusinessArea: areas.isEmpty ? nil : areaTitle, distances: areas.isEmpty ? nil : areas,
                services: selectedServices
            ) {
                fail(message)
                return
            }
            guard !selectedAreaId.isEmpty else {
                fail(NSLocalizedString("Wybierz promień obszaru świadczenia usług", comment: ""), at: areaButton)
                return
            }
            guard !companyDescription.isEmpty else {
                fail(DK.tr("Podaj opis firmy.", "Enter a company description."), at: companyDescriptionView)
                return
            }
            var seenIds = Set<String>()
            parameters["companyName"] = companyName
            parameters["nip"] = taxId
            parameters["companyDescription"] = companyDescription
            parameters["companyBusinessAreaId"] = Int64(selectedAreaId) ?? selectedAreaId
            parameters["providedServices"] = selectedServices.compactMap { service -> [String: String]? in
                let id = Helper.trim(service.id)
                return (id.isEmpty || !seenIds.insert(id).inserted) ? nil : ["serviceId": id]
            }
            if !Helper.trim(user.countryId).isEmpty {
                parameters["countryId"] = Helper.trim(user.countryId)
            }
        }

        LoadingView.cover()
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: parameters, encoding: JSONEncoding.default,
                     headers: ["Authorization": token, "Content-Type": ContentType.json])
            .responseData { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }
                let message = response.data.flatMap { try? JSON(data: $0) }.flatMap {
                    $0["message"].string ?? $0["Message"].string ?? $0["title"].string
                }
                switch response.response?.statusCode {
                case 200, 204:
                    user.name = first
                    user.lastname = last
                    user.phone = phone
                    user.email = email
                    user.street = street
                    user.number = number
                    user.postalCode = postalCode
                    user.city = city
                    if self.isProvider {
                        user.accountType = AccountType.ServiceProvider.rawValue
                        user.companyName = companyName
                        user.nip = taxId
                        user.companyDescription = companyDescription
                        user.companyBusinessAreaId = self.selectedAreaId
                        user.companyBusinessArea = areaTitle
                        user.providedServices = self.selectedServices.map { ProvidedService(serviceId: $0.id, name: $0.name) }
                        Helper.saveAccountTypeId(AccountType.ServiceProvider.rawValue)
                    }
                    if let archived = try? NSKeyedArchiver.archivedData(withRootObject: user, requiringSecureCoding: false) {
                        Helper.saveUserData(archived)
                    }
                    self.finishAfterUpdate()
                case 401:
                    let alert = UIAlertController(title: NSLocalizedString("Komunikat", comment: ""),
                                                  message: WSErrorDict[HTTPStatusCode.unAuthorized.rawValue] ?? "", preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
                        Helper.removeTokenInfo()
                        self?.presentingViewController?.dismiss(animated: true)
                    })
                    self.present(alert, animated: true)
                case .some:
                    self.fail(message ?? Constants.defaultErrorMessage)
                case .none:
                    self.fail(response.error?.localizedDescription ?? TableViewMessage.NoInternetConnection)
                }
            }
    }

    private func finishAfterUpdate() {
        let saved = onSaved
        let confirmation = NSLocalizedString("Zapisano zmiany", comment: "")
        if let navigation = navigationController, navigation.viewControllers.first !== self {
            navigation.popViewController(animated: true)
            if let top = navigation.topViewController { DKToast.show(confirmation, in: top) }
            saved?()
        } else {
            dismiss(animated: true) { saved?() }
        }
    }
}
