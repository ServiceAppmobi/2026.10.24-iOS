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

private struct PresupuestoPreparedPayment {
    let package: PresupuestoPackage
    let paymentIntentId: String
    let clientSecret: String
    let customerId: String
    let ephemeralKeySecret: String
    let publishableKey: String
    let amountMinor: Int
    let currency: String
    let companyEmail: String
    let clientEmail: String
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
    private var preparedPayment: PresupuestoPreparedPayment?
    private var isPreparingPrice = false
    private var confirmedPackagePrice = ""
    private var currentPdfURL: URL?
    private var documentInteractionController: UIDocumentInteractionController?
    private var transaction = ""
    private var sentChannels: [PresupuestoChannel] = []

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

    private func go(to newStep: Int) {
        if newStep == 1 && pendingPaymentIntentId.isEmpty {
            if let prepared = preparedPayment { cancelPaymentIntent(prepared.paymentIntentId) }
            preparedPayment = nil
            confirmedPackagePrice = ""
        }
        step = newStep
        rebuild()
        scrollView.setContentOffset(.zero, animated: false)
        if newStep == 3 && pendingPaymentIntentId.isEmpty { preparePaymentIntentForDisplay() }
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
        let archive = DKButton(title: DK.tr("Todos los presupuestos guardados", "All saved quotes on this device"),
                               symbol: "folder", style: .outline)
        archive.onTap = { [weak self] in self?.showLocalArchive() }
        refreshTotals()
        return [countryCard, DKCard(formViews, spacing: 10), preview, archive, next]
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
                DK.label(option.listPrice, size: 22, weight: .bold)
            ], spacing: 2), DK.spacer()]
            if isSelected { header.append(DKIconTile(symbol: "checkmark", size: 30, gradient: true)) }
            var views: [UIView] = [DK.hstack(header, alignment: .top), DK.label(subtitle, size: 12, weight: .bold, color: DK.text)]
            views.append(contentsOf: bullets.map { DK.label("• \($0)", size: 12, color: DK.muted) })
            let tap = PresupuestoTapView(DK.vstack(views, spacing: 6), insets: UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16),
                                         background: isSelected ? DK.blueSoft : .white, cornerRadius: 22,
                                         border: isSelected ? DK.blue : DK.line, label: "\(option.name) \(option.listPrice)")
            tap.onTap = { [weak self] in
                self?.package = option
                self?.rebuild()
            }
            return tap
        }
        let back = DKButton(title: DK.tr("Wstecz", "Back"), style: .outline)
        back.onTap = { [weak self] in self?.go(to: 1) }
        let next = DKButton(title: DK.tr("Continuar", "Continue"))
        next.isEnabled = (package != nil)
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
        let preparedMatches = preparedPayment.map {
            $0.package == chosen &&
            $0.companyEmail == payment.emailCompany.trimmingCharacters(in: .whitespacesAndNewlines) &&
            $0.clientEmail == payment.emailClient.trimmingCharacters(in: .whitespacesAndNewlines)
        } ?? false
        let amount = preparedMatches ? formatPackagePrice(preparedPayment!.amountMinor, currency: preparedPayment!.currency) : nil
        let priceText = amount ?? (isPreparingPrice
            ? DK.tr("Calculando precio...", "Calculating price...")
            : DK.tr("El precio se calculará antes del pago", "Price will be calculated before payment"))
        let companyMail = DKTextField(placeholder: DK.tr("E-mail", "Email"), text: payment.emailCompany, keyboard: .emailAddress)
        companyMail.autocapitalizationType = .none
        companyMail.onChange = { [weak self] in self?.payment.emailCompany = $0 }
        let clientMail = DKTextField(placeholder: DK.tr("E-mail", "Email"), text: payment.emailClient, keyboard: .emailAddress)
        clientMail.autocapitalizationType = .none
        clientMail.onChange = { [weak self] in self?.payment.emailClient = $0 }

        let packageText = chosen == .completo
            ? DK.tr("COMPLETO", "COMPLETE") + " — 3 " + DK.tr("documentos", "documents")
            : DK.tr("INICIO", "START") + " — 1 " + DK.tr("documento", "document")
        let summary = DK.tr("Resumen", "Summary") + ": " + packageText + " · " + priceText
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
        back.isEnabled = !isPaying && !isPreparingPrice && pendingPaymentIntentId.isEmpty
        back.onTap = { [weak self] in self?.go(to: 2) }
        let payTitle: String
        if isPaying {
            payTitle = DK.tr("Procesando pago...", "Processing payment…")
        } else if !pendingPaymentIntentId.isEmpty {
            payTitle = DK.tr("Confirmar pago", "Confirm payment")
        } else if isPreparingPrice {
            payTitle = DK.tr("Calculando precio...", "Calculating price...")
        } else if let amount = amount {
            payTitle = DK.trf("Pagar %1$@", "Pay %1$@", amount)
        } else {
            payTitle = DK.tr("Actualizar precio", "Update price")
        }
        let pay = DKButton(title: payTitle, symbol: isPaying ? nil : "lock")
        pay.isEnabled = !isPaying && !isPreparingPrice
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

    private func formatPackagePrice(_ amountMinor: Int, currency: String) -> String {
        let code = currency.uppercased()
        let zeroDecimalCurrencies: Set<String> = ["CLP", "JPY", "KRW", "VND"]
        let divisor = zeroDecimalCurrencies.contains(code) ? 1.0 : 100.0
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = code
        formatter.locale = Locale.current
        formatter.minimumFractionDigits = zeroDecimalCurrencies.contains(code) ? 0 : 2
        formatter.maximumFractionDigits = zeroDecimalCurrencies.contains(code) ? 0 : 2
        return formatter.string(from: NSNumber(value: Double(amountMinor) / divisor)) ?? "\(Double(amountMinor) / divisor) \(code)"
    }

    private func cancelPaymentIntent(_ paymentIntentId: String) {
        guard !paymentIntentId.isEmpty,
              let token = Helper.getToken(),
              let url = URL(string: IZURL.secureBaseWebServiceUrl + "/api/Presupuesto/CancelPayment") else { return }
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: ["paymentIntentId": paymentIntentId],
                     encoding: JSONEncoding.default,
                     headers: ["Authorization": token, "Content-Type": ContentType.json])
    }

    /// Creates a non-charging, server-priced PaymentIntent before the customer
    /// pays, so the exact country/package amount is visible on the payment step.
    private func preparePaymentIntentForDisplay() {
        guard step == 3, pendingPaymentIntentId.isEmpty, let chosen = package else { return }
        let companyEmail = payment.emailCompany.trimmingCharacters(in: .whitespacesAndNewlines)
        let clientEmail = payment.emailClient.trimmingCharacters(in: .whitespacesAndNewlines)
        guard companyEmail.contains("@"), clientEmail.contains("@") else { return }
        if let prepared = preparedPayment,
           prepared.package == chosen,
           prepared.companyEmail == companyEmail,
           prepared.clientEmail == clientEmail { return }
        if isPreparingPrice { return }

        let oldId = preparedPayment?.paymentIntentId
        preparedPayment = nil
        isPreparingPrice = true
        rebuild()
        if let oldId = oldId { cancelPaymentIntent(oldId) }
        guard let token = Helper.getToken(),
              let url = IZURL.presupuestoCreatePaymentIntentEndpoint else {
            isPreparingPrice = false
            rebuild()
            toast(Constants.defaultErrorMessage)
            return
        }
        let headers = ["Authorization": token, "Content-Type": ContentType.json]
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: documentParams(chosen: chosen),
                     encoding: JSONEncoding.default, headers: headers)
            .responseJSON { [weak self] response in
                guard let self = self else { return }
                self.isPreparingPrice = false
                let statusCode = response.response?.statusCode ?? 0
                if statusCode == 401 {
                    Helper.removeTokenInfo()
                    self.rebuild()
                    self.toast(Constants.defaultErrorMessage)
                    return
                }
                let json = response.result.value.map { JSON($0) } ?? JSON.null
                let clientSecret = json["clientSecret"].string
                    ?? json["paymentIntentClientSecret"].string ?? ""
                let paymentIntentId = json["paymentIntentId"].string
                    ?? json["id"].string
                    ?? clientSecret.components(separatedBy: "_secret_").first ?? ""
                let amountMinor = json["amountMinor"].int ?? json["amountCents"].int
                let currency = (json["currency"].string ?? "").uppercased()
                let serverKey = (json["publishableKey"].string ?? "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                let publishableKey = !serverKey.isEmpty ? serverKey : Constants.stripePublishableKey
                let customerId = json["customer"]["id"].string
                    ?? json["customer"].string
                    ?? json["customerId"].string
                    ?? json["stripeCustomerId"].string ?? ""
                let ephemeralKeySecret = json["customer"]["ephemeralKeySecret"].string
                    ?? json["ephemeralKeySecret"].string
                    ?? json["ephemeralKey"].string
                    ?? json["customerEphemeralKeySecret"].string ?? ""
                guard response.result.isSuccess, (200...299).contains(statusCode),
                      !clientSecret.isEmpty, !paymentIntentId.isEmpty,
                      let amountMinor = amountMinor, !currency.isEmpty else {
                    let message = json["message"].string ?? json["Message"].string
                        ?? DK.tr("No se pudo calcular el precio. Inténtalo de nuevo.", "Could not calculate the price. Try again.")
                    self.rebuild()
                    self.toast(message)
                    return
                }
                let stillCurrent = self.step == 3 && self.package == chosen &&
                    self.payment.emailCompany.trimmingCharacters(in: .whitespacesAndNewlines) == companyEmail &&
                    self.payment.emailClient.trimmingCharacters(in: .whitespacesAndNewlines) == clientEmail
                guard stillCurrent else {
                    self.cancelPaymentIntent(paymentIntentId)
                    self.rebuild()
                    return
                }
                self.preparedPayment = PresupuestoPreparedPayment(
                    package: chosen,
                    paymentIntentId: paymentIntentId,
                    clientSecret: clientSecret,
                    customerId: customerId,
                    ephemeralKeySecret: ephemeralKeySecret,
                    publishableKey: publishableKey,
                    amountMinor: amountMinor,
                    currency: currency,
                    companyEmail: companyEmail,
                    clientEmail: clientEmail
                )
                self.rebuild()
            }
    }

    private func pay() {
        view.endEditing(true)
        let companyEmail = payment.emailCompany.trimmingCharacters(in: .whitespacesAndNewlines)
        let clientEmail = payment.emailClient.trimmingCharacters(in: .whitespacesAndNewlines)
        if !companyEmail.contains("@") {
            return toast(DK.tr("Ingresa el e-mail de la empresa", "Enter a valid company email"))
        }
        if !clientEmail.contains("@") {
            return toast(DK.tr("Ingresa el e-mail del cliente", "Enter a valid customer email"))
        }
        let chosen = package ?? .inicio
        // Stripe already took the money but backend confirmation failed:
        // re-confirm only, never create a second charge.
        if !pendingPaymentIntentId.isEmpty {
            isPaying = true
            rebuild()
            confirmPayment(paymentIntentId: pendingPaymentIntentId, chosen: chosen)
            return
        }
        guard let prepared = preparedPayment,
              prepared.package == chosen,
              prepared.companyEmail == companyEmail,
              prepared.clientEmail == clientEmail else {
            preparePaymentIntentForDisplay()
            toast(DK.tr("El precio se está actualizando. Revísalo y vuelve a tocar Pagar.",
                        "The server price is being refreshed. Review it, then tap Pay again."))
            return
        }
        confirmedPackagePrice = formatPackagePrice(prepared.amountMinor, currency: prepared.currency)
        if !prepared.publishableKey.isEmpty {
            StripeAPI.defaultPublishableKey = prepared.publishableKey
            STPAPIClient.shared.publishableKey = prepared.publishableKey
        }
        isPaying = true
        rebuild()
        presentStripeSheet(clientSecret: prepared.clientSecret,
                           paymentIntentId: prepared.paymentIntentId,
                           customerId: prepared.customerId,
                           ephemeralKeySecret: prepared.ephemeralKeySecret,
                           chosen: chosen)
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
                self.cancelPaymentIntent(paymentIntentId)
                self.preparedPayment = nil
                self.confirmedPackagePrice = ""
                self.isPaying = false
                self.rebuild()
                self.toast(DK.tr("Pago cancelado. No se realizó ningún cargo.", "Payment cancelled. You were not charged."))
            case .failed:
                self.cancelPaymentIntent(paymentIntentId)
                self.preparedPayment = nil
                self.confirmedPackagePrice = ""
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
                self.preparedPayment = nil
                self.transaction = json["transactionId"].string
                    ?? json["paymentIntentId"].string
                    ?? paymentIntentId
                self.go(to: 4)
                self.toast(DK.tr("Pago confirmado", "Payment confirmed"))
            }
    }

    private func finishPayingWithError(_ message: String) {
        isPaying = false
        rebuild()
        toast(message)
    }

    // MARK: Step 4 — send

    private func message(for channel: PresupuestoChannel, includePdf: Bool = true) -> String {
        let client = form.client.isEmpty ? "Mariana Lopez" : form.client
        if channel == .email {
            return "Hola \(client),\n\nTe envío tu Presupuesto + Garantía + Manual de Uso.\n\nEmpresa: \(form.company)\nOficio: \(trade)\nPaís: \(country.name)\nN° documento: \(form.docNumber)\nDirección: \(form.address)\nFecha de instalación: \(form.installDate)\nTotal: $\(Self.money(total))\n\n\(country.law)\n\nAdjunto: Presupuesto + Garantía + Manual de Uso (PDF).\n\nGracias,\n\(form.company)"
        }
        return "Hola \(client), te envío tu Presupuesto + Garantía + Manual de Uso. Total $\(Self.money(total)). Empresa: \(form.company) · \(trade) · \(country.name). N° \(form.docNumber). \(country.law). ¡Gracias!"
    }

    private func sendStep() -> [UIView] {
        let chosen = package ?? .inicio
        let pdfURL = ensureLocalPDF()
        let paid = DKCard([
            DK.hstack([DK.spacer(), DKIconTile(symbol: "checkmark", tint: PresupuestoData.emerald, background: DK.greenSoft, size: 52), DK.spacer()]),
            DK.label(DK.tr("Pago confirmado", "Payment confirmed"), size: 18, weight: .bold, alignment: .center),
            DK.label(DK.trf("Transacción: %1$@", "Transaction: %1$@", transaction), size: 12, color: DK.muted, alignment: .center),
            DK.label(DK.trf("Paquete %1$@ · %2$@", "Package %1$@ · %2$@", chosen.name, confirmedPackagePrice.isEmpty ? chosen.chargePrice : confirmedPackagePrice), size: 12, weight: .bold, color: DK.text, alignment: .center),
            DK.label(pdfURL == nil
                ? DK.tr("El pago está confirmado, pero no se pudo guardar el PDF. Inténtalo de nuevo.", "Payment is confirmed, but the PDF could not be saved. Try again.")
                : DK.tr("PDF generado y guardado en este dispositivo.", "PDF generated and saved on this device."),
                size: 12, color: DK.muted, alignment: .center)
        ], spacing: 8)

        var sendViews: [UIView] = [
            DK.label(DK.tr("Enviar documento", "Share document"), size: 16, weight: .bold),
            DK.label(DK.tr("La entrega se confirma en la aplicación que elijas.", "Delivery is confirmed in the app you choose."), size: 12, color: DK.muted)
        ]
        let open = DKButton(title: DK.tr("Abrir PDF", "Open PDF"), symbol: "doc.text", style: .outline)
        open.isEnabled = pdfURL != nil
        open.onTap = { [weak self] in self?.openLocalPDF() }
        let archive = DKButton(title: DK.tr("Todos los presupuestos guardados", "All saved quotes on this device"), symbol: "folder", style: .outline)
        archive.onTap = { [weak self] in self?.showLocalArchive() }
        sendViews.append(open)
        sendViews.append(archive)

        for channel in PresupuestoChannel.allCases {
            let button = DKButton(title: DK.trf("Enviar por %1$@", "Share via %1$@", channel.name),
                                  symbol: channel == .email ? "envelope" : "message",
                                  style: .soft(tint: DK.blue, background: DK.blueSoft))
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
            if let prepared = self.preparedPayment { self.cancelPaymentIntent(prepared.paymentIntentId) }
            self.preparedPayment = nil
            self.confirmedPackagePrice = ""
            self.currentPdfURL = nil
            self.payment = PresupuestoPaymentForm()
            self.go(to: 1)
        }
        return [paid, DKCard(sendViews, spacing: 10), restart]
    }

    private func ensureLocalPDF() -> URL? {
        if let url = currentPdfURL, FileManager.default.fileExists(atPath: url.path) { return url }
        do {
            let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            let directory = documents.appendingPathComponent("OffersQuotes", isDirectory: true)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let stamp = ISO8601DateFormatter().string(from: Date()).replacingOccurrences(of: ":", with: "-")
            let safeNumber = form.docNumber.replacingOccurrences(of: "[^A-Za-z0-9_-]", with: "_", options: .regularExpression)
            let url = directory.appendingPathComponent("quote_\(safeNumber)_\(stamp).pdf")
            let quotePage = [
                "Empresa: \(form.company)",
                "Identificación fiscal: \(form.taxId)",
                "Cliente: \(form.client)",
                "E-mail cliente: \(form.emailClient)",
                "WhatsApp: \(form.whatsapp)",
                "Dirección: \(form.address)",
                "Oficio: \(trade)",
                "País: \(country.name)",
                "Documento: \(form.docNumber)",
                "Fecha: \(form.date)",
                "Fecha de instalación: \(form.installDate)",
                "",
                "DETALLE DEL SERVICIO"
            ] + selected.map { "\($0.name) — $\(Self.money($0.price))" } + [
                "",
                "Mano de obra: $\(Self.money(Self.number(form.labor)))",
                "Materiales: $\(Self.money(Self.number(form.materials)))",
                "Descuento: $\(Self.money(Self.number(form.discount)))",
                "TOTAL: $\(Self.money(total))",
                "Forma de pago: \(form.paymentMethod)",
                "",
                "Normativa indicada para el país:",
                country.law
            ]
            let pages: [(String, [String])] = [
                ("PRESUPUESTO", quotePage),
                ("GARANTÍA DEL SERVICIO", [
                    "Proveedor: \(form.company)",
                    "Cliente: \(form.client)",
                    "Servicio: \(trade)",
                    "Documento: \(form.docNumber)",
                    "",
                    "Alcance cubierto",
                    "La garantía se refiere a los trabajos y materiales descritos en el presupuesto aceptado.",
                    "",
                    "Condiciones",
                    "El plazo, la cobertura y las exclusiones serán los acordados por escrito entre proveedor y cliente y los establecidos por la normativa aplicable.",
                    "",
                    "Conserva este documento y cualquier comprobante relacionado con el servicio.",
                    "",
                    "Marco normativo indicado:",
                    country.law
                ]),
                ("MANUAL DE USO Y MANTENIMIENTO", [
                    "Proveedor: \(form.company)",
                    "Cliente: \(form.client)",
                    "Servicio: \(trade)",
                    "Dirección: \(form.address)",
                    "",
                    "Recomendaciones generales",
                    "• Sigue las instrucciones del fabricante de los equipos y materiales instalados.",
                    "• No manipules instalaciones eléctricas, de gas o equipos técnicos si no estás cualificado.",
                    "• Conserva facturas, garantías y registros de mantenimiento.",
                    "• Solicita una revisión profesional si detectas fugas, olores, calentamiento o funcionamiento anómalo.",
                    "• Respeta los intervalos de mantenimiento indicados por el fabricante.",
                    "",
                    "Para consultas sobre el trabajo, contacta con el proveedor: \(form.company).",
                    "Paquete: \(package?.name ?? "INICIO")",
                    "Transacción: \(transaction)"
                ])
            ]
            let bounds = CGRect(x: 0, y: 0, width: 612, height: 792)
            let renderer = UIGraphicsPDFRenderer(bounds: bounds)
            let data = renderer.pdfData { context in
                for (index, page) in pages.enumerated() {
                    context.beginPage()
                    UIColor.white.setFill()
                    context.cgContext.fill(bounds)
                    PresupuestoData.deepBlue.setFill()
                    context.cgContext.fill(CGRect(x: 0, y: 0, width: bounds.width, height: 88))
                    let headerAttributes: [NSAttributedString.Key: Any] = [
                        .font: UIFont.boldSystemFont(ofSize: 17),
                        .foregroundColor: UIColor.white
                    ]
                    ("ServiceApp · OFFERS & QUOTES" as NSString).draw(at: CGPoint(x: 48, y: 20), withAttributes: headerAttributes)
                    (page.0 as NSString).draw(at: CGPoint(x: 48, y: 52), withAttributes: [
                        .font: UIFont.boldSystemFont(ofSize: 14), .foregroundColor: UIColor.white
                    ])
                    var y: CGFloat = 112
                    for paragraph in page.1 {
                        if paragraph.isEmpty { y += 7; continue }
                        let attributes: [NSAttributedString.Key: Any] = [
                            .font: UIFont.systemFont(ofSize: 10.5),
                            .foregroundColor: UIColor.darkText
                        ]
                        let rect = (paragraph as NSString).boundingRect(
                            with: CGSize(width: 516, height: CGFloat.greatestFiniteMagnitude),
                            options: [.usesLineFragmentOrigin, .usesFontLeading],
                            attributes: attributes, context: nil
                        )
                        if y + rect.height > 750 { break }
                        (paragraph as NSString).draw(in: CGRect(x: 48, y: y, width: 516, height: rect.height), withAttributes: attributes)
                        y += rect.height + 7
                    }
                    UIColor.lightGray.setStroke()
                    context.cgContext.move(to: CGPoint(x: 48, y: 766))
                    context.cgContext.addLine(to: CGPoint(x: 564, y: 766))
                    context.cgContext.strokePath()
                    ("Transacción: \(transaction)" as NSString).draw(at: CGPoint(x: 48, y: 774), withAttributes: [
                        .font: UIFont.systemFont(ofSize: 8), .foregroundColor: UIColor.gray
                    ])
                    ("Página \(index + 1)" as NSString).draw(at: CGPoint(x: 510, y: 774), withAttributes: [
                        .font: UIFont.systemFont(ofSize: 8), .foregroundColor: UIColor.gray
                    ])
                }
            }
            try data.write(to: url, options: Data.WritingOptions.atomic)
            currentPdfURL = url
            return url
        } catch {
            toast(DK.tr("No se pudo guardar el PDF. Inténtalo de nuevo.", "Could not save the PDF. Try again."))
            return nil
        }
    }

    private func showLocalArchive() {
        let directory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("OffersQuotes", isDirectory: true)
        let urls = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.contentModificationDateKey], options: [.skipsHiddenFiles]))?
            .filter { $0.pathExtension.lowercased() == "pdf" }
            .sorted { ($0.lastPathComponent) > ($1.lastPathComponent) } ?? []
        guard !urls.isEmpty else {
            toast(DK.tr("Todavía no hay presupuestos guardados en este dispositivo.", "No quotes have been saved on this device yet."))
            return
        }
        let alert = UIAlertController(title: DK.tr("Presupuestos guardados", "Saved quotes on this device"), message: nil, preferredStyle: .actionSheet)
        for url in urls.prefix(12) {
            alert.addAction(UIAlertAction(title: url.deletingPathExtension().lastPathComponent, style: .default) { [weak self] _ in
                self?.presentLocalPDF(url)
            })
        }
        alert.addAction(UIAlertAction(title: DK.tr("Cancelar", "Cancel"), style: .cancel))
        if let popover = alert.popoverPresentationController {
            popover.sourceView = scrollView
            popover.sourceRect = CGRect(x: scrollView.bounds.midX, y: scrollView.bounds.midY, width: 1, height: 1)
        }
        present(alert, animated: true)
    }

    private func openLocalPDF() {
        guard let url = ensureLocalPDF() else { return }
        presentLocalPDF(url)
    }

    private func presentLocalPDF(_ url: URL) {
        let controller = UIDocumentInteractionController(url: url)
        controller.delegate = self
        documentInteractionController = controller
        if !controller.presentPreview(animated: true) {
            controller.presentOptionsMenu(from: view.bounds, in: view, animated: true)
        }
    }

    private func share(_ channel: PresupuestoChannel, from source: UIView) {
        let subject = DK.tr("Presupuesto + Garantía + Manual de Uso.", "Quote + Warranty + User Guide.")
        let pdf = channel == .sms ? nil : ensureLocalPDF()
        let textItem = PresupuestoShareItem(item: message(for: channel, includePdf: pdf != nil), subject: subject, typeIdentifier: "public.plain-text")
        var activityItems: [Any] = [textItem]
        if let pdf = pdf {
            activityItems.insert(PresupuestoShareItem(item: pdf, subject: subject, typeIdentifier: "com.adobe.pdf"), at: 0)
        }
        let activity = UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
        activity.popoverPresentationController?.sourceView = source
        activity.popoverPresentationController?.sourceRect = source.bounds
        activity.completionWithItemsHandler = { [weak self] _, completed, _, _ in
            guard let self = self, completed else { return }
            self.toast(DK.tr("Acción de compartir completada. Confirma la entrega en la otra aplicación.",
                             "Share action completed. Confirm delivery in the receiving app."))
        }
        present(activity, animated: true)
    }
}

extension PresupuestoViewController: UIDocumentInteractionControllerDelegate {}
