//
//  PromoteCoordinator.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android 1.4.50 4-Step Promote Service Wizard + 5th Cancel Dialog)
//
//  - Uses extracted stateless, state-hoisted `TopBar` and `ProductCard` components
//  - Docked sticky bottom CTA footer on every step (Step 1 "Przejdź do kroku 2" always visible on screen without scrolling)
//  - Responsive proportions across all iPhone sizes (SE -> 16 -> Pro Max)
//  - Exact Android 1.4.50 Promotion Minimum Recipients & Payment Policy (DEPLOYMENT_PROMOTION_MINIMUM):
//      * Minimum 10 recipients everywhere (including fee-waived)
//      * Paid promotions enforce max(10, serverMinRecipients, ceil(minimumTotalAmountMinor / unitAmountMinor))
//      * Fallback 5x floors when backend omits minimumTotalAmountMinor: EUR/USD/CAD/GBP=250, PLN=1000, MXN=5000 (BRL uses server value)
//      * Ineligible audience (< effectiveMinRecipients) blocks progression and offers one-tap "Zmień obszar usług"
//  - Exact Android 1.4.50 Promotion + Stripe API contract:
//      GET  /api/Payment/promotion-policy
//      GET  /api/Payment/promotion-audience
//      POST /api/Payment/promotion-quote      {"recipientCount": Int}
//      POST /api/Payment/promotion-checkout   {serviceId, recipientCount, expectedTotalAmountMinor, expectedCurrency, expectedPriceId, expectedPaymentRequired, idempotencyKey}
//      POST /api/Payment/promotion-campaign/{id}/verify
//      POST /api/Payment/promotion-campaign/{id}/cancel
//      * Automatic HTTP 409 quote-conflict refresh + new idempotency key
//

import UIKit
import MapKit
import CoreLocation
import Alamofire
import SwiftyJSON
import StripePaymentSheet

class PromoteCoordinator {

    static func launchPromoteFlow(from viewController: UIViewController) {
        let wizardVC = AndroidPromoteWizardViewController()
        wizardVC.modalPresentationStyle = .fullScreen
        wizardVC.modalPresentationCapturesStatusBarAppearance = true
        viewController.present(wizardVC, animated: true)
    }

    static func launchDynamicMap(from viewController: UIViewController) {
        let mapVC = DynamicMapViewController()
        let nav = UINavigationController(rootViewController: mapVC)
        nav.modalPresentationStyle = .fullScreen
        nav.modalPresentationCapturesStatusBarAppearance = true
        viewController.present(nav, animated: true)
    }
}

// MARK: - 1:1 Android 1.4.50 4-Step Promote Service Wizard (Responsive + Sticky Bottom Footer)

final class AndroidPromoteWizardViewController: UIViewController, MKMapViewDelegate {

    private enum WizardStep: Int {
        case chooseService = 1
        case potentialCustomers = 2
        case targetAudience = 3
        case paymentCheckout = 4

        var headerTitle: String {
            switch self {
            case .chooseService: return NSLocalizedString("Wybierz usługę", comment: "")
            case .potentialCustomers: return NSLocalizedString("Potencjalni klienci", comment: "")
            case .targetAudience: return NSLocalizedString("Grupa docelowa", comment: "")
            case .paymentCheckout: return NSLocalizedString("Płatność", comment: "")
            }
        }

        var stepCaption: String {
            switch self {
            case .chooseService: return NSLocalizedString("Krok 1 z 4: Wybierz usługę", comment: "")
            case .potentialCustomers: return NSLocalizedString("Krok 2 z 4: Zasięg i obszar", comment: "")
            case .targetAudience: return NSLocalizedString("Krok 3 z 4: Grupa docelowa", comment: "")
            case .paymentCheckout: return NSLocalizedString("Krok 4 z 4: Płatność", comment: "")
            }
        }

        var percentText: String { "\(rawValue * 25)%" }
        var progress: Float { Float(rawValue) * 0.25 }
    }

    // Exact Android 1.4.50 Promotion Palette
    private let promoBlue = UIColor(red: 22/255.0, green: 65/255.0, blue: 148/255.0, alpha: 1.0)         // #164194
    private let promoProgressCyan = UIColor(red: 89/255.0, green: 201/255.0, blue: 247/255.0, alpha: 1.0) // #59C9F7
    private let promoActionStart = UIColor(red: 63/255.0, green: 156/255.0, blue: 255/255.0, alpha: 1.0)  // #3F9CFF
    private let promoActionEnd = UIColor(red: 102/255.0, green: 200/255.0, blue: 250/255.0, alpha: 1.0)   // #66C8FA
    private let promoPillBg = UIColor(red: 224/255.0, green: 242/255.0, blue: 254/255.0, alpha: 1.0)      // #E0F2FE
    private let promoWarnBg = UIColor(red: 254/255.0, green: 243/255.0, blue: 199/255.0, alpha: 1.0)      // #FEF3C7
    private let promoWarnText = UIColor(red: 146/255.0, green: 64/255.0, blue: 14/255.0, alpha: 1.0)       // #92400E
    private let promoBg = UIColor(red: 248/255.0, green: 250/255.0, blue: 252/255.0, alpha: 1.0)          // #F8FAFC
    private let promoMapCardBg = UIColor(red: 241/255.0, green: 245/255.0, blue: 249/255.0, alpha: 1.0)   // #F1F5F9
    private let promoBorder = UIColor(red: 226/255.0, green: 232/255.0, blue: 240/255.0, alpha: 1.0)      // #E2E8F0
    private let promoCancelBorder = UIColor(red: 203/255.0, green: 213/255.0, blue: 225/255.0, alpha: 1.0)// #CBD5E1
    private let promoCaptionGray = UIColor(red: 148/255.0, green: 163/255.0, blue: 184/255.0, alpha: 1.0) // #94A3B8
    private let promoSubtext = UIColor(red: 100/255.0, green: 116/255.0, blue: 139/255.0, alpha: 1.0)     // #64748B
    private let promoBadgeText = UIColor(red: 71/255.0, green: 85/255.0, blue: 105/255.0, alpha: 1.0)     // #475569
    private let promoHeaderIcon = UIColor(red: 30/255.0, green: 41/255.0, blue: 59/255.0, alpha: 1.0)      // #1E293B
    private let promoDark = UIColor(red: 15/255.0, green: 23/255.0, blue: 42/255.0, alpha: 1.0)           // #0F172A
    private let promoSslGreen = UIColor(red: 22/255.0, green: 163/255.0, blue: 74/255.0, alpha: 1.0)      // #16A34A

    // Hoisted Wizard State (Single Source of Truth)
    private var currentStep: WizardStep = .chooseService
    private var user: User?
    private var distanceAreas: [(id: String, name: String, km: Double)] = []
    private var serviceOptions: [(id: String, name: String)] = []
    private var selectedAreaIndex: Int = 0
    private var selectedServiceIndex: Int = 0
    private var potentialCustomerCount: Int = 0
    private var audienceRadiusKm: Double?
    private var audienceAreaLabel: String?
    private var hasLoadedAudience: Bool = false
    private var isLoadingAudience: Bool = false
    private var audienceError: String?
    private var selectedTargetCount: Int = Constants.PromoteMinCustomers

    // Exact Android 1.4.50 PromotionPolicy + PromotionQuote state
    private var policyMinRecipients: Int = Constants.PromoteMinCustomers
    private var quoteMinRecipients: Int = Constants.PromoteMinCustomers
    private var quoteMinimumTotalAmountMinor: Int64 = 0
    private var quoteUnitAmountMinor: Int64 = 0
    private var quoteTotalAmountMinor: Int64 = 0
    private var quoteCurrencyDecimals: Int = 2
    private var quotePrice: Double = 0.0
    private var quoteCurrency: String = "EUR"
    private var quoteCurrencyRaw: String = "eur"
    private var quotePriceId: String = ""
    private var quotePaymentRequired: Bool = true
    private var quotePaymentAvailable: Bool = true
    private var hasValidServerQuote: Bool = false
    private var quoteError: String?
    private var isLoadingQuote: Bool = false
    private var checkoutIdempotencyKey: String = UUID().uuidString
    private var pendingCampaignId: String?
    private var isPaymentCompleted: Bool = false
    private let pendingCampaignDefaultsKey = "sa_pending_promo_campaign_id_v1"
    private var activePaymentSheet: PaymentSheet?
    private var quoteDebounceWorkItem: DispatchWorkItem?
    private var providerCoordinate = CLLocationCoordinate2D(latitude: 52.2297, longitude: 21.0122)

    // Responsive Layout Constraints
    private var lastMetrics: ResponsiveMetrics?
    private var mapHeightConstraint: NSLayoutConstraint?
    private var contentLeadingConstraint: NSLayoutConstraint?
    private var contentTrailingConstraint: NSLayoutConstraint?
    private var footerLeadingConstraint: NSLayoutConstraint?
    private var footerTrailingConstraint: NSLayoutConstraint?
    private var primaryButtonHeightConstraints: [NSLayoutConstraint] = []

    // Extracted Stateless TopBar
    private var topBar: TopBar!

    // Persistent Scroll + Map Card + Step Container + Sticky Docked Bottom Footer
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private let mapCard = UIView()
    private let mapView = MKMapView()
    private let mapAreaPillButton = UIButton(type: .system)
    private let stepContainerView = UIView()
    private let bottomFooterView = UIView()
    private let bottomFooterStack = UIStackView()

    // Step 1 Views
    private let step1Card = UIView()
    private let servicesListStack = UIStackView()
    private let step1FooterContainer = UIStackView()
    private let step1NextButton = PromoteGradientButton(type: .system)

    // Step 2 Views
    private let step2Card = UIView()
    private let step2CountLabel = UILabel()
    private let step2StatusPill = UILabel()
    private let step2RetryButton = UIButton(type: .system)
    private let step2RangeValueLabel = UILabel()
    private let step2DensityValueLabel = UILabel()
    private let step2FooterContainer = UIStackView()
    private let step2ChangeAreaButton = UIButton(type: .system)
    private let step2NextButton = PromoteGradientButton(type: .system)

    // Step 3 Views
    private let step3Card = UIView()
    private let step3CountLabel = UILabel()
    private let step3QuotePill = UILabel()
    private let step3MinInfoPill = UILabel()
    private let step3IneligibleAreaButton = UIButton(type: .system)
    private let step3Slider = UISlider()
    private let step3MinLabel = UILabel()
    private let step3MaxLabel = UILabel()
    private let step3FooterContainer = UIStackView()
    private let step3BackButton = UIButton(type: .system)
    private let step3NextButton = PromoteGradientButton(type: .system)

    // Step 4 Views
    private let step4Card = UIView()
    private let step4PriceLabel = UILabel()
    private var step4SummaryCard: ProductCard!
    private let step4WarningPill = UILabel()
    private let step4RetryQuoteButton = UIButton(type: .system)
    private let step4CancelUnpaidButton = UIButton(type: .system)
    private let step4CurrencyFooterLabel = UILabel()
    private let step4FooterContainer = UIStackView()
    private let step4PayButton = PromoteGradientButton(type: .system)
    private let step4BackButton = UIButton(type: .system)
    private let step4CancelButton = UIButton(type: .system)

    override var preferredStatusBarStyle: UIStatusBarStyle { .darkContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = promoBg

        loadCachedUser()
        setupTopBar()
        setupBottomFooter()
        setupScrollAndMapCard()
        buildStep1Card()
        buildStep2Card()
        buildStep3Card()
        buildStep4Card()

        renderStep(.chooseService, animated: false)
        loadInitialData()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if (isBeingDismissed || isMovingFromParent) && !isPaymentCompleted {
            cancelPendingCampaign(showLoader: false)
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let m = ResponsiveMetrics.forView(view)
        guard m != lastMetrics else { return }
        lastMetrics = m
        applyResponsiveMetrics(m)
    }

    private func wizardMapHeight(for m: ResponsiveMetrics) -> CGFloat {
        // Compact responsive map height (~16.5% of screen height) so Step 1..4 cards + sticky CTA always fit cleanly
        return min(max((m.viewportSize.height * 0.165).rounded(), 116), 152)
    }

    private func applyResponsiveMetrics(_ m: ResponsiveMetrics) {
        topBar.render(state: makeTopBarState(step: currentStep, metrics: m), animated: false)

        mapHeightConstraint?.constant = wizardMapHeight(for: m)
        contentLeadingConstraint?.constant = m.horizontalMargin
        contentTrailingConstraint?.constant = -m.horizontalMargin
        footerLeadingConstraint?.constant = m.horizontalMargin
        footerTrailingConstraint?.constant = -m.horizontalMargin
        contentStack.spacing = max(10, m.sectionSpacing - 2)

        mapCard.layer.cornerRadius = m.wizardCardCornerRadius
        mapView.layer.cornerRadius = max(1, m.wizardCardCornerRadius - 1)

        for card in [step1Card, step2Card, step3Card, step4Card] {
            card.layer.cornerRadius = m.wizardCardCornerRadius
        }
        let targetBtnH = min(max(m.secondaryButtonHeight, 44), 50)
        for hc in primaryButtonHeightConstraints {
            hc.constant = targetBtnH
        }

        step2CountLabel.font = ServiceTheme.boldFont(m.fontSize(30))
        step3CountLabel.font = ServiceTheme.boldFont(m.fontSize(30))
        step4PriceLabel.font = ServiceTheme.boldFont(m.fontSize(28))

        rebuildServiceOptionCards()
        updateUIStateForCurrentStep()
    }

    // MARK: - Android Promotion Minimum Logic (Exact DEPLOYMENT_PROMOTION_MINIMUM.txt parity)

    private var fallbackMinimumTotalMinor: Int64 {
        switch quoteCurrency.uppercased() {
        case "EUR", "USD", "CAD", "GBP":
            return 250   // 5x floor (€2.50 / $2.50 / £2.50)
        case "PLN":
            return 1000  // 10.00 PLN
        case "MXN":
            return 5000  // 50.00 MXN
        default:
            // BRL and other currencies must rely on server minimumTotalAmountMinor (never guess R$2.50)
            return 0
        }
    }

    private var effectiveMinimumTotalAmountMinor: Int64 {
        if quoteMinimumTotalAmountMinor > 0 {
            return quoteMinimumTotalAmountMinor
        }
        return fallbackMinimumTotalMinor
    }

    private var effectiveMinRecipients: Int {
        var minCount = max(Constants.PromoteMinCustomers, max(policyMinRecipients, quoteMinRecipients))
        if quotePaymentRequired {
            let minTotal = effectiveMinimumTotalAmountMinor
            var unitMinor = quoteUnitAmountMinor
            if unitMinor <= 0, hasValidServerQuote, quoteTotalAmountMinor > 0, selectedTargetCount > 0 {
                unitMinor = max(1, Int64((Double(quoteTotalAmountMinor) / Double(selectedTargetCount)).rounded()))
            }
            if minTotal > 0 && unitMinor > 0 {
                let paymentMin = Int(ceil(Double(minTotal) / Double(unitMinor)))
                minCount = max(minCount, paymentMin)
            }
        }
        return max(Constants.PromoteMinCustomers, minCount)
    }

    private var isAudienceEligible: Bool {
        return potentialCustomerCount >= effectiveMinRecipients
    }

    private func formattedMinorAmount(_ minor: Int64, currency: String, decimals: Int) -> String {
        let divisor = pow(10.0, Double(max(0, decimals)))
        return formatPrice(Double(minor) / divisor, currency: currency)
    }

    // MARK: - Extracted Stateless TopBar

    private func makeTopBarState(step: WizardStep, metrics: ResponsiveMetrics) -> TopBar.State {
        TopBar.State(
            title: step.headerTitle,
            showsBackButton: true,
            trailing: .accentBadge(
                symbolName: "megaphone.fill",
                backgroundColor: promoPillBg,
                iconTint: promoBlue,
                cornerRadius: 12
            ),
            stepProgress: TopBar.StepProgress(
                caption: step.stepCaption,
                percentText: step.percentText,
                progress: step.progress,
                accentColor: promoBlue,
                fillColor: promoProgressCyan,
                captionColor: promoBlue,
                trackColor: promoBorder
            ),
            backgroundColor: promoBg,
            titleColor: promoDark,
            accentColor: promoBlue,
            borderColor: promoBorder,
            backButtonBackgroundColor: promoPillBg,
            backButtonIconTint: promoHeaderIcon,
            backButtonCornerRadius: 12,
            metrics: metrics
        )
    }

    private func setupTopBar() {
        let m = ResponsiveMetrics.forView(view)
        topBar = TopBar(
            state: makeTopBarState(step: currentStep, metrics: m),
            actions: TopBar.Actions(
                onBack: { [weak self] in self?.topBackTapped() }
            )
        )
        view.addSubview(topBar)

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
    }

    // MARK: - Sticky Docked Bottom Footer (Always Visible on Screen Without Scrolling)

    private func setupBottomFooter() {
        let m = ResponsiveMetrics.forView(view)
        bottomFooterView.backgroundColor = .white
        bottomFooterView.layer.shadowColor = UIColor.black.cgColor
        bottomFooterView.layer.shadowOpacity = 0.07
        bottomFooterView.layer.shadowRadius = 8
        bottomFooterView.layer.shadowOffset = CGSize(width: 0, height: -2)
        bottomFooterView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(bottomFooterView)

        let topLine = UIView()
        topLine.backgroundColor = promoBorder
        topLine.translatesAutoresizingMaskIntoConstraints = false
        bottomFooterView.addSubview(topLine)

        bottomFooterStack.axis = .vertical
        bottomFooterStack.alignment = .fill
        bottomFooterStack.spacing = 8
        bottomFooterStack.translatesAutoresizingMaskIntoConstraints = false
        bottomFooterView.addSubview(bottomFooterStack)

        let fLead = bottomFooterStack.leadingAnchor.constraint(equalTo: bottomFooterView.leadingAnchor, constant: m.horizontalMargin)
        let fTrail = bottomFooterStack.trailingAnchor.constraint(equalTo: bottomFooterView.trailingAnchor, constant: -m.horizontalMargin)
        footerLeadingConstraint = fLead
        footerTrailingConstraint = fTrail

        NSLayoutConstraint.activate([
            bottomFooterView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bottomFooterView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bottomFooterView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            topLine.topAnchor.constraint(equalTo: bottomFooterView.topAnchor),
            topLine.leadingAnchor.constraint(equalTo: bottomFooterView.leadingAnchor),
            topLine.trailingAnchor.constraint(equalTo: bottomFooterView.trailingAnchor),
            topLine.heightAnchor.constraint(equalToConstant: 1),

            bottomFooterStack.topAnchor.constraint(equalTo: bottomFooterView.topAnchor, constant: 10),
            fLead,
            fTrail,
            bottomFooterStack.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -10)
        ])
    }

    // MARK: - Scroll Container + Responsive Map Card with Floating Area Pill

    private func setupScrollAndMapCard() {
        let m = ResponsiveMetrics.forView(view)

        scrollView.showsVerticalScrollIndicator = false
        scrollView.alwaysBounceVertical = true
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        contentStack.axis = .vertical
        contentStack.alignment = .fill
        contentStack.spacing = max(10, m.sectionSpacing - 2)
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)

        mapCard.backgroundColor = promoMapCardBg
        mapCard.layer.cornerRadius = m.wizardCardCornerRadius
        mapCard.layer.borderWidth = 1
        mapCard.layer.borderColor = promoBorder.cgColor
        mapCard.layer.shadowColor = UIColor.black.cgColor
        mapCard.layer.shadowOpacity = 0.06
        mapCard.layer.shadowRadius = 10
        mapCard.layer.shadowOffset = CGSize(width: 0, height: 3)
        mapCard.translatesAutoresizingMaskIntoConstraints = false

        mapView.delegate = self
        mapView.layer.cornerRadius = m.wizardCardCornerRadius - 1
        mapView.clipsToBounds = true
        mapView.isRotateEnabled = false
        mapView.translatesAutoresizingMaskIntoConstraints = false
        mapCard.addSubview(mapView)

        mapAreaPillButton.backgroundColor = .white
        mapAreaPillButton.layer.cornerRadius = 15
        mapAreaPillButton.layer.borderWidth = 1
        mapAreaPillButton.layer.borderColor = promoBorder.cgColor
        mapAreaPillButton.layer.shadowColor = UIColor.black.cgColor
        mapAreaPillButton.layer.shadowOpacity = 0.12
        mapAreaPillButton.layer.shadowRadius = 6
        mapAreaPillButton.layer.shadowOffset = CGSize(width: 0, height: 2)
        mapAreaPillButton.setTitleColor(promoHeaderIcon, for: .normal)
        mapAreaPillButton.titleLabel?.font = ServiceTheme.semiBoldFont(m.fontSize(12))
        mapAreaPillButton.contentEdgeInsets = UIEdgeInsets(top: 5, left: 11, bottom: 5, right: 11)
        mapAreaPillButton.addTarget(self, action: #selector(openServiceAreaDialog), for: .touchUpInside)
        mapAreaPillButton.translatesAutoresizingMaskIntoConstraints = false
        mapCard.addSubview(mapAreaPillButton)

        let mapHeight = mapCard.heightAnchor.constraint(equalToConstant: wizardMapHeight(for: m))
        let leading = contentStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: m.horizontalMargin)
        let trailing = contentStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -m.horizontalMargin)
        mapHeightConstraint = mapHeight
        contentLeadingConstraint = leading
        contentTrailingConstraint = trailing

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 6),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: bottomFooterView.topAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 4),
            leading,
            trailing,
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -14),

            mapHeight,
            mapView.topAnchor.constraint(equalTo: mapCard.topAnchor, constant: 1),
            mapView.leadingAnchor.constraint(equalTo: mapCard.leadingAnchor, constant: 1),
            mapView.trailingAnchor.constraint(equalTo: mapCard.trailingAnchor, constant: -1),
            mapView.bottomAnchor.constraint(equalTo: mapCard.bottomAnchor, constant: -1),

            mapAreaPillButton.leadingAnchor.constraint(equalTo: mapCard.leadingAnchor, constant: 10),
            mapAreaPillButton.bottomAnchor.constraint(equalTo: mapCard.bottomAnchor, constant: -10),
            mapAreaPillButton.heightAnchor.constraint(equalToConstant: 30)
        ])

        contentStack.addArrangedSubview(mapCard)

        stepContainerView.translatesAutoresizingMaskIntoConstraints = false
        contentStack.addArrangedSubview(stepContainerView)
    }

    // MARK: - Step 1: Choose Service (Sticky "Przejdź do Kroku 2" always visible on screen!)

    private func buildStep1Card() {
        let m = ResponsiveMetrics.forView(view)
        styleWizardCard(step1Card)
        let stack = makeCardInnerStack(in: step1Card, spacing: 10)

        let badge = UIView()
        badge.backgroundColor = promoPillBg
        badge.layer.cornerRadius = 11
        badge.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            badge.widthAnchor.constraint(equalToConstant: 40),
            badge.heightAnchor.constraint(equalToConstant: 40)
        ])

        let icon = UIImageView(image: UIImage(systemName: "wrench.and.screwdriver.fill"))
        icon.tintColor = promoBlue
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false
        badge.addSubview(icon)
        NSLayoutConstraint.activate([
            icon.centerXAnchor.constraint(equalTo: badge.centerXAnchor),
            icon.centerYAnchor.constraint(equalTo: badge.centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: 20),
            icon.heightAnchor.constraint(equalToConstant: 20)
        ])

        let titleLbl = UILabel()
        titleLbl.text = NSLocalizedString("Wybierz usługę", comment: "")
        titleLbl.font = ServiceTheme.boldFont(m.fontSize(16))
        titleLbl.textColor = promoDark

        let subtitleLbl = UILabel()
        subtitleLbl.text = NSLocalizedString("Wybierz rodzaj usługi, którą chcesz dzisiaj promować", comment: "")
        subtitleLbl.font = ServiceTheme.regularFont(m.fontSize(12))
        subtitleLbl.textColor = promoSubtext
        subtitleLbl.numberOfLines = 0

        let textCol = UIStackView(arrangedSubviews: [titleLbl, subtitleLbl])
        textCol.axis = .vertical
        textCol.spacing = 2

        let headRow = UIStackView(arrangedSubviews: [badge, textCol])
        headRow.axis = .horizontal
        headRow.alignment = .center
        headRow.spacing = 10
        stack.addArrangedSubview(headRow)

        servicesListStack.axis = .vertical
        servicesListStack.spacing = 8
        stack.addArrangedSubview(servicesListStack)

        // Sticky Footer for Step 1 (immediately visible without scrolling!)
        step1FooterContainer.axis = .vertical
        step1FooterContainer.spacing = 8
        stylePrimaryButton(step1NextButton, title: NSLocalizedString("Przejdź do Kroku 2  →", comment: ""))
        step1NextButton.addTarget(self, action: #selector(goToStep2), for: .touchUpInside)
        step1FooterContainer.addArrangedSubview(step1NextButton)
    }

    private func rebuildServiceOptionCards() {
        let m = ResponsiveMetrics.forView(view)
        servicesListStack.arrangedSubviews.forEach { $0.removeFromSuperview() }

        if serviceOptions.isEmpty {
            let emptyLbl = UILabel()
            emptyLbl.text = NSLocalizedString("Brak przypisanych usług w profilu. Dodaj usługi w zakładce Profil, aby uruchomić promocję.", comment: "")
            emptyLbl.font = ServiceTheme.regularFont(m.fontSize(13))
            emptyLbl.textColor = promoSubtext
            emptyLbl.numberOfLines = 0
            emptyLbl.textAlignment = .center
            servicesListStack.addArrangedSubview(emptyLbl)
            step1NextButton.isEnabled = false
            step1NextButton.alpha = 0.5
            return
        }

        step1NextButton.isEnabled = true
        step1NextButton.alpha = 1.0

        for (index, service) in serviceOptions.enumerated() {
            let cardState = ProductCard.State(
                id: service.id,
                title: service.name,
                subtitle: NSLocalizedString("Promowana usługa w Twoim obszarze", comment: ""),
                leadingSymbolName: "wrench.and.screwdriver.fill",
                isSelected: index == selectedServiceIndex,
                isEnabled: true,
                showsSelectionIndicator: true,
                accentColor: promoBlue,
                metrics: m
            )
            let card = ProductCard(
                state: cardState,
                actions: ProductCard.Actions(onSelect: { [weak self] in
                    self?.handleSelectService(at: index)
                })
            )
            servicesListStack.addArrangedSubview(card)
        }
    }

    private func handleSelectService(at index: Int) {
        selectedServiceIndex = index
        checkoutIdempotencyKey = UUID().uuidString
        hasValidServerQuote = false
        rebuildServiceOptionCards()
        updateUIStateForCurrentStep()
        // Subtle confirmation haptic so user immediately sees & feels selection while sticky "Przejdź do Kroku 2" is right below
        let gen = UISelectionFeedbackGenerator()
        gen.selectionChanged()
    }

    // MARK: - Step 2: Potential Customers & Range

    private func buildStep2Card() {
        let m = ResponsiveMetrics.forView(view)
        styleWizardCard(step2Card)
        let stack = makeCardInnerStack(in: step2Card, spacing: 10)

        let titleLbl = UILabel()
        titleLbl.text = NSLocalizedString("Potencjalni klienci:", comment: "")
        titleLbl.font = ServiceTheme.boldFont(m.fontSize(16))
        titleLbl.textColor = promoDark

        let subLbl = UILabel()
        subLbl.text = NSLocalizedString("Na podstawie zweryfikowanych użytkowników w Twojej strefie", comment: "")
        subLbl.font = ServiceTheme.regularFont(m.fontSize(12))
        subLbl.textColor = promoSubtext
        subLbl.numberOfLines = 0

        stack.addArrangedSubview(titleLbl)
        stack.addArrangedSubview(subLbl)

        step2CountLabel.text = "—"
        step2CountLabel.font = ServiceTheme.boldFont(m.fontSize(30))
        step2CountLabel.textColor = promoBlue

        let unitLbl = UILabel()
        unitLbl.text = NSLocalizedString("odbiorców", comment: "")
        unitLbl.font = ServiceTheme.mediumFont(m.fontSize(14))
        unitLbl.textColor = promoSubtext

        let countRow = UIStackView(arrangedSubviews: [step2CountLabel, unitLbl, UIView()])
        countRow.axis = .horizontal
        countRow.alignment = .lastBaseline
        countRow.spacing = 8
        stack.addArrangedSubview(countRow)

        step2StatusPill.font = ServiceTheme.semiBoldFont(m.fontSize(12))
        step2StatusPill.textColor = promoBlue
        step2StatusPill.backgroundColor = promoPillBg
        step2StatusPill.layer.cornerRadius = 11
        step2StatusPill.clipsToBounds = true
        step2StatusPill.textAlignment = .center
        step2StatusPill.numberOfLines = 0
        step2StatusPill.translatesAutoresizingMaskIntoConstraints = false
        step2StatusPill.heightAnchor.constraint(greaterThanOrEqualToConstant: 32).isActive = true
        stack.addArrangedSubview(step2StatusPill)

        step2RetryButton.setTitle(NSLocalizedString("Spróbuj ponownie", comment: ""), for: .normal)
        step2RetryButton.setTitleColor(promoBlue, for: .normal)
        step2RetryButton.titleLabel?.font = ServiceTheme.semiBoldFont(m.fontSize(13))
        step2RetryButton.isHidden = true
        step2RetryButton.addTarget(self, action: #selector(retryAudienceTapped), for: .touchUpInside)
        stack.addArrangedSubview(step2RetryButton)

        let rangeTile = makeMetricTile(caption: NSLocalizedString("ZASIĘG", comment: ""), valueLabel: step2RangeValueLabel)
        let densityTile = makeMetricTile(caption: NSLocalizedString("GĘSTOŚĆ", comment: ""), valueLabel: step2DensityValueLabel)
        let tilesRow = UIStackView(arrangedSubviews: [rangeTile, densityTile])
        tilesRow.axis = .horizontal
        tilesRow.distribution = .fillEqually
        tilesRow.spacing = 10
        stack.addArrangedSubview(tilesRow)

        // Sticky Footer for Step 2: [Zmień obszar usług | Dalej: Grupa docelowa →]
        step2FooterContainer.axis = .horizontal
        step2FooterContainer.distribution = .fillEqually
        step2FooterContainer.spacing = 10

        styleOutlinedButton(step2ChangeAreaButton, title: NSLocalizedString("Zmień obszar usług", comment: ""))
        step2ChangeAreaButton.addTarget(self, action: #selector(openServiceAreaDialog), for: .touchUpInside)

        stylePrimaryButton(step2NextButton, title: NSLocalizedString("Dalej: Grupa docelowa →", comment: ""))
        step2NextButton.titleLabel?.font = ServiceTheme.boldFont(m.fontSize(13))
        step2NextButton.addTarget(self, action: #selector(goToStep3), for: .touchUpInside)

        step2FooterContainer.addArrangedSubview(step2ChangeAreaButton)
        step2FooterContainer.addArrangedSubview(step2NextButton)
    }

    // MARK: - Step 3: Target Audience + Android Minimum Payment/Recipients Rules

    private func buildStep3Card() {
        let m = ResponsiveMetrics.forView(view)
        styleWizardCard(step3Card)
        let stack = makeCardInnerStack(in: step3Card, spacing: 9)

        let titleLbl = UILabel()
        titleLbl.text = NSLocalizedString("Wybrana liczba odbiorców", comment: "")
        titleLbl.font = ServiceTheme.boldFont(m.fontSize(16))
        titleLbl.textColor = promoDark

        let subLbl = UILabel()
        subLbl.text = NSLocalizedString("Powiadomienia trafią wyłącznie do realnych, zweryfikowanych użytkowników w Twoim obszarze usług.", comment: "")
        subLbl.font = ServiceTheme.regularFont(m.fontSize(12))
        subLbl.textColor = promoSubtext
        subLbl.numberOfLines = 0

        stack.addArrangedSubview(titleLbl)
        stack.addArrangedSubview(subLbl)

        step3CountLabel.text = "\(Constants.PromoteMinCustomers)"
        step3CountLabel.font = ServiceTheme.boldFont(m.fontSize(30))
        step3CountLabel.textColor = promoBlue

        let unitLbl = UILabel()
        unitLbl.text = NSLocalizedString("odbiorców", comment: "")
        unitLbl.font = ServiceTheme.mediumFont(m.fontSize(14))
        unitLbl.textColor = promoSubtext

        let countRow = UIStackView(arrangedSubviews: [step3CountLabel, unitLbl, UIView()])
        countRow.axis = .horizontal
        countRow.alignment = .lastBaseline
        countRow.spacing = 8
        stack.addArrangedSubview(countRow)

        step3QuotePill.text = NSLocalizedString("Obliczanie wyceny…", comment: "")
        step3QuotePill.font = ServiceTheme.boldFont(m.fontSize(13))
        step3QuotePill.textColor = promoBlue
        step3QuotePill.backgroundColor = promoPillBg
        step3QuotePill.layer.cornerRadius = 11
        step3QuotePill.clipsToBounds = true
        step3QuotePill.textAlignment = .center
        step3QuotePill.numberOfLines = 0
        step3QuotePill.translatesAutoresizingMaskIntoConstraints = false
        step3QuotePill.heightAnchor.constraint(greaterThanOrEqualToConstant: 34).isActive = true
        stack.addArrangedSubview(step3QuotePill)

        step3MinInfoPill.font = ServiceTheme.semiBoldFont(m.fontSize(11.5))
        step3MinInfoPill.textColor = promoSubtext
        step3MinInfoPill.backgroundColor = promoMapCardBg
        step3MinInfoPill.layer.cornerRadius = 10
        step3MinInfoPill.clipsToBounds = true
        step3MinInfoPill.textAlignment = .center
        step3MinInfoPill.numberOfLines = 0
        step3MinInfoPill.translatesAutoresizingMaskIntoConstraints = false
        step3MinInfoPill.heightAnchor.constraint(greaterThanOrEqualToConstant: 28).isActive = true
        stack.addArrangedSubview(step3MinInfoPill)

        step3IneligibleAreaButton.setTitle(NSLocalizedString("Zmień obszar usług", comment: ""), for: .normal)
        step3IneligibleAreaButton.setTitleColor(promoBlue, for: .normal)
        step3IneligibleAreaButton.titleLabel?.font = ServiceTheme.boldFont(m.fontSize(13))
        step3IneligibleAreaButton.backgroundColor = .white
        step3IneligibleAreaButton.layer.cornerRadius = 10
        step3IneligibleAreaButton.layer.borderWidth = 1.2
        step3IneligibleAreaButton.layer.borderColor = promoBlue.cgColor
        step3IneligibleAreaButton.heightAnchor.constraint(equalToConstant: 38).isActive = true
        step3IneligibleAreaButton.isHidden = true
        step3IneligibleAreaButton.addTarget(self, action: #selector(openServiceAreaDialog), for: .touchUpInside)
        stack.addArrangedSubview(step3IneligibleAreaButton)

        step3Slider.minimumValue = Float(Constants.PromoteMinCustomers)
        step3Slider.maximumValue = 100
        step3Slider.value = Float(Constants.PromoteMinCustomers)
        step3Slider.minimumTrackTintColor = promoBlue
        step3Slider.maximumTrackTintColor = promoBorder
        step3Slider.thumbTintColor = promoBlue
        step3Slider.addTarget(self, action: #selector(sliderChanged(_:)), for: .valueChanged)
        stack.addArrangedSubview(step3Slider)

        step3MinLabel.text = "\(Constants.PromoteMinCustomers)"
        step3MinLabel.font = ServiceTheme.semiBoldFont(m.fontSize(12))
        step3MinLabel.textColor = promoCaptionGray

        let midLbl = UILabel()
        midLbl.text = NSLocalizedString("Maksymalna liczba odbiorców", comment: "")
        midLbl.font = ServiceTheme.regularFont(m.fontSize(11))
        midLbl.textColor = promoCaptionGray
        midLbl.textAlignment = .center

        step3MaxLabel.text = "100"
        step3MaxLabel.font = ServiceTheme.semiBoldFont(m.fontSize(12))
        step3MaxLabel.textColor = promoCaptionGray
        step3MaxLabel.textAlignment = .right

        let sliderLabels = UIStackView(arrangedSubviews: [step3MinLabel, midLbl, step3MaxLabel])
        sliderLabels.axis = .horizontal
        sliderLabels.distribution = .equalSpacing
        stack.addArrangedSubview(sliderLabels)

        let speedVal = UILabel()
        speedVal.text = NSLocalizedString("Natychmiast", comment: "")
        let accuracyVal = UILabel()
        accuracyVal.text = NSLocalizedString("Zweryfikowani", comment: "")
        let speedTile = makeMetricTile(caption: NSLocalizedString("SZYBKOŚĆ", comment: ""), valueLabel: speedVal)
        let accuracyTile = makeMetricTile(caption: NSLocalizedString("DOKŁADNOŚĆ", comment: ""), valueLabel: accuracyVal)
        let tilesRow = UIStackView(arrangedSubviews: [speedTile, accuracyTile])
        tilesRow.axis = .horizontal
        tilesRow.distribution = .fillEqually
        tilesRow.spacing = 10
        stack.addArrangedSubview(tilesRow)

        // Sticky Footer for Step 3: [← Wstecz | Dalej →]
        step3FooterContainer.axis = .horizontal
        step3FooterContainer.distribution = .fillEqually
        step3FooterContainer.spacing = 10

        styleOutlinedButton(step3BackButton, title: NSLocalizedString("← Wstecz", comment: ""))
        step3BackButton.addTarget(self, action: #selector(backToStep2), for: .touchUpInside)

        stylePrimaryButton(step3NextButton, title: NSLocalizedString("Dalej →", comment: ""))
        step3NextButton.addTarget(self, action: #selector(goToStep4), for: .touchUpInside)

        step3FooterContainer.addArrangedSubview(step3BackButton)
        step3FooterContainer.addArrangedSubview(step3NextButton)
    }

    // MARK: - Step 4: Payment Checkout (Compact Responsive Layout + Sticky Pay Bar)

    private func buildStep4Card() {
        let m = ResponsiveMetrics.forView(view)
        styleWizardCard(step4Card)
        let stack = makeCardInnerStack(in: step4Card, spacing: 9)

        let capLbl = UILabel()
        capLbl.text = NSLocalizedString("SUMA DO ZAPŁATY", comment: "")
        capLbl.font = ServiceTheme.boldFont(m.fontSize(11))
        capLbl.textColor = promoCaptionGray

        let stripePill = UILabel()
        stripePill.text = "  \(NSLocalizedString("Bezpieczna płatność Stripe", comment: ""))  "
        stripePill.font = ServiceTheme.semiBoldFont(m.fontSize(11))
        stripePill.textColor = promoBlue
        stripePill.backgroundColor = promoPillBg
        stripePill.layer.cornerRadius = 11
        stripePill.clipsToBounds = true
        stripePill.translatesAutoresizingMaskIntoConstraints = false
        stripePill.heightAnchor.constraint(equalToConstant: 22).isActive = true

        let topRow = UIStackView(arrangedSubviews: [capLbl, UIView(), stripePill])
        topRow.axis = .horizontal
        topRow.alignment = .center
        stack.addArrangedSubview(topRow)

        step4PriceLabel.text = "0.00 EUR"
        step4PriceLabel.font = ServiceTheme.boldFont(m.fontSize(28))
        step4PriceLabel.textColor = promoDark
        stack.addArrangedSubview(step4PriceLabel)

        step4SummaryCard = ProductCard(
            state: ProductCard.State(
                id: "promo_summary",
                title: "—",
                subtitle: nil,
                badgeText: NSLocalizedString("KAMPANIA", comment: ""),
                leadingSymbolName: "megaphone.fill",
                isSelected: true,
                showsSelectionIndicator: false,
                accentColor: promoBlue,
                metrics: m
            )
        )
        stack.addArrangedSubview(step4SummaryCard)

        step4WarningPill.font = ServiceTheme.semiBoldFont(m.fontSize(12))
        step4WarningPill.textColor = promoWarnText
        step4WarningPill.backgroundColor = promoWarnBg
        step4WarningPill.layer.cornerRadius = 10
        step4WarningPill.clipsToBounds = true
        step4WarningPill.textAlignment = .center
        step4WarningPill.numberOfLines = 0
        step4WarningPill.isHidden = true
        step4WarningPill.translatesAutoresizingMaskIntoConstraints = false
        step4WarningPill.heightAnchor.constraint(greaterThanOrEqualToConstant: 32).isActive = true
        stack.addArrangedSubview(step4WarningPill)

        step4RetryQuoteButton.setTitle(NSLocalizedString("Odśwież wycenę", comment: ""), for: .normal)
        step4RetryQuoteButton.setTitleColor(promoBlue, for: .normal)
        step4RetryQuoteButton.titleLabel?.font = ServiceTheme.semiBoldFont(m.fontSize(12.5))
        step4RetryQuoteButton.isHidden = true
        step4RetryQuoteButton.addTarget(self, action: #selector(retryQuoteTapped), for: .touchUpInside)
        stack.addArrangedSubview(step4RetryQuoteButton)

        let badgesRow = UIStackView(arrangedSubviews: [
            makePayBadge("PIX", tint: promoBadgeText),
            makePayBadge("Apple Pay", tint: promoBadgeText),
            makePayBadge("VISA", tint: promoBadgeText),
            makePayBadge("MC", tint: promoBadgeText)
        ])
        badgesRow.axis = .horizontal
        badgesRow.distribution = .fillEqually
        badgesRow.spacing = 6
        stack.addArrangedSubview(badgesRow)

        let sslAndCurrencyBox = UIView()
        sslAndCurrencyBox.backgroundColor = promoBg
        sslAndCurrencyBox.layer.cornerRadius = 10
        sslAndCurrencyBox.layer.borderWidth = 1
        sslAndCurrencyBox.layer.borderColor = promoBorder.cgColor
        sslAndCurrencyBox.translatesAutoresizingMaskIntoConstraints = false

        let sslLbl = UILabel()
        sslLbl.text = "🔒 \(NSLocalizedString("Szyfrowanie 256-bit SSL", comment: "")) • Stripe"
        sslLbl.font = ServiceTheme.semiBoldFont(m.fontSize(11))
        sslLbl.textColor = promoSslGreen

        step4CurrencyFooterLabel.text = "\(NSLocalizedString("Waluta rozliczeniowa", comment: "")): EUR"
        step4CurrencyFooterLabel.font = ServiceTheme.semiBoldFont(m.fontSize(11))
        step4CurrencyFooterLabel.textColor = promoDark

        let fStack = UIStackView(arrangedSubviews: [sslLbl, step4CurrencyFooterLabel])
        fStack.axis = .vertical
        fStack.spacing = 2
        fStack.translatesAutoresizingMaskIntoConstraints = false
        sslAndCurrencyBox.addSubview(fStack)
        NSLayoutConstraint.activate([
            fStack.topAnchor.constraint(equalTo: sslAndCurrencyBox.topAnchor, constant: 8),
            fStack.bottomAnchor.constraint(equalTo: sslAndCurrencyBox.bottomAnchor, constant: -8),
            fStack.leadingAnchor.constraint(equalTo: sslAndCurrencyBox.leadingAnchor, constant: 10),
            fStack.trailingAnchor.constraint(equalTo: sslAndCurrencyBox.trailingAnchor, constant: -10)
        ])
        stack.addArrangedSubview(sslAndCurrencyBox)

        // Subtle outlined link to cancel unpaid campaign & reconfigure
        step4CancelUnpaidButton.setTitle(NSLocalizedString("Anuluj płatność i zmień promocję", comment: ""), for: .normal)
        step4CancelUnpaidButton.setTitleColor(promoBlue, for: .normal)
        step4CancelUnpaidButton.titleLabel?.font = ServiceTheme.semiBoldFont(m.fontSize(12.5))
        step4CancelUnpaidButton.addTarget(self, action: #selector(openCancelPromotionDialog), for: .touchUpInside)
        stack.addArrangedSubview(step4CancelUnpaidButton)

        // Sticky Footer for Step 4: [Zapłać i wyślij] + compact [← Wstecz | Anuluj]
        step4FooterContainer.axis = .vertical
        step4FooterContainer.spacing = 8

        stylePrimaryButton(step4PayButton, title: NSLocalizedString("Zapłać i wyślij", comment: ""))
        step4PayButton.addTarget(self, action: #selector(payNowTapped), for: .touchUpInside)
        step4FooterContainer.addArrangedSubview(step4PayButton)

        styleOutlinedButton(step4BackButton, title: NSLocalizedString("← Wstecz", comment: ""))
        step4BackButton.addTarget(self, action: #selector(backToStep3), for: .touchUpInside)

        styleOutlinedButton(step4CancelButton, title: NSLocalizedString("Anuluj", comment: ""), textColor: promoSubtext, borderColor: promoCancelBorder)
        step4CancelButton.addTarget(self, action: #selector(openCancelPromotionDialog), for: .touchUpInside)

        let secondaryRow = UIStackView(arrangedSubviews: [step4BackButton, step4CancelButton])
        secondaryRow.axis = .horizontal
        secondaryRow.distribution = .fillEqually
        secondaryRow.spacing = 10
        step4FooterContainer.addArrangedSubview(secondaryRow)
    }

    // MARK: - Step Navigation & Rendering

    private func renderStep(_ step: WizardStep, animated: Bool) {
        currentStep = step
        let m = ResponsiveMetrics.forView(view)
        topBar.render(state: makeTopBarState(step: step, metrics: m), animated: animated)

        let cardToShow: UIView
        let footerToShow: UIView
        switch step {
        case .chooseService:
            cardToShow = step1Card
            footerToShow = step1FooterContainer
        case .potentialCustomers:
            cardToShow = step2Card
            footerToShow = step2FooterContainer
        case .targetAudience:
            cardToShow = step3Card
            footerToShow = step3FooterContainer
        case .paymentCheckout:
            cardToShow = step4Card
            footerToShow = step4FooterContainer
        }

        stepContainerView.subviews.forEach { $0.removeFromSuperview() }
        cardToShow.translatesAutoresizingMaskIntoConstraints = false
        stepContainerView.addSubview(cardToShow)
        NSLayoutConstraint.activate([
            cardToShow.topAnchor.constraint(equalTo: stepContainerView.topAnchor),
            cardToShow.leadingAnchor.constraint(equalTo: stepContainerView.leadingAnchor),
            cardToShow.trailingAnchor.constraint(equalTo: stepContainerView.trailingAnchor),
            cardToShow.bottomAnchor.constraint(equalTo: stepContainerView.bottomAnchor)
        ])

        bottomFooterStack.arrangedSubviews.forEach {
            bottomFooterStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
        bottomFooterStack.addArrangedSubview(footerToShow)

        if animated {
            UIView.animate(withDuration: 0.22) {
                self.view.layoutIfNeeded()
            }
        }
        scrollView.setContentOffset(.zero, animated: animated)
        updateUIStateForCurrentStep()
    }

    private func updateUIStateForCurrentStep() {
        let m = ResponsiveMetrics.forView(view)
        let areaName = displayedAreaName
        let minReq = effectiveMinRecipients
        let eligible = isAudienceEligible

        let pillAttr = NSMutableAttributedString(
            string: "●  ",
            attributes: [.foregroundColor: promoBlue, .font: ServiceTheme.boldFont(m.fontSize(11))]
        )
        pillAttr.append(NSAttributedString(
            string: "\(areaName)  ▾",
            attributes: [.foregroundColor: promoHeaderIcon, .font: ServiceTheme.semiBoldFont(m.fontSize(12))]
        ))
        mapAreaPillButton.setAttributedTitle(pillAttr, for: .normal)
        updateMapRadiusOverlay()

        // Step 2 UI
        step2RangeValueLabel.text = areaName
        if isLoadingAudience {
            step2CountLabel.text = "…"
            step2StatusPill.text = "  \(NSLocalizedString("Sprawdzanie zweryfikowanych odbiorców…", comment: ""))  "
            step2StatusPill.backgroundColor = promoPillBg
            step2StatusPill.textColor = promoBlue
            step2DensityValueLabel.text = "…"
            step2RetryButton.isHidden = true
            step2NextButton.isEnabled = false
        } else if let err = audienceError {
            step2CountLabel.text = "0"
            step2StatusPill.text = "  \(err)  "
            step2StatusPill.backgroundColor = promoWarnBg
            step2StatusPill.textColor = promoWarnText
            step2DensityValueLabel.text = NSLocalizedString("Niedostępne", comment: "")
            step2RetryButton.isHidden = false
            step2NextButton.isEnabled = false
        } else {
            step2CountLabel.text = "\(potentialCustomerCount)"
            if eligible {
                step2StatusPill.text = "  \(NSLocalizedString("✓ Zweryfikowana grupa odbiorców w Twojej strefie", comment: ""))  "
                step2StatusPill.backgroundColor = promoPillBg
                step2StatusPill.textColor = promoBlue
                step2NextButton.isEnabled = true
            } else {
                let warnText = String(format: ServiceAppI18n.tr("promo_too_few_recipients"), minReq)
                step2StatusPill.text = "  ⚠️ \(warnText)  "
                step2StatusPill.backgroundColor = promoWarnBg
                step2StatusPill.textColor = promoWarnText
                step2NextButton.isEnabled = false
            }

            let densityText: String
            if potentialCustomerCount >= 100 {
                densityText = NSLocalizedString("Wysoka", comment: "")
            } else if potentialCustomerCount >= 20 {
                densityText = NSLocalizedString("Średnia", comment: "")
            } else if potentialCustomerCount > 0 {
                densityText = NSLocalizedString("Niska", comment: "")
            } else {
                densityText = NSLocalizedString("Niedostępne", comment: "")
            }
            step2DensityValueLabel.text = densityText
            step2RetryButton.isHidden = true
        }

        // Step 3 UI (Exact Android Minimum Recipients & Payment Policy)
        let maxRecipients = max(minReq, potentialCustomerCount)
        step3MinLabel.text = "\(minReq)"
        step3MaxLabel.text = "\(maxRecipients)"

        if eligible {
            step3Slider.isEnabled = true
            step3Slider.minimumValue = Float(minReq)
            step3Slider.maximumValue = Float(maxRecipients)
            selectedTargetCount = min(max(minReq, selectedTargetCount), maxRecipients)
            step3Slider.value = Float(selectedTargetCount)
            step3CountLabel.text = "\(selectedTargetCount)"
            step3IneligibleAreaButton.isHidden = true
            step3NextButton.isEnabled = true

            if quotePaymentRequired, effectiveMinimumTotalAmountMinor > 0 {
                let minMoney = formattedMinorAmount(effectiveMinimumTotalAmountMinor, currency: quoteCurrency, decimals: quoteCurrencyDecimals)
                step3MinInfoPill.text = "  \(String(format: ServiceAppI18n.tr("promo_min_payment_pill"), minReq, minMoney))  "
            } else {
                step3MinInfoPill.text = "  \(String(format: ServiceAppI18n.tr("promo_min_recipients_notice"), minReq))  "
            }
            step3MinInfoPill.backgroundColor = promoMapCardBg
            step3MinInfoPill.textColor = promoSubtext
        } else {
            step3Slider.isEnabled = false
            step3Slider.minimumValue = Float(minReq)
            step3Slider.maximumValue = Float(max(minReq, 100))
            step3Slider.value = Float(minReq)
            step3CountLabel.text = "\(potentialCustomerCount)"
            step3IneligibleAreaButton.isHidden = false
            step3NextButton.isEnabled = false

            let warnText = String(format: ServiceAppI18n.tr("promo_too_few_recipients"), minReq)
            step3MinInfoPill.text = "  ⚠️ \(warnText)  "
            step3MinInfoPill.backgroundColor = promoWarnBg
            step3MinInfoPill.textColor = promoWarnText
        }

        // Quote & Price UI
        let formattedPrice = quotePaymentRequired
            ? formatPrice(quotePrice, currency: quoteCurrency)
            : NSLocalizedString("Bezpłatna promocja", comment: "")
        if isLoadingQuote {
            step3QuotePill.text = NSLocalizedString("Obliczanie ceny…", comment: "")
            step4PriceLabel.text = "…"
        } else if let qErr = quoteError, !hasValidServerQuote {
            step3QuotePill.text = "  ⚠️ \(qErr)  "
            step4PriceLabel.text = formattedPrice
        } else {
            step3QuotePill.text = String(format: NSLocalizedString("Szacowany koszt: %@", comment: ""), formattedPrice)
            step4PriceLabel.text = formattedPrice
        }

        // Step 4 UI
        let serviceName = selectedServiceIndex < serviceOptions.count ? serviceOptions[selectedServiceIndex].name : "—"
        step4SummaryCard.render(state: ProductCard.State(
            id: "promo_summary_\(selectedServiceIndex)",
            title: serviceName,
            subtitle: "\(selectedTargetCount) \(NSLocalizedString("odbiorców", comment: ""))  •  \(areaName)",
            badgeText: NSLocalizedString("KAMPANIA", comment: ""),
            priceText: isLoadingQuote ? nil : formattedPrice,
            leadingSymbolName: "megaphone.fill",
            isSelected: true,
            showsSelectionIndicator: false,
            accentColor: promoBlue,
            metrics: m
        ))

        if !eligible {
            step4WarningPill.text = "  ⚠️ \(String(format: ServiceAppI18n.tr("promo_too_few_recipients"), minReq))  "
            step4WarningPill.isHidden = false
            step4PayButton.isEnabled = false
        } else if let qErr = quoteError, !hasValidServerQuote {
            step4WarningPill.text = "  ⚠️ \(qErr)  "
            step4WarningPill.isHidden = false
            step4PayButton.isEnabled = !isLoadingQuote
        } else if quotePaymentRequired && !quotePaymentAvailable {
            step4WarningPill.text = "  ⚠️ \(NSLocalizedString("Płatności są chwilowo niedostępne w tym regionie.", comment: ""))  "
            step4WarningPill.isHidden = false
            step4PayButton.isEnabled = false
        } else {
            step4WarningPill.isHidden = true
            step4PayButton.isEnabled = !isLoadingQuote
        }

        step4RetryQuoteButton.isHidden = (quoteError == nil && hasValidServerQuote)
        step4CurrencyFooterLabel.text = "\(NSLocalizedString("Waluta rozliczeniowa", comment: "")): \(quoteCurrency)"
        step4PayButton.setTitle(
            quotePaymentRequired
                ? NSLocalizedString("Zapłać i wyślij", comment: "")
                : NSLocalizedString("Wyślij bezpłatną promocję", comment: ""),
            for: .normal
        )
    }

    // MARK: - Actions

    @objc private func topBackTapped() {
        switch currentStep {
        case .chooseService:
            if !isPaymentCompleted {
                cancelPendingCampaign(showLoader: false)
            }
            dismiss(animated: true)
        case .potentialCustomers:
            renderStep(.chooseService, animated: true)
        case .targetAudience:
            renderStep(.potentialCustomers, animated: true)
        case .paymentCheckout:
            if !isPaymentCompleted && (pendingCampaignId != nil || loadPersistedPendingCampaignId() != nil) {
                cancelPendingCampaign(showLoader: false)
            }
            renderStep(.targetAudience, animated: true)
        }
    }

    @objc private func goToStep2() {
        renderStep(.potentialCustomers, animated: true)
        fetchAudienceCount()
    }

    @objc private func goToStep3() {
        guard isAudienceEligible else {
            let warn = String(format: ServiceAppI18n.tr("promo_too_few_recipients"), effectiveMinRecipients)
            present(Helper.standardAlert(warn), animated: true)
            return
        }
        selectedTargetCount = min(max(effectiveMinRecipients, selectedTargetCount), max(effectiveMinRecipients, potentialCustomerCount))
        renderStep(.targetAudience, animated: true)
        fetchQuote()
    }

    @objc private func backToStep2() {
        renderStep(.potentialCustomers, animated: true)
    }

    @objc private func goToStep4() {
        guard isAudienceEligible else {
            let warn = String(format: ServiceAppI18n.tr("promo_too_few_recipients"), effectiveMinRecipients)
            present(Helper.standardAlert(warn), animated: true)
            return
        }
        selectedTargetCount = min(max(effectiveMinRecipients, selectedTargetCount), max(effectiveMinRecipients, potentialCustomerCount))
        renderStep(.paymentCheckout, animated: true)
        fetchQuote()
    }

    @objc private func backToStep3() {
        if !isPaymentCompleted && (pendingCampaignId != nil || loadPersistedPendingCampaignId() != nil) {
            cancelPendingCampaign(showLoader: false)
        }
        renderStep(.targetAudience, animated: true)
    }

    @objc private func retryAudienceTapped() {
        fetchAudienceCount()
    }

    @objc private func retryQuoteTapped() {
        fetchQuote()
    }

    @objc private func sliderChanged(_ sender: UISlider) {
        let minReq = effectiveMinRecipients
        let maxRec = max(minReq, potentialCustomerCount)
        let stepped = min(max(minReq, Int(sender.value.rounded())), maxRec)
        if stepped != selectedTargetCount {
            selectedTargetCount = stepped
            checkoutIdempotencyKey = UUID().uuidString
            hasValidServerQuote = false
            step3CountLabel.text = "\(stepped)"
            quoteDebounceWorkItem?.cancel()
            let work = DispatchWorkItem { [weak self] in
                self?.fetchQuote()
            }
            quoteDebounceWorkItem = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: work)
        }
    }

    @objc private func openServiceAreaDialog() {
        AndroidServiceAreaDialog.present(from: self) { [weak self] in
            guard let self = self else { return }
            self.loadCachedUser()
            self.syncSelectedAreaFromUser()
            self.audienceRadiusKm = nil
            self.audienceAreaLabel = nil
            self.hasValidServerQuote = false
            self.checkoutIdempotencyKey = UUID().uuidString
            self.updateUIStateForCurrentStep()
            self.fetchAudienceCount()
        }
    }

    /// 5th Screen / Dialog (1:1 Android 1.4.50 dialog_promotion_cancel.xml)
    @objc private func openCancelPromotionDialog() {
        let dialog = PromotionCancelDialogViewController(
            onConfirmCancel: { [weak self] in
                self?.performCancelUnpaidPromotion()
            }
        )
        present(dialog, animated: true)
    }

    private func setPendingCampaignId(_ id: String?) {
        let trimmed = id?.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalized = (trimmed?.isEmpty == false) ? trimmed : nil
        pendingCampaignId = normalized
        let key = scopedPendingCampaignDefaultsKey
        if let normalized = normalized {
            UserDefaults.standard.set(normalized, forKey: key)
        } else {
            UserDefaults.standard.removeObject(forKey: key)
            UserDefaults.standard.removeObject(forKey: pendingCampaignDefaultsKey)
        }
    }

    private var scopedPendingCampaignDefaultsKey: String {
        let uid = (user?.userId ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return uid.isEmpty ? pendingCampaignDefaultsKey : "\(pendingCampaignDefaultsKey)_\(uid)"
    }

    private func loadPersistedPendingCampaignId() -> String? {
        let scoped = UserDefaults.standard.string(forKey: scopedPendingCampaignDefaultsKey)?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let s = scoped, !s.isEmpty { return s }
        let legacy = UserDefaults.standard.string(forKey: pendingCampaignDefaultsKey)?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (legacy?.isEmpty == false) ? legacy : nil
    }

    private func cancelPendingCampaign(
        campaignId explicitId: String? = nil,
        showLoader: Bool = false,
        resetWizard: Bool = false,
        completion: (() -> Void)? = nil
    ) {
        let resolved = (explicitId ?? pendingCampaignId ?? loadPersistedPendingCampaignId() ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        setPendingCampaignId(nil)
        hasValidServerQuote = false
        checkoutIdempotencyKey = UUID().uuidString

        guard !resolved.isEmpty,
              let url = IZURL.promotionCampaignCancelEndpoint(campaignId: resolved),
              let token = Helper.getToken(), !token.isEmpty else {
            if resetWizard {
                renderStep(.chooseService, animated: true)
            }
            completion?()
            return
        }

        if showLoader { LoadingView.cover() }
        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, headers: ["Authorization": token, "Content-Type": ContentType.json])
            .responseData { [weak self] _ in
                if showLoader { LoadingView.hide() }
                ServiceAppNewRelicLogger.logEvent(
                    "PromotionEvent",
                    attributes: ["action": "canceled", "campaignId": resolved]
                )
                if resetWizard {
                    self?.renderStep(.chooseService, animated: true)
                }
                completion?()
            }
    }

    private func performCancelUnpaidPromotion() {
        cancelPendingCampaign(showLoader: true, resetWizard: true)
    }

    // MARK: - Case-Insensitive JSON Helpers (Handles camelCase & PascalCase ASP.NET responses)

    private func jsonValue(_ json: JSON, keys: [String]) -> JSON? {
        guard let dict = json.dictionary else { return nil }
        for key in keys {
            if let direct = dict[key], direct != .null { return direct }
        }
        let lowerMap = Dictionary(uniqueKeysWithValues: dict.map { ($0.key.lowercased(), $0.value) })
        for key in keys {
            if let matched = lowerMap[key.lowercased()], matched != .null { return matched }
        }
        return nil
    }

    private func jsonString(_ json: JSON, keys: [String]) -> String? {
        guard let val = jsonValue(json, keys: keys) else { return nil }
        let s = val.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        return s.isEmpty ? nil : s
    }

    private func jsonInt(_ json: JSON, keys: [String]) -> Int? {
        guard let val = jsonValue(json, keys: keys) else { return nil }
        if let i = val.int { return i }
        if let d = val.double { return Int(d.rounded()) }
        return Int(val.stringValue)
    }

    private func jsonInt64(_ json: JSON, keys: [String]) -> Int64? {
        guard let val = jsonValue(json, keys: keys) else { return nil }
        if let i = val.int64 { return i }
        if let d = val.double { return Int64(d.rounded()) }
        return Int64(val.stringValue)
    }

    private func jsonDouble(_ json: JSON, keys: [String]) -> Double? {
        guard let val = jsonValue(json, keys: keys) else { return nil }
        if let d = val.double { return d }
        return Double(val.stringValue.replacingOccurrences(of: ",", with: "."))
    }

    private func jsonBool(_ json: JSON, keys: [String]) -> Bool? {
        guard let val = jsonValue(json, keys: keys) else { return nil }
        if let b = val.bool { return b }
        switch val.stringValue.lowercased() {
        case "true", "1": return true
        case "false", "0": return false
        default: return nil
        }
    }

    private func extractServerError(from data: Data?) -> String? {
        guard let data = data, !data.isEmpty else { return nil }
        if let json = try? JSON(data: data) {
            if let msg = jsonString(json, keys: ["message", "detail", "error", "title", "errorMessage", "reason"]) {
                return msg
            }
            if let s = json.string?.trimmingCharacters(in: .whitespacesAndNewlines), !s.isEmpty {
                return s
            }
        }
        if let raw = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines),
           !raw.isEmpty, raw.count < 240, !raw.hasPrefix("<") {
            return raw
        }
        return nil
    }

    // MARK: - Data & Networking (1:1 Android 1.4.50 PromotionApi Contract)

    private var currentArea: (id: String, name: String, km: Double) {
        if selectedAreaIndex < distanceAreas.count {
            return distanceAreas[selectedAreaIndex]
        }
        let userArea = (user?.companyBusinessArea ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !userArea.isEmpty {
            let digits = userArea.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
            return (user?.companyBusinessAreaId ?? "10", userArea, Double(digits) ?? 10.0)
        }
        return ("10", "10 km", 10.0)
    }

    private var effectiveRadiusKm: Double {
        if let serverKm = audienceRadiusKm, serverKm > 0 {
            return serverKm
        }
        return currentArea.km
    }

    private var displayedAreaName: String {
        if let label = audienceAreaLabel, !label.isEmpty {
            return label
        }
        if let serverKm = audienceRadiusKm, serverKm > 0 {
            return "\(Int(serverKm.rounded())) km"
        }
        let areaName = currentArea.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !areaName.isEmpty {
            return areaName
        }
        return "10 km"
    }

    private func loadCachedUser() {
        if let data = Helper.getUserData(),
           let decoded = try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(data) as? User {
            self.user = decoded
            self.serviceOptions = decoded.providedServices.map { ($0.serviceId, $0.name) }
            if selectedServiceIndex >= serviceOptions.count {
                selectedServiceIndex = 0
            }
        }
    }

    private func syncSelectedAreaFromUser() {
        if let areaId = user?.companyBusinessAreaId.trimmingCharacters(in: .whitespacesAndNewlines),
           !areaId.isEmpty,
           let idx = distanceAreas.firstIndex(where: { $0.id == areaId }) {
            selectedAreaIndex = idx
            return
        }
        if let areaName = user?.companyBusinessArea.trimmingCharacters(in: .whitespacesAndNewlines),
           !areaName.isEmpty,
           let idx = distanceAreas.firstIndex(where: { $0.name.caseInsensitiveCompare(areaName) == .orderedSame }) {
            selectedAreaIndex = idx
        }
    }

    private func loadInitialData() {
        if let staleId = loadPersistedPendingCampaignId(), !staleId.isEmpty {
            cancelPendingCampaign(campaignId: staleId, showLoader: false)
        }
        rebuildServiceOptionCards()
        geocodeProviderLocation()
        fetchPromotionPolicy()
        fetchAudienceCount()

        if serviceOptions.isEmpty, let token = Helper.getToken(), let userUrl = IZURL.getUserDataEndpoint {
            AlamofireSessionManager.sharedInstance
                .request(userUrl, method: .get, headers: ["Authorization": token])
                .responseJSON { [weak self] resp in
                    guard let self = self, resp.result.isSuccess, let val = resp.result.value else { return }
                    let freshUser = User(JSON(val))
                    self.user = freshUser
                    self.serviceOptions = freshUser.providedServices.map { ($0.serviceId, $0.name) }
                    if let archived = try? NSKeyedArchiver.archivedData(withRootObject: freshUser, requiringSecureCoding: false) {
                        Helper.saveUserData(archived)
                    }
                    self.rebuildServiceOptionCards()
                    self.syncSelectedAreaFromUser()
                    self.geocodeProviderLocation()
                    self.updateUIStateForCurrentStep()
                }
        }

        guard let url = IZURL.getDistanceAreaEndpoint else { return }
        AlamofireSessionManager.sharedInstance
            .request(url, method: .get)
            .responseData { [weak self] response in
                guard let self = self else { return }
                if let data = response.data,
                   let json = try? JSON(data: data),
                   let arr = json.array, !arr.isEmpty {
                    let parsed: [(id: String, name: String, km: Double)] = arr.compactMap { item in
                        let id = self.jsonString(item, keys: ["id", "value", "distanceAreaId"]) ?? ""
                        let name = self.jsonString(item, keys: ["name", "label", "text", "displayName"]) ?? ""
                        guard !id.isEmpty, !name.isEmpty else { return nil }
                        let digits = name.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
                        let km = Double(digits) ?? 10.0
                        return (id: id, name: name, km: km)
                    }
                    if !parsed.isEmpty {
                        self.distanceAreas = parsed
                    }
                }
                if self.distanceAreas.isEmpty {
                    self.distanceAreas = [("10", "10 km", 10), ("25", "25 km", 25), ("50", "50 km", 50)]
                }
                self.syncSelectedAreaFromUser()
                self.updateUIStateForCurrentStep()
            }
    }

    /// Exact Android 1.4.50 PromotionApi: @GET("Payment/promotion-policy")
    private func fetchPromotionPolicy() {
        guard let token = Helper.getToken(),
              let url = IZURL.promotionPolicyEndpoint else { return }

        AlamofireSessionManager.sharedInstance
            .request(url, method: .get, headers: ["Authorization": token])
            .responseData { [weak self] response in
                guard let self = self else { return }
                let code = response.response?.statusCode ?? 0
                guard (200...299).contains(code),
                      let data = response.data,
                      let json = try? JSON(data: data) else { return }

                if let minRec = self.jsonInt(json, keys: ["minRecipients", "minimumRecipients", "minCustomerCount"]), minRec > 0 {
                    self.policyMinRecipients = max(Constants.PromoteMinCustomers, minRec)
                }
                if let minTotal = self.jsonInt64(json, keys: ["minimumTotalAmountMinor", "minTotalAmountMinor"]), minTotal > 0 {
                    self.quoteMinimumTotalAmountMinor = minTotal
                }
                if let unitMinor = self.jsonInt64(json, keys: ["unitAmountMinor", "pricePerRecipientMinor"]), unitMinor > 0 {
                    self.quoteUnitAmountMinor = unitMinor
                }
                if let cur = self.jsonString(json, keys: ["currency"]) {
                    self.quoteCurrencyRaw = cur.lowercased()
                    self.quoteCurrency = cur.uppercased()
                }
                if let decimals = self.jsonInt(json, keys: ["currencyDecimals"]) {
                    self.quoteCurrencyDecimals = max(0, decimals)
                }
                if let payReq = self.jsonBool(json, keys: ["paymentRequired"]) {
                    self.quotePaymentRequired = payReq
                }
                if let payAvail = self.jsonBool(json, keys: ["paymentAvailable"]) {
                    self.quotePaymentAvailable = payAvail
                }
                self.updateUIStateForCurrentStep()
            }
    }

    /// Exact Android 1.4.50 PromotionApi: @GET("Payment/promotion-audience") -> PromotionAudienceInfo
    private func fetchAudienceCount() {
        guard let token = Helper.getToken(),
              let url = IZURL.promotionAudienceEndpoint else { return }

        isLoadingAudience = true
        audienceError = nil
        updateUIStateForCurrentStep()

        AlamofireSessionManager.sharedInstance
            .request(url, method: .get, headers: ["Authorization": token])
            .responseData { [weak self] response in
                guard let self = self else { return }
                self.isLoadingAudience = false
                let code = response.response?.statusCode ?? 0
                if (200...299).contains(code) {
                    self.hasLoadedAudience = true
                    if let data = response.data, !data.isEmpty, let json = try? JSON(data: data) {
                        let count = self.jsonInt(json, keys: [
                            "recipientCount", "eligibleCustomers", "eligibleCount",
                            "potentialCustomers", "potentialCustomerCount", "customerCount",
                            "count", "total"
                        ]) ?? 0
                        self.potentialCustomerCount = max(0, count)

                        if let minRec = self.jsonInt(json, keys: ["minRecipients", "minimumRecipients"]), minRec > 0 {
                            self.policyMinRecipients = max(Constants.PromoteMinCustomers, minRec)
                        }

                        let lat = self.jsonDouble(json, keys: ["latitude", "lat", "providerLatitude"]) ?? 0.0
                        let lng = self.jsonDouble(json, keys: ["longitude", "lng", "providerLongitude"]) ?? 0.0
                        if abs(lat) > 0.0001 || abs(lng) > 0.0001 {
                            self.providerCoordinate = CLLocationCoordinate2D(latitude: lat, longitude: lng)
                        }

                        if let rKm = self.jsonDouble(json, keys: ["radiusKm", "distanceKm", "areaKm", "rangeKm"]), rKm > 0 {
                            self.audienceRadiusKm = rKm
                        }
                        if let label = self.jsonString(json, keys: ["areaName", "serviceAreaName", "distanceAreaName", "rangeLabel", "radiusLabel"]) {
                            self.audienceAreaLabel = label
                        }

                        let minReq = self.effectiveMinRecipients
                        if self.potentialCustomerCount >= minReq {
                            self.selectedTargetCount = min(max(minReq, self.selectedTargetCount), self.potentialCustomerCount)
                        } else {
                            self.selectedTargetCount = minReq
                        }
                    } else {
                        self.potentialCustomerCount = 0
                    }
                } else {
                    self.audienceError = self.extractServerError(from: response.data)
                        ?? NSLocalizedString("Nie udało się pobrać liczby odbiorców", comment: "")
                }
                self.updateUIStateForCurrentStep()
            }
    }

    /// Exact Android 1.4.50 PromotionApi: @POST("Payment/promotion-quote") {"recipientCount": Int} -> PromotionQuote
    private func fetchQuote(completion: ((Bool) -> Void)? = nil) {
        guard let token = Helper.getToken(),
              let url = IZURL.promotionQuoteEndpoint else {
            updateLocalEstimate()
            completion?(false)
            return
        }

        let targetToQuote = max(effectiveMinRecipients, selectedTargetCount)
        if targetToQuote != selectedTargetCount && potentialCustomerCount >= targetToQuote {
            selectedTargetCount = targetToQuote
        }

        isLoadingQuote = true
        quoteError = nil
        updateUIStateForCurrentStep()

        let params: [String: Any] = [
            "recipientCount": targetToQuote
        ]

        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: params, encoding: JSONEncoding.default, headers: ["Authorization": token, "Content-Type": ContentType.json])
            .responseData { [weak self] response in
                guard let self = self else { return }
                self.isLoadingQuote = false
                let code = response.response?.statusCode ?? 0
                if (200...299).contains(code),
                   let data = response.data,
                   let json = try? JSON(data: data) {
                    let decimals = self.jsonInt(json, keys: ["currencyDecimals", "decimals"]) ?? 2
                    let divisor = pow(10.0, Double(max(0, decimals)))
                    let totalMinor = self.jsonInt64(json, keys: ["totalAmountMinor", "amountMinor", "amountCents", "amount"]) ?? 0
                    let rawCurrency = self.jsonString(json, keys: ["currency"]) ?? "eur"
                    let currencyUpper = rawCurrency.uppercased()

                    self.quoteCurrencyDecimals = max(0, decimals)
                    self.quoteTotalAmountMinor = totalMinor
                    self.quoteCurrencyRaw = rawCurrency.lowercased()
                    self.quoteCurrency = currencyUpper
                    self.quotePriceId = self.jsonString(json, keys: ["priceId", "stripePriceId"]) ?? ""
                    self.quotePaymentRequired = self.jsonBool(json, keys: ["paymentRequired"]) ?? (totalMinor > 0)
                    self.quotePaymentAvailable = self.jsonBool(json, keys: ["paymentAvailable"]) ?? true

                    if let minTotal = self.jsonInt64(json, keys: ["minimumTotalAmountMinor", "minTotalAmountMinor"]), minTotal > 0 {
                        self.quoteMinimumTotalAmountMinor = minTotal
                    }
                    if let unitMinor = self.jsonInt64(json, keys: ["unitAmountMinor", "pricePerRecipientMinor"]), unitMinor > 0 {
                        self.quoteUnitAmountMinor = unitMinor
                    } else if totalMinor > 0 && targetToQuote > 0 {
                        self.quoteUnitAmountMinor = max(1, Int64((Double(totalMinor) / Double(targetToQuote)).rounded()))
                    }
                    if let minRec = self.jsonInt(json, keys: ["minRecipients", "minimumRecipients"]), minRec > 0 {
                        self.quoteMinRecipients = max(Constants.PromoteMinCustomers, minRec)
                    }

                    self.quotePrice = Double(totalMinor) / divisor
                    self.hasValidServerQuote = true
                    self.checkoutIdempotencyKey = UUID().uuidString
                    self.quoteError = nil

                    // If backend minimum raised effectiveMinRecipients above currently quoted count, clamp and re-quote cleanly!
                    let updatedMin = self.effectiveMinRecipients
                    if self.potentialCustomerCount >= updatedMin && self.selectedTargetCount < updatedMin {
                        self.selectedTargetCount = updatedMin
                        self.hasValidServerQuote = false
                        self.updateUIStateForCurrentStep()
                        self.fetchQuote(completion: completion)
                        return
                    }

                    self.updateUIStateForCurrentStep()
                    completion?(true)
                    return
                }

                self.hasValidServerQuote = false
                self.quoteError = self.extractServerError(from: response.data)
                    ?? NSLocalizedString("Nie udało się pobrać wyceny", comment: "")
                self.updateLocalEstimate()
                completion?(false)
            }
    }

    private func updateLocalEstimate() {
        isLoadingQuote = false
        quotePrice = Double(max(effectiveMinRecipients, selectedTargetCount)) * Constants.PromotePricePerCustomer
        quoteTotalAmountMinor = Int64((quotePrice * 100.0).rounded())
        quoteCurrencyDecimals = 2
        updateUIStateForCurrentStep()
    }

    /// Exact Android 1.4.50 PromotionApi: @POST("Payment/promotion-checkout") PromotionCheckout$Request -> PromotionCheckout
    @objc private func payNowTapped() {
        guard Helper.getToken() != nil, IZURL.promotionCheckoutEndpoint != nil else {
            present(Helper.standardAlert(NSLocalizedString("Sesja wygasła. Zaloguj się ponownie.", comment: "")), animated: true)
            return
        }

        let serviceId = selectedServiceIndex < serviceOptions.count ? serviceOptions[selectedServiceIndex].id : ""
        guard !serviceId.isEmpty else {
            present(Helper.standardAlert(NSLocalizedString("Wybierz usługę przed kontynuowaniem.", comment: "")), animated: true)
            return
        }

        guard isAudienceEligible else {
            let warn = String(format: ServiceAppI18n.tr("promo_too_few_recipients"), effectiveMinRecipients)
            present(Helper.standardAlert(warn), animated: true)
            return
        }

        if selectedTargetCount < effectiveMinRecipients {
            selectedTargetCount = effectiveMinRecipients
            hasValidServerQuote = false
        }

        // Always ensure we have an up-to-date server quote matching the minimum payment rule before submitting checkout
        let needsFreshQuote = !hasValidServerQuote
            || isLoadingQuote
            || (quotePaymentRequired && effectiveMinimumTotalAmountMinor > 0 && quoteTotalAmountMinor < effectiveMinimumTotalAmountMinor)

        if needsFreshQuote {
            LoadingView.cover()
            fetchQuote { [weak self] success in
                LoadingView.hide()
                guard let self = self else { return }
                guard success, self.hasValidServerQuote else {
                    self.present(Helper.standardAlert(self.quoteError ?? NSLocalizedString("Nie udało się pobrać wyceny", comment: "")), animated: true)
                    return
                }
                guard self.isAudienceEligible else {
                    let warn = String(format: ServiceAppI18n.tr("promo_too_few_recipients"), self.effectiveMinRecipients)
                    self.present(Helper.standardAlert(warn), animated: true)
                    return
                }
                self.executePromotionCheckout(serviceId: serviceId, allowConflictRetry: true)
            }
            return
        }

        executePromotionCheckout(serviceId: serviceId, allowConflictRetry: true)
    }

    private func executePromotionCheckout(serviceId: String, allowConflictRetry: Bool) {
        guard let token = Helper.getToken(),
              let url = IZURL.promotionCheckoutEndpoint else { return }

        if checkoutIdempotencyKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            checkoutIdempotencyKey = UUID().uuidString
        }

        LoadingView.cover()
        var params: [String: Any] = [
            "serviceId": serviceId,
            "recipientCount": selectedTargetCount,
            "expectedTotalAmountMinor": quoteTotalAmountMinor,
            "expectedCurrency": quoteCurrencyRaw.lowercased(),
            "expectedPaymentRequired": quotePaymentRequired,
            "idempotencyKey": checkoutIdempotencyKey
        ]
        if !quotePriceId.isEmpty {
            params["expectedPriceId"] = quotePriceId
        }

        AlamofireSessionManager.sharedInstance
            .request(url, method: .post, parameters: params, encoding: JSONEncoding.default, headers: ["Authorization": token, "Content-Type": ContentType.json])
            .responseData { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }

                let code = response.response?.statusCode ?? 0

                // HTTP 409 Conflict = stale quote / pending campaign conflict -> cancel conflicting campaign if returned, refresh quote + new idempotency key!
                if code == 409 && allowConflictRetry {
                    var conflictCid: String?
                    if let data = response.data, let errJson = try? JSON(data: data) {
                        conflictCid = self.jsonString(errJson, keys: ["campaignId", "pendingCampaignId", "activeCampaignId", "promotionCampaignId"])
                    }
                    let refreshAndRetry: () -> Void = {
                        self.checkoutIdempotencyKey = UUID().uuidString
                        self.hasValidServerQuote = false
                        LoadingView.cover()
                        self.fetchQuote { [weak self] ok in
                            LoadingView.hide()
                            guard let self = self else { return }
                            if ok && self.isAudienceEligible {
                                self.executePromotionCheckout(serviceId: serviceId, allowConflictRetry: false)
                            } else {
                                let msg = self.extractServerError(from: response.data) ?? self.quoteError ?? Constants.defaultErrorMessage
                                self.present(Helper.standardAlert(msg), animated: true)
                            }
                        }
                    }
                    if let conflictCid = conflictCid, !conflictCid.isEmpty {
                        self.cancelPendingCampaign(campaignId: conflictCid, showLoader: false) {
                            refreshAndRetry()
                        }
                    } else {
                        refreshAndRetry()
                    }
                    return
                }

                guard (200...299).contains(code), let data = response.data else {
                    let msg = self.extractServerError(from: response.data)
                        ?? response.result.error?.localizedDescription
                        ?? Constants.defaultErrorMessage
                    self.present(Helper.standardAlert(msg), animated: true)
                    return
                }

                guard let json = try? JSON(data: data) else {
                    self.present(Helper.standardAlert(Constants.defaultErrorMessage), animated: true)
                    return
                }

                let campaignId = self.jsonString(json, keys: ["campaignId", "promotionCampaignId", "id"]) ?? ""
                let clientSecret = self.jsonString(json, keys: ["clientSecret", "paymentIntentClientSecret"]) ?? ""
                let serverKey = self.jsonString(json, keys: ["publishableKey", "stripePublishableKey"]) ?? ""
                let publishableKey = !serverKey.isEmpty ? serverKey : Constants.stripePublishableKey
                let currency = (self.jsonString(json, keys: ["currency"]) ?? self.quoteCurrency).uppercased()
                let paymentRequired = self.jsonBool(json, keys: ["paymentRequired"]) ?? self.quotePaymentRequired
                let status = (self.jsonString(json, keys: ["status"]) ?? "").lowercased()

                let customerObj = self.jsonValue(json, keys: ["customer"]) ?? JSON.null
                let customerId = self.jsonString(customerObj, keys: ["id", "customerId"])
                    ?? self.jsonString(json, keys: ["customerId"]) ?? ""
                let ephemeralKeySecret = self.jsonString(customerObj, keys: ["ephemeralKeySecret"])
                    ?? self.jsonString(json, keys: ["ephemeralKeySecret"]) ?? ""

                if let minor = self.jsonInt64(json, keys: ["totalAmountMinor", "amountMinor"]), minor > 0 {
                    let divisor = pow(10.0, Double(max(0, self.quoteCurrencyDecimals)))
                    self.quoteTotalAmountMinor = minor
                    self.quotePrice = Double(minor) / divisor
                }
                self.quoteCurrency = currency
                self.quoteCurrencyRaw = currency.lowercased()

                if !campaignId.isEmpty {
                    self.setPendingCampaignId(campaignId)
                }

                // Free / fee-waived / already-completed campaign requires no Stripe PaymentSheet
                if !paymentRequired || status == "succeeded" || status == "paid" || status == "active" || status == "completed" {
                    self.isPaymentCompleted = true
                    self.verifyAndFinishPromotion(campaignId: campaignId)
                    return
                }

                // Always configure BOTH StripeAPI & STPAPIClient before PaymentSheet init
                StripeAPI.defaultPublishableKey = publishableKey
                STPAPIClient.shared.publishableKey = publishableKey

                let launchCard: () -> Void = {
                    guard !clientSecret.isEmpty else {
                        let msg = self.jsonString(json, keys: ["message", "detail"]) ?? Constants.defaultErrorMessage
                        self.present(Helper.standardAlert(msg), animated: true)
                        return
                    }
                    var cfg = PaymentSheet.Configuration()
                    cfg.merchantDisplayName = "ServiceApp"
                    cfg.returnURL = Constants.stripeReturnURL
                    cfg.allowsDelayedPaymentMethods = true
                    cfg.savePaymentMethodOptInBehavior = .requiresOptOut
                    cfg.billingDetailsCollectionConfiguration.attachDefaultsToPaymentMethod = true
                    if let u = self.user {
                        let fullName = [u.name, u.lastname].map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }.joined(separator: " ")
                        if !fullName.isEmpty { cfg.defaultBillingDetails.name = fullName }
                        if !u.email.isEmpty { cfg.defaultBillingDetails.email = u.email }
                        if !u.phone.isEmpty { cfg.defaultBillingDetails.phone = u.phone }
                        let line1 = [u.street, u.number].map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }.joined(separator: " ")
                        if !line1.isEmpty { cfg.defaultBillingDetails.address.line1 = line1 }
                        if !u.city.isEmpty { cfg.defaultBillingDetails.address.city = u.city }
                        if !u.postalCode.isEmpty { cfg.defaultBillingDetails.address.postalCode = u.postalCode }
                    }
                    let resolvedCustId = !customerId.isEmpty ? customerId : (json["customer"].string ?? json["stripeCustomerId"].string ?? "")
                    let resolvedEphKey = !ephemeralKeySecret.isEmpty ? ephemeralKeySecret : (json["ephemeralKey"].string ?? json["customerEphemeralKeySecret"].string ?? "")
                    if !resolvedCustId.isEmpty, !resolvedEphKey.isEmpty {
                        cfg.customer = .init(id: resolvedCustId, ephemeralKeySecret: resolvedEphKey)
                    }
                    let sheet = PaymentSheet(paymentIntentClientSecret: clientSecret, configuration: cfg)
                    self.activePaymentSheet = sheet
                    sheet.present(from: self) { result in
                        self.activePaymentSheet = nil
                        switch result {
                        case .completed:
                            self.isPaymentCompleted = true
                            self.verifyAndFinishPromotion(campaignId: campaignId)
                        case .canceled:
                            self.cancelPendingCampaign(campaignId: campaignId, showLoader: true)
                        case .failed(let err):
                            self.cancelPendingCampaign(campaignId: campaignId, showLoader: false)
                            self.present(Helper.standardAlert(err.localizedDescription), animated: true)
                        }
                    }
                }

                if currency == "BRL", !campaignId.isEmpty {
                    let amountText = self.formatPrice(self.quotePrice, currency: "BRL")
                    PixPaymentChoiceViewController.present(
                        from: self,
                        amountDisplay: amountText,
                        onPixSelected: {
                            let pixVC = PixPaymentViewController(
                                mode: .promotion(campaignId: campaignId),
                                defaultName: self.user?.companyName ?? "",
                                defaultEmail: self.user?.email ?? "",
                                amountDisplay: amountText,
                                onPaid: {
                                    self.isPaymentCompleted = true
                                    self.verifyAndFinishPromotion(campaignId: campaignId)
                                },
                                onFallbackToCard: launchCard,
                                onCancel: {
                                    self.cancelPendingCampaign(campaignId: campaignId, showLoader: true)
                                }
                            )
                            let nav = UINavigationController(rootViewController: pixVC)
                            nav.modalPresentationStyle = .fullScreen
                            self.present(nav, animated: true)
                        },
                        onCardSelected: launchCard,
                        onCancel: {
                            self.cancelPendingCampaign(campaignId: campaignId, showLoader: true)
                        }
                    )
                } else {
                    launchCard()
                }
            }
    }

    private func verifyAndFinishPromotion(campaignId: String) {
        let completeSuccess: () -> Void = {
            self.isPaymentCompleted = true
            self.setPendingCampaignId(nil)
            let successMsg = NSLocalizedString("Płatność zakończona pomyślnie. Promocja została wysłana do odbiorców!", comment: "")
            ServiceAppNotificationManager.shared.deliverLocalAndInAppNotification(
                identifier: "serviceapp.promotion.\(campaignId.isEmpty ? UUID().uuidString : campaignId)",
                title: ServiceAppI18n.tr("promote_service"),
                body: successMsg,
                type: "promotion_sent",
                userInfo: ["type": "promotion_sent"]
            )
            self.present(Helper.standardAlert(successMsg) {
                self.dismiss(animated: true)
            }, animated: true)
        }

        guard !campaignId.isEmpty,
              let verifyUrl = IZURL.promotionCampaignVerifyEndpoint(campaignId: campaignId),
              let token = Helper.getToken() else {
            completeSuccess()
            return
        }

        LoadingView.cover()
        AlamofireSessionManager.sharedInstance
            .request(verifyUrl, method: .post, headers: ["Authorization": token, "Content-Type": ContentType.json])
            .responseData { [weak self] response in
                LoadingView.hide()
                guard let self = self else { return }
                let code = response.response?.statusCode ?? 0
                if (200...299).contains(code) {
                    completeSuccess()
                } else {
                    let msg = self.extractServerError(from: response.data) ?? Constants.defaultErrorMessage
                    self.present(Helper.standardAlert(msg), animated: true)
                }
            }
    }

    // MARK: - Map & Geocoding Helpers

    private func geocodeProviderLocation() {
        if let u = user, (abs(u.lat) > 0.0001 || abs(u.lng) > 0.0001) {
            providerCoordinate = CLLocationCoordinate2D(latitude: u.lat, longitude: u.lng)
            updateMapRadiusOverlay()
            return
        }
        let city = user?.city ?? ""
        let street = user?.street ?? ""
        let query = [street, city].filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.joined(separator: ", ")
        guard !query.isEmpty else {
            updateMapRadiusOverlay()
            return
        }
        CLGeocoder().geocodeAddressString(query) { [weak self] placemarks, _ in
            guard let self = self, let loc = placemarks?.first?.location else { return }
            self.providerCoordinate = loc.coordinate
            self.updateMapRadiusOverlay()
        }
    }

    private func updateMapRadiusOverlay() {
        mapView.removeOverlays(mapView.overlays)
        mapView.removeAnnotations(mapView.annotations)

        let safeCenter = AndroidMapHelper.safeCoordinate(providerCoordinate)
        let rawRadiusMeters = effectiveRadiusKm.isFinite ? effectiveRadiusKm * 1000.0 : 10_000.0
        let circleRadiusMeters = min(max(rawRadiusMeters, 1_000.0), 500_000.0)

        let circle = MKCircle(center: safeCenter, radius: circleRadiusMeters)
        mapView.addOverlay(circle)

        let pin = MKPointAnnotation()
        pin.coordinate = safeCenter
        pin.title = user?.companyName ?? "ServiceApp"
        mapView.addAnnotation(pin)

        let region = AndroidMapHelper.safeRegion(center: safeCenter, radiusMeters: circleRadiusMeters)
        AndroidMapHelper.safeSetRegion(region, on: mapView, animated: true)
    }

    func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
        if let circle = overlay as? MKCircle {
            let r = MKCircleRenderer(circle: circle)
            r.fillColor = promoActionStart.withAlphaComponent(0.16)
            r.strokeColor = promoBlue.withAlphaComponent(0.75)
            r.lineWidth = 2
            return r
        }
        return MKOverlayRenderer(overlay: overlay)
    }

    // MARK: - UI Factory Helpers

    private func styleWizardCard(_ card: UIView) {
        let m = ResponsiveMetrics.forView(view)
        card.backgroundColor = .white
        card.layer.cornerRadius = m.wizardCardCornerRadius
        card.layer.borderWidth = 1
        card.layer.borderColor = promoBorder.cgColor
        card.layer.shadowColor = UIColor.black.cgColor
        card.layer.shadowOpacity = 0.05
        card.layer.shadowRadius = 10
        card.layer.shadowOffset = CGSize(width: 0, height: 3)
        card.translatesAutoresizingMaskIntoConstraints = false
    }

    private func makeCardInnerStack(in card: UIView, spacing: CGFloat = 12) -> UIStackView {
        let m = ResponsiveMetrics.forView(view)
        let pad = max(12, m.cardPadding - 2)
        let stack = UIStackView()
        stack.axis = .vertical
        stack.alignment = .fill
        stack.spacing = spacing
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: pad),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -pad),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: pad),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -pad)
        ])
        return stack
    }

    private func makeMetricTile(caption: String, valueLabel: UILabel) -> UIView {
        let m = ResponsiveMetrics.forView(view)
        let tile = UIView()
        tile.backgroundColor = promoBg
        tile.layer.cornerRadius = 12
        tile.layer.borderWidth = 1
        tile.layer.borderColor = promoBorder.cgColor
        tile.translatesAutoresizingMaskIntoConstraints = false

        let cap = UILabel()
        cap.text = caption
        cap.font = ServiceTheme.boldFont(m.fontSize(10.5))
        cap.textColor = promoCaptionGray

        valueLabel.font = ServiceTheme.boldFont(m.fontSize(14))
        valueLabel.textColor = promoDark
        valueLabel.numberOfLines = 1
        valueLabel.adjustsFontSizeToFitWidth = true

        let s = UIStackView(arrangedSubviews: [cap, valueLabel])
        s.axis = .vertical
        s.spacing = 3
        s.translatesAutoresizingMaskIntoConstraints = false
        tile.addSubview(s)
        NSLayoutConstraint.activate([
            s.topAnchor.constraint(equalTo: tile.topAnchor, constant: 10),
            s.bottomAnchor.constraint(equalTo: tile.bottomAnchor, constant: -10),
            s.leadingAnchor.constraint(equalTo: tile.leadingAnchor, constant: 10),
            s.trailingAnchor.constraint(equalTo: tile.trailingAnchor, constant: -10)
        ])
        return tile
    }

    private func makePayBadge(_ text: String, tint: UIColor) -> UIView {
        let m = ResponsiveMetrics.forView(view)
        let lbl = UILabel()
        lbl.text = text
        lbl.font = ServiceTheme.boldFont(m.fontSize(11.5))
        lbl.textColor = tint
        lbl.textAlignment = .center
        lbl.backgroundColor = promoMapCardBg
        lbl.layer.cornerRadius = 8
        lbl.clipsToBounds = true
        lbl.translatesAutoresizingMaskIntoConstraints = false
        lbl.heightAnchor.constraint(equalToConstant: 32).isActive = true
        return lbl
    }

    private func stylePrimaryButton(_ button: PromoteGradientButton, title: String) {
        let m = ResponsiveMetrics.forView(view)
        button.setTitle(title, for: .normal)
        button.setTitleColor(.white, for: .normal)
        button.titleLabel?.font = ServiceTheme.boldFont(m.fontSize(14.5))
        button.titleLabel?.adjustsFontSizeToFitWidth = true
        button.titleLabel?.minimumScaleFactor = 0.80
        button.configureGradient(
            startColor: promoActionStart,
            endColor: promoActionEnd,
            disabledColor: UIColor(red: 203/255.0, green: 213/255.0, blue: 225/255.0, alpha: 1.0)
        )
        button.layer.cornerRadius = m.buttonCornerRadius
        button.contentEdgeInsets = UIEdgeInsets(top: 8, left: 10, bottom: 8, right: 10)
        button.translatesAutoresizingMaskIntoConstraints = false
        let hc = button.heightAnchor.constraint(equalToConstant: min(max(m.secondaryButtonHeight, 44), 50))
        hc.isActive = true
        primaryButtonHeightConstraints.append(hc)
    }

    private func styleOutlinedButton(
        _ button: UIButton,
        title: String,
        textColor: UIColor? = nil,
        borderColor: UIColor? = nil
    ) {
        let m = ResponsiveMetrics.forView(view)
        button.setTitle(title, for: .normal)
        button.setTitleColor(textColor ?? promoBlue, for: .normal)
        button.titleLabel?.font = ServiceTheme.semiBoldFont(m.fontSize(13.5))
        button.titleLabel?.adjustsFontSizeToFitWidth = true
        button.titleLabel?.minimumScaleFactor = 0.80
        button.backgroundColor = .white
        button.layer.cornerRadius = m.buttonCornerRadius
        button.layer.borderWidth = 1.0
        button.layer.borderColor = (borderColor ?? promoBlue).cgColor
        button.contentEdgeInsets = UIEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
        button.translatesAutoresizingMaskIntoConstraints = false
        let hc = button.heightAnchor.constraint(equalToConstant: min(max(m.secondaryButtonHeight, 44), 50))
        hc.isActive = true
        primaryButtonHeightConstraints.append(hc)
    }

    private func formatPrice(_ amount: Double, currency: String) -> String {
        if currency.uppercased() == "BRL" {
            return String(format: "R$ %.2f", amount)
        }
        return String(format: "%.2f %@", amount, currency.uppercased())
    }
}

// MARK: - Android 1.4.50 bg_action_gradient Button (#3F9CFF -> #66C8FA, disabled #CBD5E1)

final class PromoteGradientButton: UIButton {
    private let gradLayer = CAGradientLayer()
    private var startColor = UIColor(red: 63/255.0, green: 156/255.0, blue: 255/255.0, alpha: 1.0)
    private var endColor = UIColor(red: 102/255.0, green: 200/255.0, blue: 250/255.0, alpha: 1.0)
    private var disabledFillColor = UIColor(red: 203/255.0, green: 213/255.0, blue: 225/255.0, alpha: 1.0)

    override var isEnabled: Bool {
        didSet { updateColors() }
    }

    func configureGradient(startColor: UIColor, endColor: UIColor, disabledColor: UIColor) {
        self.startColor = startColor
        self.endColor = endColor
        self.disabledFillColor = disabledColor
        clipsToBounds = true
        if gradLayer.superlayer == nil {
            gradLayer.startPoint = CGPoint(x: 0.0, y: 0.5)
            gradLayer.endPoint = CGPoint(x: 1.0, y: 0.5)
            layer.insertSublayer(gradLayer, at: 0)
        }
        updateColors()
    }

    private func updateColors() {
        if isEnabled {
            gradLayer.colors = [startColor.cgColor, endColor.cgColor]
        } else {
            gradLayer.colors = [disabledFillColor.cgColor, disabledFillColor.cgColor]
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradLayer.frame = bounds
    }
}

// MARK: - 5th Screen / Dialog: 1:1 Android 1.4.50 dialog_promotion_cancel.xml

final class PromotionCancelDialogViewController: UIViewController {

    private let onConfirmCancel: () -> Void
    private let card = UIView()
    private let cardGradient = CAGradientLayer()
    private let primaryBtn = PromoteGradientButton(type: .system)
    private let secondaryBtn = PromoteGradientButton(type: .system)

    init(onConfirmCancel: @escaping () -> Void) {
        self.onConfirmCancel = onConfirmCancel
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        let m = ResponsiveMetrics.forView(view)
        view.backgroundColor = UIColor.black.withAlphaComponent(0.58)

        card.backgroundColor = UIColor(red: 0/255.0, green: 23/255.0, blue: 51/255.0, alpha: 1.0)
        card.layer.cornerRadius = 18
        card.layer.borderWidth = 1.0
        card.layer.borderColor = UIColor(red: 36/255.0, green: 104/255.0, blue: 198/255.0, alpha: 1.0).cgColor
        card.clipsToBounds = true
        card.translatesAutoresizingMaskIntoConstraints = false

        cardGradient.colors = [
            UIColor(red: 3/255.0, green: 39/255.0, blue: 94/255.0, alpha: 1.0).cgColor,
            UIColor(red: 0/255.0, green: 23/255.0, blue: 51/255.0, alpha: 1.0).cgColor,
            UIColor(red: 0/255.0, green: 16/255.0, blue: 35/255.0, alpha: 1.0).cgColor
        ]
        cardGradient.startPoint = CGPoint(x: 0.0, y: 0.0)
        cardGradient.endPoint = CGPoint(x: 1.0, y: 1.0)
        card.layer.insertSublayer(cardGradient, at: 0)
        view.addSubview(card)

        let stack = UIStackView()
        stack.axis = .vertical
        stack.alignment = .fill
        stack.spacing = m.sectionSpacing
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)

        let logoWrap = UIView()
        let logoView = ServiceAppLogoBadgeView()
        logoView.translatesAutoresizingMaskIntoConstraints = false
        logoWrap.addSubview(logoView)
        NSLayoutConstraint.activate([
            logoView.topAnchor.constraint(equalTo: logoWrap.topAnchor),
            logoView.bottomAnchor.constraint(equalTo: logoWrap.bottomAnchor),
            logoView.centerXAnchor.constraint(equalTo: logoWrap.centerXAnchor),
            logoView.widthAnchor.constraint(equalToConstant: 52),
            logoView.heightAnchor.constraint(equalToConstant: 52)
        ])
        stack.addArrangedSubview(logoWrap)

        let titleLbl = UILabel()
        titleLbl.text = NSLocalizedString("Anulować nieopłaconą promocję?", comment: "")
        titleLbl.font = ServiceTheme.boldFont(m.fontSize(18))
        titleLbl.textColor = UIColor(red: 244/255.0, green: 247/255.0, blue: 255/255.0, alpha: 1.0)
        titleLbl.textAlignment = .center
        titleLbl.numberOfLines = 0
        stack.addArrangedSubview(titleLbl)

        let bodyLbl = UILabel()
        bodyLbl.text = NSLocalizedString("Jeśli anulujesz nieopłaconą płatność, bieżąca kampania zostanie wycofana i będziesz mógł zmienić usługę, zasięg lub liczbę odbiorców.", comment: "")
        bodyLbl.font = ServiceTheme.regularFont(m.fontSize(13))
        bodyLbl.textColor = UIColor(red: 227/255.0, green: 236/255.0, blue: 255/255.0, alpha: 1.0)
        bodyLbl.textAlignment = .center
        bodyLbl.numberOfLines = 0
        stack.addArrangedSubview(bodyLbl)

        let divider = UIView()
        divider.backgroundColor = UIColor(red: 12/255.0, green: 48/255.0, blue: 86/255.0, alpha: 1.0)
        divider.translatesAutoresizingMaskIntoConstraints = false
        divider.heightAnchor.constraint(equalToConstant: 1).isActive = true
        stack.addArrangedSubview(divider)

        primaryBtn.setTitle(NSLocalizedString("Anuluj płatność i zmień promocję", comment: ""), for: .normal)
        primaryBtn.setTitleColor(.white, for: .normal)
        primaryBtn.titleLabel?.font = ServiceTheme.boldFont(m.fontSize(14))
        primaryBtn.titleLabel?.numberOfLines = 2
        primaryBtn.titleLabel?.textAlignment = .center
        primaryBtn.configureGradient(
            startColor: UIColor(red: 0/255.0, green: 94/255.0, blue: 230/255.0, alpha: 1.0),
            endColor: UIColor(red: 0/255.0, green: 64/255.0, blue: 175/255.0, alpha: 1.0),
            disabledColor: UIColor(red: 226/255.0, green: 226/255.0, blue: 226/255.0, alpha: 1.0)
        )
        primaryBtn.layer.cornerRadius = 7
        primaryBtn.layer.borderWidth = 1.0
        primaryBtn.layer.borderColor = UIColor(red: 28/255.0, green: 134/255.0, blue: 255/255.0, alpha: 1.0).cgColor
        primaryBtn.contentEdgeInsets = UIEdgeInsets(top: 12, left: 14, bottom: 12, right: 14)
        primaryBtn.heightAnchor.constraint(greaterThanOrEqualToConstant: m.secondaryButtonHeight).isActive = true
        primaryBtn.addTarget(self, action: #selector(confirmTapped), for: .touchUpInside)
        stack.addArrangedSubview(primaryBtn)

        secondaryBtn.setTitle(NSLocalizedString("Anuluj", comment: ""), for: .normal)
        secondaryBtn.setTitleColor(UIColor(red: 207/255.0, green: 220/255.0, blue: 244/255.0, alpha: 1.0), for: .normal)
        secondaryBtn.titleLabel?.font = ServiceTheme.mediumFont(m.fontSize(14))
        secondaryBtn.configureGradient(
            startColor: UIColor(red: 3/255.0, green: 26/255.0, blue: 58/255.0, alpha: 1.0),
            endColor: UIColor(red: 0/255.0, green: 17/255.0, blue: 43/255.0, alpha: 1.0),
            disabledColor: UIColor(red: 3/255.0, green: 26/255.0, blue: 58/255.0, alpha: 1.0)
        )
        secondaryBtn.layer.cornerRadius = 7
        secondaryBtn.layer.borderWidth = 1.0
        secondaryBtn.layer.borderColor = UIColor(red: 21/255.0, green: 60/255.0, blue: 117/255.0, alpha: 1.0).cgColor
        secondaryBtn.heightAnchor.constraint(equalToConstant: m.secondaryButtonHeight).isActive = true
        secondaryBtn.addTarget(self, action: #selector(dismissTapped), for: .touchUpInside)
        stack.addArrangedSubview(secondaryBtn)

        NSLayoutConstraint.activate([
            card.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            card.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: m.wideHorizontalMargin),
            card.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -m.wideHorizontalMargin),

            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: m.cardPadding + 4),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -(m.cardPadding + 4)),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: m.cardPadding + 2),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -(m.cardPadding + 2))
        ])
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        cardGradient.frame = card.bounds
    }

    @objc private func confirmTapped() {
        dismiss(animated: true) {
            self.onConfirmCancel()
        }
    }

    @objc private func dismissTapped() {
        dismiss(animated: true)
    }
}

// MARK: - Add Promote button to existing MyServicesViewController
extension MyServicesViewController {
    func addPromoteButton() {
        let promoteButton = UIBarButtonItem(title: NSLocalizedString("Promote", comment: ""), style: .plain, target: self, action: #selector(promoteTapped))
        promoteButton.tintColor = ServiceTheme.androidMain
        navigationItem.rightBarButtonItems?.append(promoteButton)
    }

    @objc func promoteTapped() {
        PromoteCoordinator.launchPromoteFlow(from: self)
    }

    @objc func dynamicMapTapped() {
        PromoteCoordinator.launchDynamicMap(from: self)
    }
}
