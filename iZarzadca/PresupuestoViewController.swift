//
//  PresupuestoViewController.swift
//  ServiceApp — "Presupuesto + Garantía + Manual de Uso" document wizard for service providers.
//
//  Four steps (data → package → Stripe payment → send). Step 1 starts from sample
//  data; step 3 charges for real through Stripe PaymentSheet (card details are
//  entered only in Stripe's sheet, never in this app) and the document is
//  released only after the backend confirms the PaymentIntent as paid.
//  Document wording stays Spanish (the documents target Latin America); UI chrome goes through DK.tr.
//

import UIKit
import Alamofire
import SwiftyJSON
import StripePaymentSheet

// MARK: - Sample data (from the design prototype)

private struct PresupuestoCountry {
    let code: String
    let name: String
    let law: String
    let desc: String
}

private struct PresupuestoService: Equatable {
    let name: String
    let price: Double
}

private struct PresupuestoForm {
    var company = "Test"
    var taxId = "30-12883837"
    var whatsapp = "+353877889225"
    var emailCompany = "karolak.pawel@gmail.com"
    var client = "Mariana Lopez"
    var emailClient = "pawel.karolak@serviceapp.mobi"
    var docNumber = "123"
    var address = "Calle Sol 12, Marbella"
    var date = "15/06/2026"
    var installDate = "20/06/2026"
    var labor = "89000"
    var materials = "54000"
    var discount = "2"
    var paymentMethod = "Tarjeta"
}

/// E-mail addresses the paid document is generated for / sent to.
/// Card details are never collected here — Stripe PaymentSheet handles them.
private struct PresupuestoPaymentForm {
    var emailCompany = PresupuestoForm().emailCompany
    var emailClient = PresupuestoForm().emailClient
}

private struct PresupuestoPriceInfo {
    let amountMinor: Int64
    let currency: String
}

private enum PresupuestoPackage {
    case inicio, completo

    var name: String { self == .inicio ? "INICIO" : "COMPLETO" }
    /// Value sent to the backend; the backend prices the plan server-side.
    var apiValue: String { self == .inicio ? "inicio" : "completo" }
    var documentCount: Int { self == .inicio ? 1 : 3 }
    /// Prices are returned by the existing server-side PaymentIntent contract.
    /// Never hardcode a client-side price or call a non-existent /Prices route.
    var listPrice: String { ServiceAppI18n.tr("quotes_price_country") }
    var chargePrice: String { ServiceAppI18n.tr("quotes_price_shown") }
}

private enum PresupuestoChannel: CaseIterable {
    case sms, whatsapp, email

    var name: String {
        switch self {
        case .sms: return "SMS"
        case .whatsapp: return "WhatsApp"
        case .email: return DK.tr("E-mail", "Email")
        }
    }
}

private enum PresupuestoData {

    static let deepBlue = DK.rgb(0x1D5FC2)
    static let emerald = DK.rgb(0x10B981)
    static let amberFill = DK.rgb(0xFBBF24)

    static let countries: [PresupuestoCountry] = [
        PresupuestoCountry(code: "AR", name: "Argentina", law: "Ley N.º 24.240 — Defensa del Consumidor", desc: "El documento incluye garantía legal, derecho a reparación y plazos claros de reclamo para el consumidor."),
        PresupuestoCountry(code: "BR", name: "Brasil", law: "Código de Defesa do Consumidor — Ley N.º 8.078/1990", desc: "El documento respeta la garantía legal, la información clara y el derecho a reparación o reembolso."),
        PresupuestoCountry(code: "BO", name: "Bolivia", law: "Ley N.º 453 - Derechos de las Usuarias y los Usuarios y de las Consumidoras y los Consumidores", desc: "Este documento se emite conforme a la Ley N.º 453. El cliente tiene derecho a información clara, trato digno, garantía del servicio y reclamo ante la autoridad competente."),
        PresupuestoCountry(code: "CL", name: "Chile", law: "Ley N.º 19.496 — Protección de los Derechos de los Consumidores", desc: "El documento garantiza información veraz, garantía del servicio y derecho a reclamar por defectos o incumplimientos."),
        PresupuestoCountry(code: "CO", name: "Colombia", law: "Ley 1480 de 2011 — Estatuto del Consumidor", desc: "El documento incluye garantía legal, información clara sobre precio y alcance, y derecho a efectividad de la garantía."),
        PresupuestoCountry(code: "PE", name: "Perú", law: "Código de Protección y Defensa del Consumidor — Ley N.º 29571", desc: "El documento asegura información veraz, garantía del servicio y mecanismos de reclamo para el consumidor."),
        PresupuestoCountry(code: "EC", name: "Ecuador", law: "Ley Orgánica de Defensa del Consumidor", desc: "El documento garantiza información clara, garantía del servicio y derecho a reclamar ante la autoridad competente."),
        PresupuestoCountry(code: "PY", name: "Paraguay", law: "Ley N.º 1334/98 — Defensa del Consumidor y del Usuario", desc: "El documento incluye garantía, información clara y derecho a reclamar por servicios defectuosos."),
        PresupuestoCountry(code: "UY", name: "Uruguay", law: "Ley N.º 17.250 — Defensa del Consumidor", desc: "El documento respeta la garantía legal, la información veraz y el derecho a reclamar."),
        PresupuestoCountry(code: "VE", name: "Venezuela", law: "Ley Orgánica de Precios Justos y Defensa al Consumidor", desc: "El documento incluye precio claro, garantía del servicio y derecho a reclamar."),
        PresupuestoCountry(code: "GY", name: "Guyana", law: "Consumer Affairs Act — Guyana", desc: "El documento incluye información clara, garantía del servicio y derecho a reclamar."),
        PresupuestoCountry(code: "SR", name: "Suriname", law: "Wet Consumentenbescherming — Suriname", desc: "El documento incluye información clara, garantía del servicio y derecho a reclamar."),
        // North America
        PresupuestoCountry(code: "CA", name: "Canadá", law: "Normativa federal y provincial de protección al consumidor", desc: "Incluye campos para alcance, precio total, impuestos, condiciones, garantías y aceptación. Verifica los requisitos provinciales aplicables."),
        PresupuestoCountry(code: "US", name: "Estados Unidos", law: "Federal Trade Commission Act y normativa estatal aplicable", desc: "Incluye campos para alcance, precio total, impuestos, condiciones, garantías y aceptación. Verifica los requisitos estatales y locales aplicables."),
        PresupuestoCountry(code: "MX", name: "México", law: "Ley Federal de Protección al Consumidor", desc: "Incluye alcance del servicio, precio, condiciones, vigencia y garantías conforme a la normativa aplicable."),
        // Central America
        PresupuestoCountry(code: "BZ", name: "Belice", law: "Consumer Protection Act", desc: "Incluye información clara sobre el servicio, precio, condiciones y garantías; verifica los requisitos locales."),
        PresupuestoCountry(code: "CR", name: "Costa Rica", law: "Ley N.º 7472 — Promoción de la Competencia y Defensa Efectiva del Consumidor", desc: "Incluye descripción, precio total, condiciones y garantías conforme a la normativa aplicable."),
        PresupuestoCountry(code: "SV", name: "El Salvador", law: "Ley de Protección al Consumidor", desc: "Incluye descripción, precio, condiciones, plazo y garantías conforme a la normativa aplicable."),
        PresupuestoCountry(code: "GT", name: "Guatemala", law: "Ley de Protección al Consumidor y Usuario", desc: "Incluye descripción, precio, condiciones y garantías conforme a la normativa aplicable."),
        PresupuestoCountry(code: "HN", name: "Honduras", law: "Ley de Protección al Consumidor", desc: "Incluye descripción, precio, condiciones y garantías conforme a la normativa aplicable."),
        PresupuestoCountry(code: "NI", name: "Nicaragua", law: "Ley N.º 842 — Protección de los Derechos de las Personas Consumidoras y Usuarias", desc: "Incluye descripción, precio, condiciones y garantías conforme a la normativa aplicable."),
        PresupuestoCountry(code: "PA", name: "Panamá", law: "Ley N.º 45 de 2007 — Protección al Consumidor y Defensa de la Competencia", desc: "Incluye descripción, precio, condiciones y garantías conforme a la normativa aplicable."),
        // Caribbean
        PresupuestoCountry(code: "AG", name: "Antigua y Barbuda", law: "Consumer Protection Act", desc: "Incluye descripción, precio, condiciones y garantías; verifica la normativa local aplicable."),
        PresupuestoCountry(code: "BS", name: "Bahamas", law: "Consumer Protection Act", desc: "Incluye descripción, precio, condiciones y garantías; verifica la normativa local aplicable."),
        PresupuestoCountry(code: "BB", name: "Barbados", law: "Consumer Protection Act", desc: "Incluye descripción, precio, condiciones y garantías; verifica la normativa local aplicable."),
        PresupuestoCountry(code: "CU", name: "Cuba", law: "Normativa cubana de protección al consumidor", desc: "Incluye descripción, precio, condiciones y garantías; verifica la normativa local aplicable."),
        PresupuestoCountry(code: "DM", name: "Dominica", law: "Consumer Protection Act", desc: "Incluye descripción, precio, condiciones y garantías; verifica la normativa local aplicable."),
        PresupuestoCountry(code: "DO", name: "República Dominicana", law: "Ley N.º 358-05 — Protección de los Derechos del Consumidor o Usuario", desc: "Incluye descripción, precio, condiciones y garantías conforme a la normativa aplicable."),
        PresupuestoCountry(code: "GD", name: "Granada", law: "Consumer Protection Act", desc: "Incluye descripción, precio, condiciones y garantías; verifica la normativa local aplicable."),
        PresupuestoCountry(code: "HT", name: "Haití", law: "Normativa haitiana de protección al consumidor", desc: "Incluye descripción, precio, condiciones y garantías; verifica la normativa local aplicable."),
        PresupuestoCountry(code: "JM", name: "Jamaica", law: "Consumer Protection Act", desc: "Incluye descripción, precio, condiciones y garantías conforme a la normativa aplicable."),
        PresupuestoCountry(code: "KN", name: "San Cristóbal y Nieves", law: "Consumer Protection Act", desc: "Incluye descripción, precio, condiciones y garantías; verifica la normativa local aplicable."),
        PresupuestoCountry(code: "LC", name: "Santa Lucía", law: "Consumer Protection Act", desc: "Incluye descripción, precio, condiciones y garantías; verifica la normativa local aplicable."),
        PresupuestoCountry(code: "VC", name: "San Vicente y las Granadinas", law: "Consumer Protection Act", desc: "Incluye descripción, precio, condiciones y garantías; verifica la normativa local aplicable."),
        PresupuestoCountry(code: "TT", name: "Trinidad y Tobago", law: "Consumer Protection and Safety Act", desc: "Incluye descripción, precio, condiciones y garantías conforme a la normativa aplicable."),
        PresupuestoCountry(code: "", name: "Otro", law: "Normativa local de defensa del consumidor", desc: "El documento se adapta a la normativa local de defensa del consumidor vigente en tu país.")
    ]

    static let trades = [
        "Aire Acondicionado", "Electricista", "Plomero / Fontanero", "Técnico en Refrigeración", "Instalador de Gas",
        "Instalador de Energía Solar", "Cámaras / Alarmas", "Albañil / Constructor", "Carpintero", "Herrería / Vidriería",
        "Mecánico / Taller", "Servicio Técnico", "Fumigación", "Salón de Belleza / Barbería", "Limpieza / Empleada Doméstica",
        "Jardinería / Piscina", "Fotógrafo / Videógrafo", "Entrenador Personal / Catering"
    ]

    static let services: [String: [PresupuestoService]] = [
        "Electricista": [s("Instalación de tablero", 92000), s("Punto de luz", 18000), s("Instalación de ventilador", 35000), s("Cambio de cableado", 76000), s("Diagnóstico de falla", 22000)],
        "Aire Acondicionado": [s("Instalación de split", 95000), s("Mantenimiento", 28000), s("Carga de gas", 42000), s("Reparación de compresor", 68000)],
        "Plomero / Fontanero": [s("Reparación de fuga", 25000), s("Instalación de grifería", 32000), s("Destape de cañería", 38000), s("Instalación de tanque", 72000)],
        "Técnico en Refrigeración": [s("Reparación de heladera", 45000), s("Cambio de termostato", 30000), s("Mantenimiento de freezer", 35000), s("Carga de refrigerante", 48000)],
        "Instalador de Gas": [s("Instalación de calefón", 78000), s("Revisión de fuga de gas", 35000), s("Instalación de cocina", 42000), s("Habilitación de gas", 55000)],
        "Instalador de Energía Solar": [s("Instalación de panel solar", 180000), s("Mantenimiento de paneles", 45000), s("Instalación de inversor", 95000), s("Diagnóstico de sistema", 30000)],
        "Cámaras / Alarmas": [s("Instalación de cámara", 48000), s("Kit de 4 cámaras", 145000), s("Instalación de alarma", 62000), s("Mantenimiento de sistema", 28000)],
        "Albañil / Constructor": [s("Revoque de pared", 55000), s("Construcción de muro", 125000), s("Colocación de cerámica", 68000), s("Reparación de techo", 88000)],
        "Carpintero": [s("Mueble a medida", 135000), s("Reparación de puerta", 32000), s("Instalación de placard", 98000), s("Lustrado de mueble", 38000)],
        "Herrería / Vidriería": [s("Reja a medida", 95000), s("Colocación de vidrio", 42000), s("Portón de hierro", 165000), s("Reparación de ventana", 30000)],
        "Mecánico / Taller": [s("Service completo", 65000), s("Cambio de frenos", 52000), s("Diagnóstico computarizado", 22000), s("Cambio de correa", 48000)],
        "Servicio Técnico": [s("Reparación de lavarropas", 38000), s("Reparación de TV", 42000), s("Mantenimiento de PC", 28000), s("Diagnóstico técnico", 18000)],
        "Fumigación": [s("Fumigación de casa", 45000), s("Control de cucarachas", 32000), s("Control de roedores", 48000), s("Fumigación de jardín", 38000)],
        "Salón de Belleza / Barbería": [s("Corte + peinado", 18000), s("Manicura completa", 22000), s("Coloración", 45000), s("Barbería + afeitado", 20000)],
        "Limpieza / Empleada Doméstica": [s("Limpieza profunda", 55000), s("Limpieza semanal", 35000), s("Limpieza post-obra", 78000), s("Limpieza de tapizados", 42000)],
        "Jardinería / Piscina": [s("Mantenimiento de piscina", 42000), s("Corte de césped", 22000), s("Limpieza de piscina", 35000), s("Poda de árboles", 48000)],
        "Fotógrafo / Videógrafo": [s("Sesión de fotos", 85000), s("Cobertura de evento", 145000), s("Video de evento", 125000), s("Edición de fotos", 32000)],
        "Entrenador Personal / Catering": [s("Plan de entrenamiento", 38000), s("Sesión personal", 25000), s("Catering para 20 personas", 145000), s("Clase grupal", 30000)]
    ]

    /// Values are written into the document, so they stay Spanish; the hint explains them in the UI language.
    static var paymentMethods: [(value: String, hint: String)] {
        [("Tarjeta", DK.tr("karta", "card")), ("Efectivo", DK.tr("gotówka", "cash")), ("Transferencia", DK.tr("przelew", "bank transfer"))]
    }

    private static func s(_ name: String, _ price: Double) -> PresupuestoService {
        PresupuestoService(name: name, price: price)
    }
}

// MARK: - Small views

/// Tappable wrapper around arbitrary content (trade tiles, service rows, package cards, send buttons).
private final class PresupuestoTapView: UIControl {

    var onTap: (() -> Void)?

    init(_ contentView: UIView, insets: UIEdgeInsets = .zero, background: UIColor = .clear, cornerRadius: CGFloat = 16,
         border: UIColor? = nil, label: String) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = background
        layer.cornerRadius = cornerRadius
        if let border = border {
            layer.borderWidth = 1
            layer.borderColor = border.cgColor
        }
        contentView.isUserInteractionEnabled = false
        contentView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(contentView)
        NSLayoutConstraint.activate([
            contentView.topAnchor.constraint(equalTo: topAnchor, constant: insets.top),
            contentView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: insets.left),
            contentView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -insets.right),
            contentView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -insets.bottom)
        ])
        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityLabel = label
        addTarget(self, action: #selector(tapped), for: .touchUpInside)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.6 : 1 }
    }

    override var isSelected: Bool {
        didSet { accessibilityTraits = isSelected ? [.button, .selected] : .button }
    }

    @objc private func tapped() {
        onTap?()
    }
}

/// Frame-based pill used inside `PresupuestoFlowView`.
private final class PresupuestoChip: UIControl {

    var onTap: (() -> Void)?
    private let label: UILabel
    private var fill: UIView?

    init(title: String, selected: Bool) {
        label = DK.label(title, size: 12, weight: .bold, color: selected ? .white : DK.text, lines: 1, alignment: .center)
        super.init(frame: .zero)
        backgroundColor = DK.tile
        clipsToBounds = true
        if selected {
            let gradient = DKGradientView()
            gradient.isUserInteractionEnabled = false
            addSubview(gradient)
            fill = gradient
        }
        addSubview(label)
        isAccessibilityElement = true
        accessibilityLabel = title
        accessibilityTraits = selected ? [.button, .selected] : .button
        addTarget(self, action: #selector(tapped), for: .touchUpInside)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func sizeThatFits(_ size: CGSize) -> CGSize {
        let text = label.intrinsicContentSize
        return CGSize(width: ceil(text.width) + 24, height: ceil(text.height) + 16)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
        fill?.frame = bounds
        label.frame = bounds
    }

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.6 : 1 }
    }

    @objc private func tapped() {
        onTap?()
    }
}

/// Wrapping row layout (the prototype's `flex-wrap`); its height follows the width it is given.
private final class PresupuestoFlowView: UIView {

    private let spacing: CGFloat
    private var contentHeight: CGFloat = 0

    init(_ views: [UIView], spacing: CGFloat = 6) {
        self.spacing = spacing
        super.init(frame: .zero)
        views.forEach { addSubview($0) }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var intrinsicContentSize: CGSize {
        CGSize(width: UIView.noIntrinsicMetric, height: contentHeight)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(bounds.size)
            if x > 0, x + size.width > bounds.width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            view.frame = CGRect(x: x, y: y, width: min(size.width, bounds.width), height: size.height)
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        let height = y + rowHeight
        if abs(height - contentHeight) > 0.5 {
            contentHeight = height
            invalidateIntrinsicContentSize()
        }
    }
}

/// Share-sheet item that also carries an e-mail subject and the data type (used for the PDF).
private final class PresupuestoShareItem: NSObject, UIActivityItemSource {

    private let item: Any
    private let subject: String
    private let typeIdentifier: String

    init(item: Any, subject: String, typeIdentifier: String) {
        self.item = item
        self.subject = subject
        self.typeIdentifier = typeIdentifier
    }

    func activityViewControllerPlaceholderItem(_ activityViewController: UIActivityViewController) -> Any {
        item
    }

    func activityViewController(_ activityViewController: UIActivityViewController,
                                itemForActivityType activityType: UIActivity.ActivityType?) -> Any? {
        item
    }

    func activityViewController(_ activityViewController: UIActivityViewController,
                                subjectForActivityType activityType: UIActivity.ActivityType?) -> String {
        subject
    }

    func activityViewController(_ activityViewController: UIActivityViewController,
                                dataTypeIdentifierForActivityType activityType: UIActivity.ActivityType?) -> String {
        typeIdentifier
    }
}

// MARK: - Screen

final class PresupuestoViewController: DKScreenViewController {

    private var step = 1
    private var countryIndex = 2            // Bolivia, as in the prototype
    private var trade = "Electricista"
    private var form = PresupuestoForm()
    private var selected: [PresupuestoService] = []
    private var package: PresupuestoPackage?
    private var payment = PresupuestoPaymentForm()
    private var isPaying = false
    private var activePaymentSheet: PaymentSheet?
    /// Set once Stripe completes but backend confirmation has not succeeded yet,
    /// so a retry re-confirms instead of charging the card a second time.
    private var pendingPaymentIntentId = ""
    private var transaction = ""
    private var sentChannels: [PresupuestoChannel] = []
    private var packagePrices: [String: PresupuestoPriceInfo] = [:]
    private var pricesCountryCode = "__not_loaded__"
    private var pricesLoading = false
    private var archiveId = ""
    private var archiveFileName = ""
    private var archiveError = ""
    private var isArchiving = false

    // Views refreshed in place while typing, so text fields keep focus
    private let tradeSearch = DKSearchField(placeholder: DK.tr("Ej: electricista, piscina...", "E.g. electrician, pool…"))
    private let tradeList = UIStackView()
    private let tradeLabel = UILabel()
    private let servicesList = DK.vstack([], spacing: 6)
    private var totalLabels: [UILabel] = []
    private var breakdownLabels: [UILabel] = []

    init() {
        super.init(nibName: nil, bundle: nil)
        title = ServiceAppI18n.tr("quotes_title")
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        tradeList.axis = .vertical
        tradeSearch.onChange = { [weak self] _ in self?.renderTrades() }
        super.viewDidLoad()
        loadPrices()
    }

    private var country: PresupuestoCountry { PresupuestoData.countries[countryIndex] }

    private static func number(_ text: String) -> Double {
        Double(text.filter { "0123456789.-".contains($0) }) ?? 0
    }

    private static func money(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "es_ES")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = true
        formatter.maximumFractionDigits = 2
        return formatter.string(from: NSNumber(value: value)) ?? String(Int(value))
    }

    private var servicesSum: Double { selected.reduce(0) { $0 + $1.price } }

    private var total: Double {
        max(0, Self.number(form.labor) + Self.number(form.materials) + servicesSum - Self.number(form.discount))
    }

    private func loadPrices() {
        guard !pricesLoading, pricesCountryCode != country.code,
              let token = Helper.getToken(), let url = IZURL.presupuestoPricesEndpoint else { return }
        pricesLoading = true
        let requestedCode = country.code
        let headers = ["Authorization": token, "Content-Type": ContentType.json]
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post,
                     parameters: ["country": country.name, "countryCode": country.code],
                     encoding: JSONEncoding.default, headers: headers)
            .responseJSON { [weak self] response in
                guard let self = self else { return }
                self.pricesLoading = false
                if response.result.isSuccess,
                   (200...299).contains(response.response?.statusCode ?? 0),
                   let raw = response.result.value {
                    let json = JSON(raw)
                    func read(_ key: String) -> PresupuestoPriceInfo? {
                        let item = json[key]
                        guard let amount = item["amountMinor"].int64,
                              let currency = item["currency"].string, !currency.isEmpty else { return nil }
                        return PresupuestoPriceInfo(amountMinor: amount, currency: currency.uppercased())
                    }
                    let inicio = read("inicio")
                    let completo = read("completo")
                    if self.country.code == requestedCode, let inicio = inicio, let completo = completo {
                        self.packagePrices = ["inicio": inicio, "completo": completo]
                        self.pricesCountryCode = requestedCode
                    } else if self.country.code == requestedCode {
                        self.toast(json["message"].string ?? DK.tr("Nie udało się pobrać cen. Dotknij ponownie kraju, aby spróbować jeszcze raz.", "Could not load prices. Tap the country again to retry."))
                    }
                } else if self.country.code == requestedCode {
                    self.toast(DK.tr("Nie udało się pobrać cen. Dotknij ponownie kraju, aby spróbować jeszcze raz.", "Could not load prices. Tap the country again to retry."))
                }
                if self.country.code != requestedCode {
                    self.loadPrices()
                } else if self.step == 2 || self.step == 3 {
                    self.rebuild()
                }
            }
    }

    private func priceText(for option: PresupuestoPackage) -> String {
        guard let price = packagePrices[option.apiValue] else {
            return pricesLoading ? DK.tr("Calculando precio…", "Loading price…")
                : DK.tr("Precio no disponible — toca el país para reintentar.", "Price unavailable — tap the country to retry.")
        }
        let divisor = price.currency == "CLP" ? 1.0 : 100.0
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = price.currency
        formatter.locale = Locale(identifier: "es_ES")
        return formatter.string(from: NSNumber(value: Double(price.amountMinor) / divisor))
            ?? "\(Double(price.amountMinor) / divisor) \(price.currency)"
    }

    private func quoteCurrencyCode() -> String {
        switch country.code {
        case "BR": return "BRL"
        case "CL": return "CLP"
        case "CO": return "COP"
        case "PE": return "PEN"
        case "UY": return "UYU"
        default: return "USD"
        }
    }

    private func go(to newStep: Int) {
        step = newStep
        rebuild()
        scrollView.setContentOffset(.zero, animated: false)
    }

    override func buildContent() -> [UIView] {
        totalLabels = []
        breakdownLabels = []
        var views: [UIView] = [headerCard()]
        switch step {
        case 1: views.append(contentsOf: dataStep())
        case 2: views.append(contentsOf: packageStep())
        case 3: views.append(contentsOf: paymentStep())
        default: views.append(contentsOf: sendStep())
        }
        return views
    }

    // MARK: Header with step indicator

    private func headerCard() -> UIView {
        let labels = [DK.tr("1 Datos", "1 Details"), DK.tr("2 Paquete", "2 Package"), DK.tr("3 Płatność", "3 Payment"), DK.tr("4 Enviar", "4 Send")]
        let steps = DK.hstack([], spacing: 4, alignment: .top, distribution: .fillEqually)
        for (index, text) in labels.enumerated() {
            let number = index + 1
            let reached = step >= number
            let dot = DK.label(step > number ? "✓" : "\(number)", size: 12, weight: .bold, color: reached ? DK.blue : .white, lines: 1, alignment: .center)
            dot.backgroundColor = reached ? .white : UIColor.white.withAlphaComponent(0.25)
            dot.layer.cornerRadius = 13
            dot.clipsToBounds = true
            dot.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([dot.widthAnchor.constraint(equalToConstant: 26), dot.heightAnchor.constraint(equalToConstant: 26)])
            steps.addArrangedSubview(DK.vstack([dot, DK.label(text, size: 10, weight: .bold, color: .white, lines: 1, alignment: .center)], spacing: 4, alignment: .center))
        }
        let stack = DK.vstack([
            DK.label(DK.tr("Presupuesto + Garantía + Manual de Uso.", "Quote + Warranty + User Guide."), size: 18, weight: .bold, color: .white),
            DK.label(DK.tr("Genera documentos profesionales para Sudamérica en minutos.", "Create professional documents for South America in minutes."), size: 12, color: UIColor.white.withAlphaComponent(0.9)),
            DK.label(DK.trf("Presupuesto · %1$@ · Paso %2$@ / 4", "Quote · %1$@ · Step %2$@ / 4", DK.tr("Nowy dokument", "New document"), "\(step)"), size: 11, weight: .bold, color: UIColor.white.withAlphaComponent(0.85)),
            steps
        ], spacing: 8)
        let hero = DKGradientView(cornerRadius: 24, colors: [PresupuestoData.deepBlue, DK.blue])
        stack.translatesAutoresizingMaskIntoConstraints = false
        hero.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: hero.topAnchor, constant: 18),
            stack.bottomAnchor.constraint(equalTo: hero.bottomAnchor, constant: -18),
            stack.leadingAnchor.constraint(equalTo: hero.leadingAnchor, constant: 18),
            stack.trailingAnchor.constraint(equalTo: hero.trailingAnchor, constant: -18)
        ])
        return hero
    }

    private func box(_ views: [UIView], background: UIColor, spacing: CGFloat = 4) -> UIView {
        let wrap = DK.padded(DK.vstack(views, spacing: spacing), UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12))
        wrap.backgroundColor = background
        wrap.layer.cornerRadius = 16
        return wrap
    }

    private func totalLabel(size: CGFloat, color: UIColor) -> UILabel {
        let label = DK.label("\(DK.tr("TOTAL", "TOTAL")) $ \(Self.money(total))", size: size, weight: .bold, color: color, lines: 1)
        totalLabels.append(label)
        return label
    }

    private func refreshTotals() {
        totalLabels.forEach { $0.text = "\(DK.tr("TOTAL", "TOTAL")) $ \(Self.money(total))" }
        let values = [Self.number(form.labor), Self.number(form.materials), servicesSum, -Self.number(form.discount)]
        for (label, value) in zip(breakdownLabels, values) {
            label.text = (value < 0 ? "−$" : "$") + Self.money(abs(value))
        }
    }

    // MARK: Step 1 — data

    private func dataStep() -> [UIView] {
        // Country + trade
        let chips = PresupuestoData.countries.enumerated().map { index, item -> UIView in
            let chip = PresupuestoChip(title: item.name, selected: index == countryIndex)
            chip.onTap = { [weak self] in
                self?.countryIndex = index
                self?.loadPrices()
                self?.rebuild()
            }
            return chip
        }
        renderTrades()
        let countryCard = DKCard([
            DK.label(DK.tr("1 · Completa los datos", "1 · Enter the details"), size: 16, weight: .bold),
            DK.caption(DK.tr("País", "Country")),
            PresupuestoFlowView(chips),
            box([DK.label(country.law, size: 12, weight: .bold, color: PresupuestoData.deepBlue), DK.label(country.desc, size: 12, color: DK.text)], background: DK.blueSoft),
            DK.label(DK.tr("2 · Busca tu oficio", "2 · Find your trade"), size: 16, weight: .bold),
            tradeSearch,
            tradeList,
            tradeLabel
        ], spacing: 10)

        // Document fields
        let example = DKButton(title: DK.tr("Ejemplo completado", "Load example"), symbol: "wand.and.stars", style: .soft(tint: DK.blue, background: DK.blueSoft), height: 40, fontSize: 12)
        example.onTap = { [weak self] in
            self?.form = PresupuestoForm()
            self?.selected = []
            self?.rebuild()
            self?.toast(DK.tr("Ejemplo cargado", "Example loaded"))
        }
        typealias Field = (String, WritableKeyPath<PresupuestoForm, String>, UIKeyboardType)
        let fields: [Field] = [
            (DK.tr("Nombre empresa", "Company name"), \.company, .default), (DK.tr("CUIT/RUT", "Tax ID"), \.taxId, .default), ("WhatsApp", \.whatsapp, .phonePad),
            (DK.tr("E-mail empresa/prestador", "Company / provider email"), \.emailCompany, .emailAddress), (DK.tr("Nombre cliente", "Customer name"), \.client, .default),
            (DK.tr("E-mail cliente", "Customer email"), \.emailClient, .emailAddress), (DK.tr("N° documento", "Document no."), \.docNumber, .default),
            (DK.tr("Dirección instalación", "Installation address"), \.address, .default), (DK.tr("Fecha", "Date"), \.date, .numbersAndPunctuation),
            (DK.tr("Fecha instalación", "Installation date"), \.installDate, .numbersAndPunctuation), (DK.tr("Precio mano de obra", "Labour cost"), \.labor, .decimalPad),
            (DK.tr("Materiales", "Materials"), \.materials, .decimalPad), (DK.tr("Descuento", "Discount"), \.discount, .decimalPad)
        ]
        var formViews: [UIView] = [DK.label(DK.tr("3 · Datos del documento", "3 · Document details"), size: 16, weight: .bold), example]
        for (caption, keyPath, keyboard) in fields {
            let field = DKTextField(placeholder: caption, text: form[keyPath: keyPath], keyboard: keyboard)
            field.autocapitalizationType = (keyboard == .emailAddress) ? .none : .sentences
            field.onChange = { [weak self] value in
                self?.form[keyPath: keyPath] = value
                self?.refreshTotals()
            }
            formViews.append(DK.field(caption, field))
        }
        let methods = PresupuestoData.paymentMethods
        let methodTabs = DKPillTabs(titles: methods.map { $0.value }, selectedIndex: methods.firstIndex { $0.value == form.paymentMethod } ?? 0)
        methodTabs.onChange = { [weak self] index in self?.form.paymentMethod = methods[index].value }
        formViews.append(DK.field(DK.tr("Forma de pago", "Payment method"), methodTabs))

        var breakdown: [UIView] = [DK.caption(DK.tr("Total en vivo", "Live total"))]
        for caption in [DK.tr("Mano de obra", "Labour"), DK.tr("Materiales", "Materials"), DK.tr("Servicios agregados", "Added services"), DK.tr("Descuento", "Discount")] {
            let value = DK.label("", size: 12, weight: .bold, lines: 1, alignment: .right)
            breakdownLabels.append(value)
            breakdown.append(DK.hstack([DK.label(caption, size: 12, color: DK.muted), DK.spacer(), value]))
        }
        breakdown.append(totalLabel(size: 18, color: PresupuestoData.deepBlue))
        formViews.append(box(breakdown, background: DK.soft, spacing: 6))

        // Live preview with suggested services
        renderServices()
        let preview = DKCard([
            DK.caption(DK.tr("Vista previa en vivo", "Live preview")),
            DK.label(DK.trf("PRESUPUESTO — %1$@", "QUOTE — %1$@", form.company.isEmpty ? "Test" : form.company), size: 15, weight: .bold),
            DK.label(DK.trf("Cliente %1$@ · %2$@ · %3$@", "Customer %1$@ · %2$@ · %3$@", form.client.isEmpty ? "Mariana Lopez" : form.client, trade, country.name), size: 12, color: DK.muted),
            DK.label(country.law, size: 11, color: DK.faint),
            DK.label(DK.tr("Servicios sugeridos — toca para agregar:", "Suggested services — tap to add:"), size: 12, weight: .bold, color: DK.text),
            servicesList,
            totalLabel(size: 16, color: DK.ink)
        ], spacing: 8)

        let next = DKButton(title: DK.tr("Continuar al pago →", "Continue to payment →"), height: 54)
        next.onTap = { [weak self] in
            guard let self = self else { return }
            if self.form.company.trimmingCharacters(in: .whitespaces).isEmpty || self.form.client.trimmingCharacters(in: .whitespaces).isEmpty {
                self.toast(DK.tr("Podaj nazwę firmy i klienta", "Enter the company and client names"))
            } else {
                self.go(to: 2)
            }
        }
        let archiveButton = DKButton(title: DK.tr("Wszystkie zapisane Presupuestos", "All saved quotes"),
                                      symbol: "folder", style: .outline)
        archiveButton.onTap = { [weak self] in self?.loadCloudArchive() }
        refreshTotals()
        return [archiveButton, countryCard, DKCard(formViews, spacing: 10), preview, next]
    }

    private func renderTrades() {
        let query = tradeSearch.text.trimmingCharacters(in: .whitespaces).lowercased()
        let trades = PresupuestoData.trades.filter { query.isEmpty || $0.lowercased().contains(query) }
        let chips = trades.map { name -> UIView in
            let chip = PresupuestoChip(title: name == trade ? "\(name) ✓" : name, selected: name == trade)
            chip.onTap = { [weak self] in
                guard let self = self else { return }
                self.trade = name
                self.selected = []
                self.renderTrades()
                self.renderServices()
                self.refreshTotals()
            }
            return chip
        }
        tradeList.arrangedSubviews.forEach { $0.removeFromSuperview() }
        tradeList.addArrangedSubview(PresupuestoFlowView(chips))
        tradeLabel.attributedText = {
            let text = NSMutableAttributedString(string: "Oficio seleccionado: ", attributes: [.font: DK.font(12), .foregroundColor: DK.muted])
            text.append(NSAttributedString(string: trade, attributes: [.font: DK.font(12, .bold), .foregroundColor: DK.ink]))
            return text
        }()
    }

    private func renderServices() {
        servicesList.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for service in PresupuestoData.services[trade] ?? [] {
            let added = selected.contains(service)
            let row = DK.hstack([
                DK.label("\(added ? "✓ " : "+ ")\(service.name)", size: 12, weight: .bold, color: added ? PresupuestoData.emerald : DK.ink),
                DK.spacer(),
                DK.label("$\(Self.money(service.price))", size: 12, weight: .bold, lines: 1)
            ])
            let tap = PresupuestoTapView(row, insets: UIEdgeInsets(top: 10, left: 12, bottom: 10, right: 12),
                                         background: added ? DK.greenSoft : DK.soft, cornerRadius: 12, label: service.name)
            tap.onTap = { [weak self] in
                guard let self = self else { return }
                if let index = self.selected.firstIndex(of: service) { self.selected.remove(at: index) } else { self.selected.append(service) }
                self.renderServices()
                self.refreshTotals()
            }
            servicesList.addArrangedSubview(tap)
        }
        if !selected.isEmpty {
            servicesList.addArrangedSubview(DK.label(DK.trf("Agregados: %1$@", "Added: %1$@", selected.map { $0.name }.joined(separator: ", ")), size: 11, color: DK.muted))
        }
    }

    // MARK: Step 2 — package

    private func packageStep() -> [UIView] {
        func packageCard(_ option: PresupuestoPackage, subtitle: String, bullets: [String]) -> UIView {
            let isSelected = (package == option)
            var header: [UIView] = [DK.vstack([
                DK.label(option.name, size: 13, weight: .bold, color: isSelected ? DK.blue : DK.muted),
                DK.label(self.priceText(for: option), size: 22, weight: .bold)
            ], spacing: 2), DK.spacer()]
            if isSelected { header.append(DKIconTile(symbol: "checkmark", size: 30, gradient: true)) }
            var views: [UIView] = [DK.hstack(header, alignment: .top), DK.label(subtitle, size: 12, weight: .bold, color: DK.text)]
            views.append(contentsOf: bullets.map { DK.label("• \($0)", size: 12, color: DK.muted) })
            let tap = PresupuestoTapView(DK.vstack(views, spacing: 6), insets: UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16),
                                         background: isSelected ? DK.blueSoft : .white, cornerRadius: 22,
                                         border: isSelected ? DK.blue : DK.line, label: "\(option.name) \(self.priceText(for: option))")
            tap.onTap = { [weak self] in
                self?.package = option
                self?.rebuild()
            }
            return tap
        }
        let back = DKButton(title: DK.tr("Wstecz", "Back"), style: .outline)
        back.onTap = { [weak self] in self?.go(to: 1) }
        let next = DKButton(title: DK.tr("Continuar", "Continue"))
        next.isEnabled = package != nil && pricesCountryCode == country.code &&
            packagePrices[package?.apiValue ?? ""] != nil
        next.onTap = { [weak self] in
            guard let self = self else { return }
            self.payment.emailCompany = self.form.emailCompany
            self.payment.emailClient = self.form.emailClient
            self.go(to: 3)
        }
        return [
            DK.label(DK.tr("Elige tu paquete", "Choose your package"), size: 18, weight: .bold),
            packageCard(.inicio, subtitle: DK.tr("1 documento", "1 document"), bullets: [DK.tr("1 presupuesto + garantía + manual", "1 quote + warranty + guide"), DK.tr("Los 18 oficios", "18 trades")]),
            packageCard(.completo, subtitle: DK.tr("Paquete Completo, 3 documentos", "Complete package, 3 documents"),
                        bullets: [DK.tr("Paquete Completo, 3 documentos", "Complete package, 3 documents"), DK.tr("Los 18 oficios", "18 trades"), DK.tr("Ejemplos completados", "Completed examples"), DK.tr("Guardar documentos", "Save documents"),
                                  DK.tr("35 países de América", "35 countries across the Americas")]),
            DK.label(ServiceAppI18n.tr("quotes_tax_exclusive"), size: 11, color: DK.muted),
            DK.hstack([back, next], spacing: 8, distribution: .fillEqually)
        ]
    }

    // MARK: Step 3 — payment (real charge via Stripe PaymentSheet)
    //
    // Backend contract (no Presupuesto endpoint existed before this change):
    //   POST /api/Presupuesto/CreatePaymentIntent
    //     { plan, documentCount, companyEmail, clientEmail, company, client,
    //       country, trade, docNumber, address, date, installDate, taxId,
    //       whatsapp, paymentMethod, labor, materials, discount, total,
    //       services: [{ name, price }] }
    //     -> { paymentIntentId, clientSecret, customerId, ephemeralKeySecret,
    //          publishableKey, amountMinor, currency, productId, priceId }
    // The backend resolves amount/currency from the existing Stripe
    // product/price already used by docs.serviceapp.mobi for plan+countryCode
    // (e.g. INICIO/START 1 documento, COMPLETO 3 documentos); the app never
    // sends or invents an amount, and PaymentSheet shows the backend amount.
    //   POST /api/Presupuesto/ConfirmPayment
    //     { paymentIntentId, plan, documentCount, companyEmail, clientEmail, ...document fields as above }
    //     -> { paid, status, paymentIntentId, transactionId, emailSent }
    // The backend must price `plan`+`countryCode` server-side from that
    // existing Stripe price, verify the PaymentIntent with Stripe in ConfirmPayment,
    // and only then generate + e-mail the document. Auth matches the existing
    // Provider acceptance flow: Authorization token from Helper.getToken().

    private func paymentStep() -> [UIView] {
        let chosen = package ?? .inicio
        let companyMail = DKTextField(placeholder: DK.tr("E-mail", "Email"), text: payment.emailCompany, keyboard: .emailAddress)
        companyMail.autocapitalizationType = .none
        companyMail.onChange = { [weak self] in self?.payment.emailCompany = $0 }
        let clientMail = DKTextField(placeholder: DK.tr("E-mail", "Email"), text: payment.emailClient, keyboard: .emailAddress)
        clientMail.autocapitalizationType = .none
        clientMail.onChange = { [weak self] in self?.payment.emailClient = $0 }

        let summary = "\(DK.tr("Resumen", "Summary")): \(chosen == .completo ? DK.tr("COMPLETO", "COMPLETE") + " — 3 " + DK.tr("documentos", "documents") : DK.tr("INICIO", "START") + " — 1 " + DK.tr("documento", "document")) · \(priceText(for: chosen))"
        let paymentCard = DKCard([
            DK.label(DK.tr("4 - Pagar para generar y enviar por e-mail", "4 - Pay to generate and email"), size: 16, weight: .bold),
            DK.label(DK.tr("Al confirmar el pago, el sistema libera el documento completo y lo envía automáticamente.", "After payment is confirmed, the full document is released and emailed automatically."), size: 12, color: DK.muted),
            box([DK.hstack([DK.icon("creditcard", size: 14, color: DK.blue), DK.label(summary, size: 12, weight: .bold, color: DK.text)])], background: DK.blueSoft),
            DK.field(DK.tr("E-mail empresa", "Company email"), companyMail),
            DK.field(DK.tr("E-mail cliente", "Customer email"), clientMail),
            DK.hstack([DK.icon("lock", size: 11, color: DK.faint),
                       DK.label(DK.tr("Bezpieczna płatność Stripe — dane karty wpisujesz tylko w oknie Stripe.",
                                      "Secure payment by Stripe — card details are entered only in Stripe's payment window."),
                                size: 11, color: DK.faint)])
        ], spacing: 10)

        let back = DKButton(title: DK.tr("Wstecz", "Back"), style: .outline)
        back.isEnabled = !isPaying
        back.onTap = { [weak self] in self?.go(to: 2) }
        let pay = DKButton(title: isPaying ? DK.tr("Procesando pago...", "Processing payment…") : DK.trf("Pagar %1$@", "Pay %1$@", priceText(for: chosen)), symbol: isPaying ? nil : "lock")
        pay.isEnabled = !isPaying && packagePrices[chosen.apiValue] != nil
        pay.onTap = { [weak self] in self?.pay() }
        return [paymentCard, DK.hstack([back, pay], spacing: 8, distribution: .fillEqually)]
    }

    private func documentParams(chosen: PresupuestoPackage) -> [String: Any] {
        [
            "plan": chosen.apiValue,
            "documentCount": chosen.documentCount,
            "companyEmail": payment.emailCompany.trimmingCharacters(in: .whitespacesAndNewlines),
            "clientEmail": payment.emailClient.trimmingCharacters(in: .whitespacesAndNewlines),
            "company": form.company,
            "client": form.client,
            "country": country.name,
            "countryCode": country.code,
            "trade": trade,
            "docNumber": form.docNumber,
            "address": form.address,
            "date": form.date,
            "installDate": form.installDate,
            "taxId": form.taxId,
            "whatsapp": form.whatsapp,
            "paymentMethod": form.paymentMethod,
            "labor": Self.number(form.labor),
            "materials": Self.number(form.materials),
            "discount": Self.number(form.discount),
            "total": total,
            "services": selected.map { ["name": $0.name, "price": $0.price] }
        ]
    }

    private func pay() {
        view.endEditing(true)
        let companyEmail = payment.emailCompany.trimmingCharacters(in: .whitespacesAndNewlines)
        let clientEmail = payment.emailClient.trimmingCharacters(in: .whitespacesAndNewlines)
        if !companyEmail.contains("@") { return toast(DK.tr("Ingresa el e-mail de la empresa", "Enter a valid company email")) }
        if !clientEmail.contains("@") { return toast(DK.tr("Ingresa el e-mail del cliente", "Enter a valid customer email")) }
        let chosen = package ?? .inicio
        isPaying = true
        rebuild()
        // Stripe already took the money but confirmation failed earlier:
        // re-confirm only, never create a second charge.
        if !pendingPaymentIntentId.isEmpty {
            confirmPayment(paymentIntentId: pendingPaymentIntentId, chosen: chosen)
            return
        }
        guard let token = Helper.getToken(),
              let url = IZURL.presupuestoCreatePaymentIntentEndpoint else {
            finishPayingWithError(Constants.defaultErrorMessage)
            return
        }
        let headers = ["Authorization": token, "Content-Type": ContentType.json]
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: documentParams(chosen: chosen),
                     encoding: JSONEncoding.default, headers: headers)
            .responseJSON { [weak self] response in
                guard let self = self else { return }
                let statusCode = response.response?.statusCode ?? 0
                if statusCode == 401 {
                    Helper.removeTokenInfo()
                    self.finishPayingWithError(Constants.defaultErrorMessage)
                    return
                }
                guard response.result.isSuccess, let raw = response.result.value else {
                    self.finishPayingWithError("No se pudo iniciar el pago. Inténtalo de nuevo.")
                    return
                }
                let json = JSON(raw)
                if statusCode >= 400 {
                    let msg = json["message"].string ?? json["Message"].string
                        ?? "No se pudo iniciar el pago. Inténtalo de nuevo."
                    self.finishPayingWithError(msg)
                    return
                }
                if let amount = json["amountMinor"].int64,
                   let currency = json["currency"].string?.uppercased(), !currency.isEmpty {
                    let returnedPrice = PresupuestoPriceInfo(amountMinor: amount, currency: currency)
                    if let shownPrice = self.packagePrices[chosen.apiValue],
                       (shownPrice.amountMinor != amount || shownPrice.currency != currency) {
                        let abandonedIntentId = json["paymentIntentId"].string ?? json["id"].string ?? ""
                        if !abandonedIntentId.isEmpty { self.cancelUnpaidIntent(abandonedIntentId) }
                        self.packagePrices[chosen.apiValue] = returnedPrice
                        self.isPaying = false
                        self.rebuild()
                        self.toast(DK.tr("Cena pakietu uległa zmianie. Sprawdź nową kwotę i ponów płatność.", "The package price changed. Review the updated amount and try again."))
                        return
                    }
                    self.packagePrices[chosen.apiValue] = returnedPrice
                }
                let clientSecret = json["clientSecret"].string
                    ?? json["paymentIntentClientSecret"].string ?? ""
                // PaymentIntent id is the part of the client secret before "_secret_".
                let paymentIntentId = json["paymentIntentId"].string ?? json["id"].string
                    ?? clientSecret.components(separatedBy: "_secret_").first ?? ""
                let serverKey = (json["publishableKey"].string ?? "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                let publishableKey = !serverKey.isEmpty ? serverKey : Constants.stripePublishableKey
                let customerId = json["customer"]["id"].string
                    ?? json["customer"].string
                    ?? json["customerId"].string
                    ?? json["stripeCustomerId"].string
                    ?? ""
                let ephemeralKeySecret = json["customer"]["ephemeralKeySecret"].string
                    ?? json["ephemeralKeySecret"].string
                    ?? json["ephemeralKey"].string
                    ?? json["customerEphemeralKeySecret"].string
                    ?? ""
                guard !clientSecret.isEmpty else {
                    self.finishPayingWithError("No se pudo iniciar el pago. Inténtalo de nuevo.")
                    return
                }
                if !publishableKey.isEmpty {
                    StripeAPI.defaultPublishableKey = publishableKey
                    STPAPIClient.shared.publishableKey = publishableKey
                }
                self.presentStripeSheet(clientSecret: clientSecret,
                                        paymentIntentId: paymentIntentId,
                                        customerId: customerId,
                                        ephemeralKeySecret: ephemeralKeySecret,
                                        chosen: chosen)
            }
    }

    private func presentStripeSheet(clientSecret: String, paymentIntentId: String,
                                    customerId: String, ephemeralKeySecret: String,
                                    chosen: PresupuestoPackage) {
        if (STPAPIClient.shared.publishableKey ?? "").isEmpty {
            let key = Constants.stripePublishableKey
            StripeAPI.defaultPublishableKey = key
            STPAPIClient.shared.publishableKey = key
        }
        var config = PaymentSheet.Configuration()
        config.merchantDisplayName = "ServiceApp"
        config.returnURL = Constants.stripeReturnURL
        config.allowsDelayedPaymentMethods = true
        config.savePaymentMethodOptInBehavior = .requiresOptOut
        config.billingDetailsCollectionConfiguration.attachDefaultsToPaymentMethod = true
        if !form.company.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            config.defaultBillingDetails.name = form.company
        }
        let companyEmail = payment.emailCompany.trimmingCharacters(in: .whitespacesAndNewlines)
        if !companyEmail.isEmpty {
            config.defaultBillingDetails.email = companyEmail
        }
        if !customerId.isEmpty, !ephemeralKeySecret.isEmpty {
            config.customer = .init(id: customerId, ephemeralKeySecret: ephemeralKeySecret)
        }
        let sheet = PaymentSheet(paymentIntentClientSecret: clientSecret, configuration: config)
        activePaymentSheet = sheet
        sheet.present(from: self) { [weak self] result in
            guard let self = self else { return }
            self.activePaymentSheet = nil
            switch result {
            case .completed:
                // Document is released only after the backend verifies the
                // PaymentIntent as paid and generates/e-mails it.
                self.pendingPaymentIntentId = paymentIntentId
                self.confirmPayment(paymentIntentId: paymentIntentId, chosen: chosen)
            case .canceled:
                self.isPaying = false
                self.rebuild()
                self.toast(DK.tr("Pago cancelado. No se realizó ningún cargo.", "Payment cancelled. You were not charged."))
            case .failed:
                self.finishPayingWithError(DK.tr("El pago no se completó. Revisa los datos e inténtalo de nuevo.", "Payment was not completed. Check your details and try again."))
            }
        }
    }

    private func confirmPayment(paymentIntentId: String, chosen: PresupuestoPackage) {
        guard let token = Helper.getToken(),
              let url = IZURL.presupuestoConfirmPaymentEndpoint else {
            finishPayingWithError(DK.tr("El pago se recibió, pero falta confirmarlo. Toca Pagar para reintentar la confirmación.", "Payment was received but still needs confirmation. Tap Pay to retry confirmation."))
            return
        }
        var params = documentParams(chosen: chosen)
        params["paymentIntentId"] = paymentIntentId
        let headers = ["Authorization": token, "Content-Type": ContentType.json]
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: params,
                     encoding: JSONEncoding.default, headers: headers)
            .responseJSON { [weak self] response in
                guard let self = self else { return }
                let statusCode = response.response?.statusCode ?? 0
                if statusCode == 401 {
                    Helper.removeTokenInfo()
                    self.finishPayingWithError(DK.tr("El pago se recibió, pero falta confirmarlo. Toca Pagar para reintentar la confirmación.", "Payment was received but still needs confirmation. Tap Pay to retry confirmation."))
                    return
                }
                let json = response.result.value.map { JSON($0) } ?? JSON.null
                let status = (json["status"].string ?? "").lowercased()
                let paid = json["paid"].bool ?? (status == "paid" || status == "succeeded")
                guard (200...299).contains(statusCode), paid else {
                    let msg = json["message"].string ?? json["Message"].string
                        ?? "El pago se recibió, pero falta confirmarlo. Toca Pagar para reintentar la confirmación."
                    self.finishPayingWithError(msg)
                    return
                }
                self.isPaying = false
                self.pendingPaymentIntentId = ""
                self.transaction = json["transactionId"].string
                    ?? json["paymentIntentId"].string
                    ?? paymentIntentId
                self.go(to: 4)
                self.archivePaidDocument(paymentIntentId: paymentIntentId, chosen: chosen)
                self.toast(DK.tr("Pago confirmado", "Payment confirmed"))
            }
    }

    private func archivePayload(paymentIntentId: String, chosen: PresupuestoPackage) -> [String: Any] {
        [
            "paymentIntentId": paymentIntentId,
            "documentNumber": form.docNumber,
            "customerName": form.client,
            "customerEmail": payment.emailClient.trimmingCharacters(in: .whitespacesAndNewlines),
            "serviceName": trade,
            "address": form.address,
            "providerName": form.company,
            "description": "",
            "amount": total,
            "currency": quoteCurrencyCode(),
            "date": form.date,
            "country": country.name,
            "countryCode": country.code,
            "countryLaw": country.law,
            "countryDescription": country.desc,
            "taxId": form.taxId,
            "providerPhone": form.whatsapp,
            "providerEmail": payment.emailCompany.trimmingCharacters(in: .whitespacesAndNewlines),
            "installationDate": form.installDate,
            "paymentMethod": form.paymentMethod,
            "packageName": chosen.apiValue.uppercased(),
            "labor": Self.number(form.labor),
            "materials": Self.number(form.materials),
            "discount": Self.number(form.discount),
            "services": selected.map { ["name": $0.name, "price": $0.price] }
        ]
    }

    private func archivePaidDocument(paymentIntentId: String, chosen: PresupuestoPackage) {
        guard let token = Helper.getToken(), let url = IZURL.presupuestoArchiveEndpoint else {
            archiveError = DK.tr("Brak połączenia z archiwum.", "Cloud archive is unavailable.")
            rebuild()
            return
        }
        isArchiving = true
        archiveError = ""
        rebuild()
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post,
                     parameters: archivePayload(paymentIntentId: paymentIntentId, chosen: chosen),
                     encoding: JSONEncoding.default,
                     headers: ["Authorization": token, "Content-Type": ContentType.json])
            .responseJSON { [weak self] response in
                guard let self = self else { return }
                self.isArchiving = false
                let json = response.result.value.map { JSON($0) } ?? JSON.null
                if (200...299).contains(response.response?.statusCode ?? 0),
                   let id = json["id"].string ?? json["Id"].string {
                    self.archiveId = id
                    self.archiveFileName = json["fileName"].string ?? json["FileName"].string ?? "Presupuesto.pdf"
                    self.archiveError = ""
                } else {
                    self.archiveError = json["message"].string ?? json["Message"].string
                        ?? DK.tr("Nie udało się zapisać dokumentu w archiwum.", "Could not save the document to the cloud archive.")
                }
                if self.step == 4 { self.rebuild() }
            }
    }

    private func loadCloudArchive() {
        guard let token = Helper.getToken(), let url = IZURL.presupuestoAllQuotesEndpoint else {
            return toast(DK.tr("Zaloguj się ponownie, aby otworzyć archiwum.", "Sign in again to open the archive."))
        }
        AlamofireSessionManager.sharedInstance
            .request(url, method: .get, headers: ["Authorization": token])
            .responseJSON { [weak self] response in
                guard let self = self else { return }
                let json = response.result.value.map { JSON($0) } ?? JSON.null
                let items = json["documents"].arrayValue
                guard (200...299).contains(response.response?.statusCode ?? 0), !items.isEmpty else {
                    self.toast(DK.tr("Archiwum nie zawiera jeszcze dokumentów.", "There are no archived documents yet."))
                    return
                }
                let alert = UIAlertController(title: DK.tr("Wszystkie zapisane Presupuestos", "All saved quotes"),
                                              message: nil, preferredStyle: .actionSheet)
                for item in items {
                    let id = item["id"].string ?? ""
                    let customer = item["customerName"].string ?? ""
                    guard !id.isEmpty else { continue }
                    let documents = item["documents"].arrayValue
                    let entries: [(String, String)] = documents.isEmpty
                        ? [("presupuesto", item["fileName"].string ?? "Presupuesto.pdf")]
                        : documents.map { ($0["type"].string ?? "presupuesto", $0["fileName"].string ?? "Presupuesto.pdf") }
                    for (type, name) in entries {
                        alert.addAction(UIAlertAction(title: "\(name) · \(customer)", style: .default) { [weak self] _ in
                            self?.downloadArchivedQuote(id: id, documentType: type)
                        })
                    }
                }
                alert.addAction(UIAlertAction(title: DK.tr("Zamknij", "Close"), style: .cancel))
                if let popover = alert.popoverPresentationController { popover.sourceView = self.view; popover.sourceRect = self.view.bounds }
                self.present(alert, animated: true)
            }
    }

    private func downloadArchiveFiles(id: String, documentTypes: [String], index: Int = 0,
                                       files: [URL] = [], completion: @escaping ([URL]?) -> Void) {
        guard index < documentTypes.count, let token = Helper.getToken(),
              let encodedType = documentTypes[index].addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: (IZURL.presupuestoAllQuotesEndpoint?.deletingLastPathComponent().absoluteString ?? "") + "/Download/\(id)?documentType=\(encodedType)") else {
            completion(files.isEmpty ? nil : files)
            return
        }
        AlamofireSessionManager.sharedInstance
            .request(url, method: .get, headers: ["Authorization": token])
            .responseData { [weak self] response in
                guard let self = self, let data = response.result.value,
                      (200...299).contains(response.response?.statusCode ?? 0) else {
                    completion(nil)
                    return
                }
                let file = FileManager.default.temporaryDirectory
                    .appendingPathComponent("Presupuesto-\(id)-\(documentTypes[index]).pdf")
                do {
                    try data.write(to: file, options: .atomic)
                    self.downloadArchiveFiles(id: id, documentTypes: documentTypes,
                                              index: index + 1, files: files + [file], completion: completion)
                } catch {
                    completion(nil)
                }
            }
    }

    private func downloadArchivedQuote(id: String, documentType: String) {
        downloadArchiveFiles(id: id, documentTypes: [documentType]) { [weak self] files in
            guard let self = self, let files = files else {
                self?.toast(DK.tr("Nie udało się pobrać dokumentu.", "Could not download the document."))
                return
            }
            let activity = UIActivityViewController(activityItems: files, applicationActivities: nil)
            activity.popoverPresentationController?.sourceView = self.view
            activity.popoverPresentationController?.sourceRect = self.view.bounds
            self.present(activity, animated: true)
        }
    }

    private func cancelUnpaidIntent(_ paymentIntentId: String) {
        guard let token = Helper.getToken(), let url = IZURL.presupuestoCancelPaymentEndpoint else { return }
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post,
                     parameters: ["paymentIntentId": paymentIntentId],
                     encoding: JSONEncoding.default,
                     headers: ["Authorization": token, "Content-Type": ContentType.json])
            .responseJSON { _ in }
    }

    private func finishPayingWithError(_ message: String) {
        isPaying = false
        rebuild()
        toast(message)
    }

    // MARK: Step 4 — send

    private func message(for channel: PresupuestoChannel) -> String {
        let client = form.client.isEmpty ? "Mariana Lopez" : form.client
        let documentNames = package == .completo ? "Presupuesto + Garantía + Manual de Uso" : "Presupuesto"
        if channel == .email {
            return "Hola \(client),\n\nTe envío tu \(documentNames).\n\nEmpresa: \(form.company)\nOficio: \(trade)\nPaís: \(country.name)\nN° documento: \(form.docNumber)\nDirección: \(form.address)\nFecha de instalación: \(form.installDate)\nTotal: $\(Self.money(total))\n\n\(country.law)\n\nAdjunto: \(documentNames) (PDF).\n\nGracias,\n\(form.company)"
        }
        return "Hola \(client), te envío tu \(documentNames). Total $\(Self.money(total)). Empresa: \(form.company) · \(trade) · \(country.name). N° \(form.docNumber). \(country.law). ¡Gracias!"
    }

    private func sendStep() -> [UIView] {
        let chosen = package ?? .inicio
        let paid = DKCard([
            DK.hstack([DK.spacer(), DKIconTile(symbol: "checkmark", tint: PresupuestoData.emerald, background: DK.greenSoft, size: 52), DK.spacer()]),
            DK.label(DK.tr("Pago confirmado", "Payment confirmed"), size: 18, weight: .bold, alignment: .center),
            DK.label(DK.trf("Transacción: %1$@", "Transaction: %1$@", transaction), size: 12, color: DK.muted, alignment: .center),
            DK.label(DK.trf("Paquete %1$@ · %2$@", "Package %1$@ · %2$@", chosen.name, priceText(for: chosen)), size: 12, weight: .bold, color: DK.text, alignment: .center)
        ], spacing: 6)

        var sendViews: [UIView] = [
            DK.label(DK.tr("Enviar documento", "Send document"), size: 16, weight: .bold),
            DK.label(isArchiving ? DK.tr("Guardando en el archivo seguro…", "Saving to secure cloud archive…")
                      : (!archiveId.isEmpty ? DK.trf("Archivado: %1$@", "Archived: %1$@", archiveFileName)
                         : (!archiveError.isEmpty ? archiveError : DK.tr("El documento se sincroniza con el archivo de tu cuenta.", "The document is syncing to your account archive."))),
                     size: 11, color: DK.muted),
            DK.label(DK.trf("Enviados: %1$@", "Sent: %1$@", "\(sentChannels.count)") + (sentChannels.isEmpty ? "" : " · \(sentChannels.map { $0.name }.joined(separator: ", "))"), size: 12, color: DK.muted)
        ]
        if !archiveId.isEmpty {
            let archiveButton = DKButton(title: DK.tr("Wszystkie zapisane Presupuestos", "All saved quotes"), symbol: "folder", style: .outline)
            archiveButton.onTap = { [weak self] in self?.loadCloudArchive() }
            sendViews.append(archiveButton)
        } else if !isArchiving {
            let retryArchive = DKButton(title: DK.tr("Ponów zapis w archiwum", "Retry cloud archive"), symbol: "arrow.clockwise", style: .outline)
            retryArchive.onTap = { [weak self] in
                guard let self = self, let chosen = self.package else { return }
                self.archivePaidDocument(paymentIntentId: self.transaction, chosen: chosen)
            }
            sendViews.append(retryArchive)
        }
        for channel in PresupuestoChannel.allCases {
            let sent = sentChannels.contains(channel)
            let button = DKButton(title: DK.trf("Enviar por %1$@", "Send via %1$@", channel.name) + (sent ? " · " + DK.tr("Enviado ✓", "Sent ✓") : ""),
                                  symbol: channel == .email ? "envelope" : "message",
                                  style: sent ? .soft(tint: DK.green, background: DK.greenSoft) : .soft(tint: DK.blue, background: DK.blueSoft))
            button.onTap = { [weak self, weak button] in
                guard let self = self, let button = button else { return }
                self.share(channel, from: button)
            }
            sendViews.append(button)
        }
        sendViews.append(box([
            DK.caption(DK.tr("Vista previa del documento", "Document preview")),
            DK.label(DK.trf("PRESUPUESTO — %1$@", "QUOTE — %1$@", form.company), size: 14, weight: .bold),
            DK.label(DK.trf("Cliente %1$@ · %2$@ · %3$@", "Customer %1$@ · %2$@ · %3$@", form.client, trade, country.name), size: 12, color: DK.muted),
            DK.label(DK.trf("Total: $ %1$@ · %2$@", "Total: $ %1$@ · %2$@", Self.money(total), country.law), size: 12, color: DK.text)
        ], background: DK.soft))

        let restart = DKButton(title: DK.tr("Nowy dokument", "New document"), symbol: "plus", style: .outline)
        restart.onTap = { [weak self] in
            guard let self = self else { return }
            self.form = PresupuestoForm()
            self.selected = []
            self.package = nil
            self.sentChannels = []
            self.transaction = ""
            self.pendingPaymentIntentId = ""
            self.archiveId = ""
            self.archiveFileName = ""
            self.archiveError = ""
            self.isArchiving = false
            self.packagePrices = [:]
            self.pricesCountryCode = "__not_loaded__"
            self.payment = PresupuestoPaymentForm()
            self.go(to: 1)
        }
        return [paid, DKCard(sendViews, spacing: 10), restart]
    }

    private func share(_ channel: PresupuestoChannel, from source: UIView) {
        guard !archiveId.isEmpty else {
            toast(DK.tr("Dokument nie został jeszcze zapisany w archiwum. Ponów zapis i spróbuj ponownie.", "The document is not in the cloud archive yet. Retry the archive and try again."))
            return
        }
        let subject = package == .completo
            ? DK.tr("Presupuesto + Garantía + Manual de Uso.", "Quote + Warranty + User Guide.")
            : DK.tr("Presupuesto.", "Quote.")
        let item = PresupuestoShareItem(item: message(for: channel), subject: subject, typeIdentifier: "public.plain-text")
        let types = package == .completo ? ["presupuesto", "garantia", "manual"] : ["presupuesto"]
        downloadArchiveFiles(id: archiveId, documentTypes: types) { [weak self, weak source] files in
            guard let self = self, let files = files else {
                self?.toast(DK.tr("Nie udało się pobrać załączników. Spróbuj ponownie.", "Could not download the attachments. Please retry."))
                return
            }
            let activityItems: [Any] = [item] + files.map { $0 as Any }
            let activity = UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
            activity.popoverPresentationController?.sourceView = source ?? self.view
            activity.popoverPresentationController?.sourceRect = source?.bounds ?? self.view.bounds
            activity.completionWithItemsHandler = { [weak self] _, completed, _, _ in
                guard let self = self, completed else { return }
                if !self.sentChannels.contains(channel) { self.sentChannels.append(channel) }
                self.rebuild()
                self.toast(DK.trf("Enviado por %1$@", "Sent via %1$@", channel.name))
            }
            self.present(activity, animated: true)
        }
    }
}
