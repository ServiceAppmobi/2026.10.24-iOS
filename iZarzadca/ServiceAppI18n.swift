//
//  ServiceAppI18n.swift
//  ServiceApp (iOS 15+, Swift 5 — 1:1 Android Full 14-Language i18n Parity)
//
//  Languages matching Android 1.4.50:
//  en, pl, de, es, fr, pt, nl, it, ru, tr, ja, zh-Hans, zh-Hant, uk
//

import Foundation

enum ServiceAppI18n {

    struct AppLanguage: Equatable {
        let code: String
        let nativeName: String
        let englishName: String
        let speechBCP47: String
    }

    static let languageDidChangeNotification = Notification.Name("ServiceAppLanguageDidChange")
    private static let preferredLanguageStorageKey = "serviceapp_notification_language"

    /// Supported application & notification languages, sorted alphabetically by English name.
    static let supportedLanguages: [AppLanguage] = [
        AppLanguage(code: "zh-Hans", nativeName: "简体中文", englishName: "Chinese (Simplified)", speechBCP47: "zh-CN"),
        AppLanguage(code: "zh-Hant", nativeName: "繁體中文", englishName: "Chinese (Traditional)", speechBCP47: "zh-TW"),
        AppLanguage(code: "nl", nativeName: "Nederlands", englishName: "Dutch", speechBCP47: "nl-NL"),
        AppLanguage(code: "en", nativeName: "English", englishName: "English", speechBCP47: "en-US"),
        AppLanguage(code: "fr", nativeName: "Français", englishName: "French", speechBCP47: "fr-FR"),
        AppLanguage(code: "de", nativeName: "Deutsch", englishName: "German", speechBCP47: "de-DE"),
        AppLanguage(code: "it", nativeName: "Italiano", englishName: "Italian", speechBCP47: "it-IT"),
        AppLanguage(code: "ja", nativeName: "日本語", englishName: "Japanese", speechBCP47: "ja-JP"),
        AppLanguage(code: "pl", nativeName: "Polski", englishName: "Polish", speechBCP47: "pl-PL"),
        AppLanguage(code: "pt", nativeName: "Português (Brasil)", englishName: "Portuguese", speechBCP47: "pt-BR"),
        AppLanguage(code: "ru", nativeName: "Русский", englishName: "Russian", speechBCP47: "ru-RU"),
        AppLanguage(code: "es", nativeName: "Español", englishName: "Spanish", speechBCP47: "es-ES"),
        AppLanguage(code: "tr", nativeName: "Türkçe", englishName: "Turkish", speechBCP47: "tr-TR"),
        AppLanguage(code: "uk", nativeName: "Українська", englishName: "Ukrainian", speechBCP47: "uk-UA")
    ]

    static var preferredNotificationLanguageCode: String {
        get {
            if let saved = UserDefaults.standard.string(forKey: preferredLanguageStorageKey),
               supportedLanguages.contains(where: { $0.code == saved }) {
                return saved
            }
            return systemDetectedLanguageCode
        }
        set {
            guard supportedLanguages.contains(where: { $0.code == newValue }) else { return }
            UserDefaults.standard.set(newValue, forKey: preferredLanguageStorageKey)
            UserDefaults.standard.set([newValue], forKey: "AppleLanguages")
            NotificationCenter.default.post(name: languageDidChangeNotification, object: newValue)
        }
    }

    static var systemDetectedLanguageCode: String {
        let preferred = Locale.preferredLanguages.first?.lowercased() ?? "en"
        if preferred.hasPrefix("zh-hant") || preferred.hasPrefix("zh-tw") || preferred.hasPrefix("zh-hk") || preferred.hasPrefix("zh-mo") {
            return "zh-Hant"
        }
        if preferred.hasPrefix("zh") { return "zh-Hans" }
        if preferred.hasPrefix("de") { return "de" }
        if preferred.hasPrefix("pl") { return "pl" }
        if preferred.hasPrefix("es") { return "es" }
        if preferred.hasPrefix("fr") { return "fr" }
        if preferred.hasPrefix("pt") { return "pt" }
        if preferred.hasPrefix("nl") { return "nl" }
        if preferred.hasPrefix("it") { return "it" }
        if preferred.hasPrefix("ru") { return "ru" }
        if preferred.hasPrefix("tr") { return "tr" }
        if preferred.hasPrefix("ja") { return "ja" }
        if preferred.hasPrefix("uk") { return "uk" }
        // Unsupported system languages fall back to English
        return "en"
    }

    static var currentLanguageCode: String {
        preferredNotificationLanguageCode
    }

    static var currentLanguage: AppLanguage {
        let code = currentLanguageCode
        return supportedLanguages.first(where: { $0.code == code }) ?? supportedLanguages[0]
    }

    static func speechLocale(for code: String? = nil) -> String {
        let target = code ?? currentLanguageCode
        if let exact = supportedLanguages.first(where: { $0.code == target }) {
            return exact.speechBCP47
        }
        let lower = target.lowercased()
        if lower.hasPrefix("pt") { return "pt-BR" }
        if lower.hasPrefix("es") { return "es-ES" }
        if lower.hasPrefix("de") { return "de-DE" }
        if lower.hasPrefix("pl") { return "pl-PL" }
        if lower.hasPrefix("fr") { return "fr-FR" }
        if lower.hasPrefix("it") { return "it-IT" }
        if lower.hasPrefix("nl") { return "nl-NL" }
        if lower.hasPrefix("ru") { return "ru-RU" }
        if lower.hasPrefix("tr") { return "tr-TR" }
        if lower.hasPrefix("ja") { return "ja-JP" }
        if lower.hasPrefix("zh-hant") || lower.hasPrefix("zh-tw") { return "zh-TW" }
        if lower.hasPrefix("zh") { return "zh-CN" }
        if lower.hasPrefix("uk") { return "uk-UA" }
        return "en-US"
    }

    static func localizedBundleString(forKey key: String, fallback: String? = nil) -> String {
        let code = currentLanguageCode
        if let path = Bundle.main.path(forResource: code, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            let val = bundle.localizedString(forKey: key, value: "\u{0000}", table: nil)
            if val != "\u{0000}" { return val }
        }
        if let enPath = Bundle.main.path(forResource: "en", ofType: "lproj"),
           let enBundle = Bundle(path: enPath) {
            let val = enBundle.localizedString(forKey: key, value: fallback ?? key, table: nil)
            return val
        }
        return fallback ?? key
    }

    static func tr(_ key: String) -> String {
        return tr(key, in: currentLanguageCode)
    }

    static func tr(_ key: String, in languageCode: String) -> String {
        if let map = table[key] {
            if let exact = map[languageCode] { return exact }
            if languageCode == "zh-Hant", let simp = map["zh-Hans"] { return simp }
            return map["en"] ?? key
        }
        return localizedBundleString(forKey: key)
    }

    private static let table: [String: [String: String]] = [
        // MARK: - Core ServiceApp Popup / Loading / Common
        "loading_title": [
            "en": "Loading", "pl": "Ładowanie", "de": "Laden", "es": "Cargando",
            "fr": "Chargement", "pt": "Carregando", "nl": "Laden", "it": "Caricamento",
            "ru": "Загрузка", "tr": "Yükleniyor", "ja": "読み込み中",
            "zh-Hans": "加载中", "zh-Hant": "載入中", "uk": "Завантаження"
        ],
        "please_wait": [
            "en": "Please wait", "pl": "Proszę czekać", "de": "Bitte warten", "es": "Por favor espere",
            "fr": "Veuillez patienter", "pt": "Aguarde", "nl": "Even geduld", "it": "Attendere prego",
            "ru": "Пожалуйста, подождите", "tr": "Lütfen bekleyin", "ja": "お待ちください",
            "zh-Hans": "请稍候", "zh-Hant": "請稍候", "uk": "Будь ласка, зачекайте"
        ],
        "message_title": [
            "en": "Message", "pl": "Komunikat", "de": "Nachricht", "es": "Mensaje",
            "fr": "Message", "pt": "Mensagem", "nl": "Bericht", "it": "Messaggio",
            "ru": "Сообщение", "tr": "Mesaj", "ja": "メッセージ",
            "zh-Hans": "消息", "zh-Hant": "訊息", "uk": "Повідомлення"
        ],
        "ok": [
            "en": "OK", "pl": "OK", "de": "OK", "es": "OK",
            "fr": "OK", "pt": "OK", "nl": "OK", "it": "OK",
            "ru": "ОК", "tr": "Tamam", "ja": "OK",
            "zh-Hans": "确定", "zh-Hant": "確定", "uk": "ОК"
        ],
        "cancel": [
            "en": "Cancel", "pl": "Anuluj", "de": "Abbrechen", "es": "Cancelar",
            "fr": "Annuler", "pt": "Cancelar", "nl": "Annuleren", "it": "Annulla",
            "ru": "Отмена", "tr": "İptal", "ja": "キャンセル",
            "zh-Hans": "取消", "zh-Hant": "取消", "uk": "Скасувати"
        ],
        "continue_btn": [
            "en": "Continue", "pl": "Kontynuuj", "de": "Weiter", "es": "Continuar",
            "fr": "Continuer", "pt": "Continuar", "nl": "Doorgaan", "it": "Continua",
            "ru": "Продолжить", "tr": "Devam et", "ja": "続ける",
            "zh-Hans": "继续", "zh-Hant": "繼續", "uk": "Продовжити"
        ],
        "amount_label": [
            "en": "Amount", "pl": "Kwota", "de": "Betrag", "es": "Importe",
            "fr": "Montant", "pt": "Valor", "nl": "Bedrag", "it": "Importo",
            "ru": "Сумма", "tr": "Tutar", "ja": "金額",
            "zh-Hans": "金额", "zh-Hant": "金額", "uk": "Сума"
        ],

        "quotes_title": [
            "en": "Offers & Quotes", "pl": "Oferty i wyceny", "de": "Angebote & Kostenvoranschläge",
            "es": "Ofertas y presupuestos", "fr": "Offres et devis", "pt": "Ofertas e orçamentos",
            "nl": "Offertes en prijsopgaven", "it": "Offerte e preventivi", "ru": "Предложения и сметы",
            "tr": "Teklifler ve fiyat teklifleri", "ja": "オファーと見積もり",
            "zh-Hans": "服务报价", "zh-Hant": "服務報價", "uk": "Пропозиції та кошториси"
        ],
        "quotes_price_country": [
            "en": "Final price shown by Stripe", "pl": "Końcowa kwota widoczna w Stripe", "de": "Endbetrag wird in Stripe angezeigt",
            "es": "Importe final mostrado en Stripe", "fr": "Montant final affiché par Stripe", "pt": "Valor final exibido pelo Stripe",
            "nl": "Eindbedrag weergegeven door Stripe", "it": "Importo finale mostrato da Stripe", "ru": "Итоговая сумма отображается в Stripe",
            "tr": "Son tutar Stripe üzerinde gösterilir", "ja": "最終金額はStripeに表示されます",
            "zh-Hans": "最终金额将在 Stripe 中显示", "zh-Hant": "最終金額將在 Stripe 中顯示", "uk": "Підсумкова сума відображається у Stripe"
        ],
        "quotes_price_shown": [
            "en": "Amount shown by Stripe", "pl": "Kwota wyświetlana przez Stripe", "de": "Der von Stripe angezeigte Betrag",
            "es": "Importe mostrado por Stripe", "fr": "Montant affiché par Stripe", "pt": "Valor exibido pelo Stripe",
            "nl": "Bedrag weergegeven door Stripe", "it": "Importo mostrato da Stripe", "ru": "Сумма, показанная Stripe",
            "tr": "Stripe tarafından gösterilen tutar", "ja": "Stripe に表示される金額",
            "zh-Hans": "Stripe 显示的金额", "zh-Hant": "Stripe 顯示的金額", "uk": "Сума, показана Stripe"
        ],
        "quotes_tax_exclusive": [
            "en": "Package prices exclude VAT, sales tax or GST. Applicable taxes are added separately.",
            "pl": "Ceny pakietów nie obejmują VAT ani podatku od sprzedaży lub GST. Należne podatki są doliczane osobno.",
            "de": "Paketpreise verstehen sich ohne MwSt., Umsatzsteuer oder GST. Anwendbare Steuern werden separat berechnet.",
            "es": "Los precios no incluyen IVA ni impuestos sobre ventas o GST. Los impuestos aplicables se añaden por separado.",
            "fr": "Les prix excluent la TVA, les taxes de vente ou la GST. Les taxes applicables sont ajoutées séparément.",
            "pt": "Os preços não incluem IVA, imposto sobre vendas ou GST. Os impostos aplicáveis são adicionados separadamente.",
            "nl": "Pakketprijzen zijn exclusief btw, omzetbelasting of GST. Toepasselijke belastingen worden apart toegevoegd.",
            "it": "I prezzi escludono IVA, imposte sulle vendite o GST. Le imposte applicabili vengono aggiunte separatamente.",
            "ru": "Цены не включают НДС, налог с продаж или GST. Применимые налоги добавляются отдельно.",
            "tr": "Paket fiyatlarına KDV, satış vergisi veya GST dahil değildir. Uygulanan vergiler ayrıca eklenir.",
            "ja": "パッケージ価格にはVAT、売上税、GSTは含まれません。該当する税金は別途加算されます。",
            "zh-Hans": "套餐价格不含增值税、销售税或GST。适用税费将另行添加。",
            "zh-Hant": "套裝價格不含增值稅、銷售稅或GST。適用稅費將另行加收。",
            "uk": "Ціни пакетів не включають ПДВ, податок з продажу або GST. Застосовні податки додаються окремо."
        ],

        // MARK: - Opinions / Feedback
        "opinions_count_header": [
            "en": "Feedback (%d)", "pl": "Opinie (%d)", "de": "Bewertungen (%d)", "es": "Comentarios (%d)",
            "fr": "Avis (%d)", "pt": "Avaliações (%d)", "nl": "Beoordelingen (%d)", "it": "Recensioni (%d)",
            "ru": "Отзывы (%d)", "tr": "Yorumlar (%d)", "ja": "評価 (%d)",
            "zh-Hans": "评价 (%d)", "zh-Hant": "評價 (%d)", "uk": "Відгуки (%d)"
        ],
        "opinions_word": [
            "en": "reviews", "pl": "opinii", "de": "Bewertungen", "es": "opiniones",
            "fr": "avis", "pt": "avaliações", "nl": "beoordelingen", "it": "recensioni",
            "ru": "отзывов", "tr": "yorum", "ja": "件の評価",
            "zh-Hans": "条评价", "zh-Hant": "則評價", "uk": "відгуків"
        ],
        "no_opinions_empty": [
            "en": "This service provider has no feedback yet.",
            "pl": "Wykonawca nie ma wystawionych żadnych opinii.",
            "de": "Dieser Dienstleister hat noch keine Bewertungen.",
            "es": "Este proveedor aún no tiene comentarios.",
            "fr": "Ce prestataire n'a encore aucun avis.",
            "pt": "Este prestador ainda não possui avaliações.",
            "nl": "Deze dienstverlener heeft nog geen beoordelingen.",
            "it": "Questo fornitore non ha ancora recensioni.",
            "ru": "У этого исполнителя пока нет отзывов.",
            "tr": "Bu hizmet sağlayıcının henüz yorumu yok.",
            "ja": "この業者にはまだ評価がありません。",
            "zh-Hans": "该服务商暂无评价。",
            "zh-Hant": "該服務商暫無評價。",
            "uk": "У цього виконавця ще немає відгуків."
        ],

        // MARK: - Re-request Screen
        "rerequest_title": [
            "en": "Re-request", "pl": "Zapytaj ponownie", "de": "Erneut anfragen", "es": "Volver a solicitar",
            "fr": "Redemander", "pt": "Solicitar novamente", "nl": "Opnieuw aanvragen", "it": "Richiedi di nuovo",
            "ru": "Запросить снова", "tr": "Tekrar iste", "ja": "再リクエスト",
            "zh-Hans": "重新请求", "zh-Hant": "重新請求", "uk": "Запитати знову"
        ],
        "start_date": [
            "en": "Start date", "pl": "Data rozpoczęcia", "de": "Startdatum", "es": "Fecha de inicio",
            "fr": "Date de début", "pt": "Data de início", "nl": "Startdatum", "it": "Data di inizio",
            "ru": "Дата начала", "tr": "Başlangıç tarihi", "ja": "開始日",
            "zh-Hans": "开始日期", "zh-Hant": "開始日期", "uk": "Дата початку"
        ],
        "end_date": [
            "en": "End date", "pl": "Data zakończenia", "de": "Enddatum", "es": "Fecha de fin",
            "fr": "Date de fin", "pt": "Data de término", "nl": "Einddatum", "it": "Data di fine",
            "ru": "Дата окончания", "tr": "Bitiş tarihi", "ja": "終了日",
            "zh-Hans": "结束日期", "zh-Hant": "結束日期", "uk": "Дата завершення"
        ],
        "hour_label": [
            "en": "Hour", "pl": "Godzina", "de": "Uhrzeit", "es": "Hora",
            "fr": "Heure", "pt": "Hora", "nl": "Uur", "it": "Ora",
            "ru": "Время", "tr": "Saat", "ja": "時刻",
            "zh-Hans": "时间", "zh-Hant": "時間", "uk": "Година"
        ],
        "today_label": [
            "en": "Today", "pl": "Dzisiaj", "de": "Heute", "es": "Hoy",
            "fr": "Aujourd'hui", "pt": "Hoje", "nl": "Vandaag", "it": "Oggi",
            "ru": "Сегодня", "tr": "Bugün", "ja": "今日",
            "zh-Hans": "今天", "zh-Hant": "今天", "uk": "Сьогодні"
        ],
        "now_label": [
            "en": "Now", "pl": "Teraz", "de": "Jetzt", "es": "Ahora",
            "fr": "Maintenant", "pt": "Agora", "nl": "Nu", "it": "Adesso",
            "ru": "Сейчас", "tr": "Şimdi", "ja": "今",
            "zh-Hans": "现在", "zh-Hant": "現在", "uk": "Зараз"
        ],
        "select_date": [
            "en": "Select date", "pl": "Wybierz datę", "de": "Datum auswählen", "es": "Seleccionar fecha",
            "fr": "Sélectionner une date", "pt": "Selecionar data", "nl": "Datum selecteren", "it": "Seleziona data",
            "ru": "Выберите дату", "tr": "Tarih seçin", "ja": "日付を選択",
            "zh-Hans": "选择日期", "zh-Hant": "選擇日期", "uk": "Виберіть дату"
        ],
        "select_time": [
            "en": "Select time", "pl": "Wybierz godzinę", "de": "Uhrzeit auswählen", "es": "Seleccionar hora",
            "fr": "Sélectionner l'heure", "pt": "Selecionar hora", "nl": "Tijd selecteren", "it": "Seleziona ora",
            "ru": "Выберите время", "tr": "Saat seçin", "ja": "時刻を選択",
            "zh-Hans": "选择时间", "zh-Hant": "選擇時間", "uk": "Виберіть час"
        ],
        "rerequest_placeholder": [
            "en": "Briefly describe the reason for the service request",
            "pl": "Opisz krótko powód zamówienia usługi",
            "de": "Beschreiben Sie kurz den Grund der Serviceanfrage",
            "es": "Describe brevemente el motivo de la solicitud de servicio",
            "fr": "Décrivez brièvement le motif de la demande de service",
            "pt": "Descreva brevemente o motivo da solicitação de serviço",
            "nl": "Beschrijf kort de reden van uw serviceaanvraag",
            "it": "Descrivi brevemente il motivo della richiesta di servizio",
            "ru": "Кратко опишите причину заказа услуги",
            "tr": "Hizmet talebinin nedenini kısaca açıklayın",
            "ja": "サービス依頼の理由を簡潔に記入してください",
            "zh-Hans": "请简要描述服务请求原因",
            "zh-Hant": "請簡要描述服務請求原因",
            "uk": "Коротко опишіть причину замовлення послуги"
        ],

        // MARK: - Map Route
        "show_route": [
            "en": "Show route on map", "pl": "Pokaż trasę na mapie", "de": "Route auf der Karte anzeigen",
            "es": "Mostrar ruta en el mapa", "fr": "Afficher l'itinéraire sur la carte",
            "pt": "Mostrar rota no mapa", "nl": "Route op kaart tonen", "it": "Mostra percorso sulla mappa",
            "ru": "Показать маршрут на карте", "tr": "Haritada rotayı göster", "ja": "地図でルートを表示",
            "zh-Hans": "在地图上显示路线", "zh-Hant": "在地圖上顯示路線", "uk": "Показати маршрут на карті"
        ],

        // MARK: - PIX BR & Stripe Payment
        "choose_payment_method": [
            "en": "Choose payment method", "pl": "Wybierz metodę płatności", "de": "Zahlungsmethode wählen",
            "es": "Elige el método de pago", "fr": "Choisissez le mode de paiement",
            "pt": "Escolha a forma de pagamento", "nl": "Kies betaalmethode", "it": "Scegli il metodo di pagamento",
            "ru": "Выберите способ оплаты", "tr": "Ödeme yöntemini seçin", "ja": "お支払い方法を選択",
            "zh-Hans": "选择支付方式", "zh-Hant": "選擇付款方式", "uk": "Виберіть спосіб оплати"
        ],
        "pay_with_pix": [
            "en": "Pay with PIX (Instant — Brazil)", "pl": "Zapłać przez PIX (Brazylia)",
            "de": "Mit PIX zahlen (Brasilien)", "es": "Pagar con PIX (Brasil)",
            "fr": "Payer par PIX (Brésil)", "pt": "Pagar com PIX (Instantâneo)",
            "nl": "Betalen met PIX (Brazilië)", "it": "Paga con PIX (Brasile)",
            "ru": "Оплатить через PIX (Бразилия)", "tr": "PIX ile öde (Brezilya)",
            "ja": "PIXで支払う（ブラジル）", "zh-Hans": "使用 PIX 支付（巴西）",
            "zh-Hant": "使用 PIX 付款（巴西）", "uk": "Оплатити через PIX (Бразилія)"
        ],
        "pay_with_card": [
            "en": "Pay with Card (Stripe)", "pl": "Zapłać kartą (Stripe)", "de": "Mit Karte zahlen (Stripe)",
            "es": "Pagar con tarjeta (Stripe)", "fr": "Payer par carte (Stripe)",
            "pt": "Pagar com Cartão (Stripe)", "nl": "Betalen met kaart (Stripe)", "it": "Paga con carta (Stripe)",
            "ru": "Оплатить картой (Stripe)", "tr": "Kartla öde (Stripe)", "ja": "カードで支払う (Stripe)",
            "zh-Hans": "使用银行卡支付 (Stripe)", "zh-Hant": "使用信用卡付款 (Stripe)", "uk": "Оплатити карткою (Stripe)"
        ],
        "pix_payer_title": [
            "en": "PIX Payer Details", "pl": "Dane płatnika PIX", "de": "PIX-Zahlerdaten",
            "es": "Datos del pagador PIX", "fr": "Coordonnées du payeur PIX",
            "pt": "Dados do pagador PIX", "nl": "PIX-betalergegevens", "it": "Dati pagatore PIX",
            "ru": "Данные плательщика PIX", "tr": "PIX Ödeme Bilgileri", "ja": "PIX支払者情報",
            "zh-Hans": "PIX 付款人信息", "zh-Hant": "PIX 付款人資訊", "uk": "Дані платника PIX"
        ],
        "pix_payer_subtitle": [
            "en": "Enter your full name, email and valid Brazilian CPF or CNPJ to generate the PIX QR code.",
            "pl": "Podaj imię i nazwisko, e-mail oraz ważny numer CPF lub CNPJ, aby wygenerować kod QR PIX.",
            "de": "Geben Sie Namen, E-Mail und gültige brasilianische CPF oder CNPJ ein, um den PIX-QR-Code zu erzeugen.",
            "es": "Ingresa tu nombre completo, correo electrónico y un CPF o CNPJ válido para generar el código QR PIX.",
            "fr": "Saisissez votre nom complet, votre e-mail et un CPF ou CNPJ brésilien valide pour générer le QR code PIX.",
            "pt": "Informe seu nome completo, e-mail e um CPF ou CNPJ válido para gerar o código QR PIX.",
            "nl": "Voer uw volledige naam, e-mail en geldige Braziliaanse CPF of CNPJ in voor de PIX QR-code.",
            "it": "Inserisci nome completo, email e un CPF o CNPJ brasiliano valido per generare il codice QR PIX.",
            "ru": "Введите полное имя, e-mail и действующий бразильский CPF или CNPJ для создания QR-кода PIX.",
            "tr": "PIX QR kodunu oluşturmak için adınızı, e-postanızı ve geçerli CPF veya CNPJ numaranızı girin.",
            "ja": "PIX QRコードを生成するには、氏名・メール・有効なブラジルCPFまたはCNPJを入力してください。",
            "zh-Hans": "请输入您的全名、电子邮箱和有效的巴西 CPF 或 CNPJ 以生成 PIX 二维码。",
            "zh-Hant": "請輸入您的全名、電子郵件及有效的巴西 CPF 或 CNPJ 以產生 PIX QR 碼。",
            "uk": "Введіть повне ім'я, e-mail та дійсний бразильський CPF або CNPJ для створення QR-коду PIX."
        ],
        "pix_full_name": [
            "en": "Full name", "pl": "Imię i nazwisko", "de": "Vollständiger Name", "es": "Nombre completo",
            "fr": "Nom complet", "pt": "Nome completo", "nl": "Volledige naam", "it": "Nome completo",
            "ru": "Полное имя", "tr": "Ad Soyad", "ja": "氏名",
            "zh-Hans": "全名", "zh-Hant": "全名", "uk": "Повне ім'я"
        ],
        "pix_email": [
            "en": "Email address", "pl": "Adres e-mail", "de": "E-Mail-Adresse", "es": "Correo electrónico",
            "fr": "Adresse e-mail", "pt": "E-mail", "nl": "E-mailadres", "it": "Indirizzo e-mail",
            "ru": "Электронная почта", "tr": "E-posta adresi", "ja": "メールアドレス",
            "zh-Hans": "电子邮箱", "zh-Hant": "電子郵件", "uk": "Електронна пошта"
        ],
        "pix_tax_id": [
            "en": "CPF (11 digits) or CNPJ (14 digits)", "pl": "CPF (11 cyfr) lub CNPJ (14 cyfr)",
            "de": "CPF (11 Ziffern) oder CNPJ (14 Ziffern)", "es": "CPF (11 dígitos) o CNPJ (14 dígitos)",
            "fr": "CPF (11 chiffres) ou CNPJ (14 chiffres)", "pt": "CPF (11 dígitos) ou CNPJ (14 dígitos)",
            "nl": "CPF (11 cijfers) of CNPJ (14 cijfers)", "it": "CPF (11 cifre) o CNPJ (14 cifre)",
            "ru": "CPF (11 цифр) или CNPJ (14 цифр)", "tr": "CPF (11 hane) veya CNPJ (14 hane)",
            "ja": "CPF（11桁）またはCNPJ（14桁）", "zh-Hans": "CPF（11位）或 CNPJ（14位）",
            "zh-Hant": "CPF（11位）或 CNPJ（14位）", "uk": "CPF (11 цифр) або CNPJ (14 цифр)"
        ],
        "pix_invalid_tax_id": [
            "en": "Please enter a valid CPF or CNPJ.", "pl": "Wprowadź poprawny numer CPF lub CNPJ.",
            "de": "Bitte geben Sie eine gültige CPF oder CNPJ ein.", "es": "Ingresa un CPF o CNPJ válido.",
            "fr": "Veuillez saisir un CPF ou CNPJ valide.", "pt": "Informe um CPF ou CNPJ válido.",
            "nl": "Voer een geldige CPF of CNPJ in.", "it": "Inserisci un CPF o CNPJ valido.",
            "ru": "Введите действительный CPF или CNPJ.", "tr": "Lütfen geçerli bir CPF veya CNPJ girin.",
            "ja": "有効なCPFまたはCNPJを入力してください。", "zh-Hans": "请输入有效的 CPF 或 CNPJ。",
            "zh-Hant": "請輸入有效的 CPF 或 CNPJ。", "uk": "Введіть дійсний CPF або CNPJ."
        ],
        "pix_invalid_payer": [
            "en": "Please enter your full name and a valid email address.",
            "pl": "Wprowadź imię i nazwisko oraz poprawny adres e-mail.",
            "de": "Bitte geben Sie Ihren vollständigen Namen und eine gültige E-Mail-Adresse ein.",
            "es": "Ingresa tu nombre completo y un correo electrónico válido.",
            "fr": "Veuillez saisir votre nom complet et une adresse e-mail valide.",
            "pt": "Informe seu nome completo e um e-mail válido.",
            "nl": "Voer uw volledige naam en een geldig e-mailadres in.",
            "it": "Inserisci nome completo e un'email valida.",
            "ru": "Введите полное имя и корректный адрес электронной почты.",
            "tr": "Lütfen adınızı ve geçerli bir e-posta adresi girin.",
            "ja": "氏名と有効なメールアドレスを入力してください。",
            "zh-Hans": "请输入您的全名和有效的电子邮箱。",
            "zh-Hant": "請輸入您的全名與有效的電子郵件。",
            "uk": "Введіть повне ім'я та коректну електронну пошту."
        ],
        "pix_generate_qr": [
            "en": "Generate PIX QR Code", "pl": "Wygeneruj kod QR PIX", "de": "PIX-QR-Code generieren",
            "es": "Generar código QR PIX", "fr": "Générer le QR code PIX", "pt": "Gerar Código QR PIX",
            "nl": "PIX QR-code genereren", "it": "Genera codice QR PIX", "ru": "Создать QR-код PIX",
            "tr": "PIX QR Kodu Oluştur", "ja": "PIX QRコードを生成",
            "zh-Hans": "生成 PIX 二维码", "zh-Hant": "產生 PIX QR 碼", "uk": "Створити QR-код PIX"
        ],
        "pix_qr_title": [
            "en": "Scan or Copy PIX Code", "pl": "Zeskanuj lub skopiuj kod PIX", "de": "PIX-Code scannen oder kopieren",
            "es": "Escanea o copia el código PIX", "fr": "Scannez ou copiez le code PIX", "pt": "Escaneie ou copie o código PIX",
            "nl": "Scan of kopieer PIX-code", "it": "Scansiona o copia il codice PIX", "ru": "Сканируйте или скопируйте код PIX",
            "tr": "PIX Kodunu Tara veya Kopyala", "ja": "PIXコードをスキャンまたはコピー",
            "zh-Hans": "扫描或复制 PIX 支付码", "zh-Hant": "掃描或複製 PIX 付款碼", "uk": "Скануйте або скопіюйте код PIX"
        ],
        "pix_copy_code": [
            "en": "Copy PIX Code (Copia e Cola)", "pl": "Kopiuj kod PIX (Copia e Cola)",
            "de": "PIX-Code kopieren (Copia e Cola)", "es": "Copiar código PIX (Copia e Cola)",
            "fr": "Copier le code PIX (Copia e Cola)", "pt": "Copiar código PIX (Copia e Cola)",
            "nl": "PIX-code kopiëren (Copia e Cola)", "it": "Copia codice PIX (Copia e Cola)",
            "ru": "Скопировать код PIX (Copia e Cola)", "tr": "PIX Kodunu Kopyala (Copia e Cola)",
            "ja": "PIXコードをコピー", "zh-Hans": "复制 PIX 代码", "zh-Hant": "複製 PIX 代碼",
            "uk": "Скопіювати код PIX"
        ],
        "pix_copied": [
            "en": "PIX code copied to clipboard!", "pl": "Kod PIX skopiowany do schowka!",
            "de": "PIX-Code in die Zwischenablage kopiert!", "es": "¡Código PIX copiado!",
            "fr": "Code PIX copié dans le presse-papiers !", "pt": "Código PIX copiado!",
            "nl": "PIX-code gekopieerd!", "it": "Codice PIX copiato!", "ru": "Код PIX скопирован!",
            "tr": "PIX kodu kopyalandı!", "ja": "PIXコードをコピーしました！",
            "zh-Hans": "PIX 代码已复制！", "zh-Hant": "PIX 代碼已複製！", "uk": "Код PIX скопійовано!"
        ],
        "pix_waiting": [
            "en": "Waiting for bank confirmation... Checking automatically every 5s.",
            "pl": "Oczekiwanie na potwierdzenie z banku... Sprawdzanie automatyczne co 5s.",
            "de": "Warte auf Bankbestätigung… Automatische Prüfung alle 5 Sek.",
            "es": "Esperando confirmación del pago… Verificando automáticamente cada 5 s.",
            "fr": "En attente de confirmation bancaire… Vérification automatique toutes les 5 s.",
            "pt": "Aguardando confirmação do pagamento… Verificação automática a cada 5s.",
            "nl": "Wachten op bankbevestiging… Automatische controle elke 5 sec.",
            "it": "In attesa di conferma bancaria… Verifica automatica ogni 5 s.",
            "ru": "Ожидание подтверждения банка… Автоматическая проверка каждые 5 сек.",
            "tr": "Banka onayı bekleniyor… Her 5 saniyede bir otomatik kontrol ediliyor.",
            "ja": "銀行の確認を待っています…5秒ごとに自動確認します。",
            "zh-Hans": "等待银行确认…每5秒自动检查一次。",
            "zh-Hant": "等待銀行確認…每5秒自動檢查一次。",
            "uk": "Очікування підтвердження банку… Автоматична перевірка кожні 5 сек."
        ],
        "pix_verify_now": [
            "en": "I have paid — verify now", "pl": "Opłacono — sprawdź teraz",
            "de": "Ich habe bezahlt — jetzt prüfen", "es": "Ya pagué — verificar ahora",
            "fr": "J'ai payé — vérifier maintenant", "pt": "Já paguei — verificar agora",
            "nl": "Ik heb betaald — nu controleren", "it": "Ho pagato — verifica ora",
            "ru": "Я оплатил — проверить сейчас", "tr": "Ödedim — şimdi doğrula",
            "ja": "支払い済み — 今すぐ確認", "zh-Hans": "我已支付 — 立即验证",
            "zh-Hant": "我已付款 — 立即驗證", "uk": "Я оплатив — перевірити зараз"
        ],
        "pix_confirmed": [
            "en": "Payment confirmed!", "pl": "Płatność została potwierdzona!",
            "de": "Zahlung bestätigt!", "es": "¡Pago confirmado!", "fr": "Paiement confirmé !",
            "pt": "Pagamento confirmado!", "nl": "Betaling bevestigd!", "it": "Pagamento confermato!",
            "ru": "Оплата подтверждена!", "tr": "Ödeme onaylandı!", "ja": "お支払いが確認されました！",
            "zh-Hans": "支付已确认！", "zh-Hant": "付款已確認！", "uk": "Оплату підтверджено!"
        ],

        // MARK: - Promotion Flow & Service Area
        "promote_title": [
            "en": "Promote My Service", "pl": "Promuj moją usługę", "de": "Meinen Service bewerben",
            "es": "Promocionar mi servicio", "fr": "Promouvoir mon service", "pt": "Promover meu serviço",
            "nl": "Promoot mijn dienst", "it": "Promuovi il mio servizio", "ru": "Продвигать мою услугу",
            "tr": "Hizmetimi tanıt", "ja": "サービスを宣伝する",
            "zh-Hans": "推广我的服务", "zh-Hant": "推廣我的服務", "uk": "Просувати мою послугу"
        ],
        "promote_summary": [
            "en": "Promote your service to potential customers in your area. Payment is processed securely via Stripe.",
            "pl": "Promuj swoją usługę wśród potencjalnych klientów w Twojej okolicy. Płatność jest bezpiecznie przetwarzana przez Stripe.",
            "de": "Bewerben Sie Ihren Service bei potenziellen Kunden in Ihrer Nähe. Sichere Zahlung über Stripe.",
            "es": "Promociona tu servicio a clientes potenciales en tu zona. Pago procesado de forma segura mediante Stripe.",
            "fr": "Faites la promotion de votre service auprès de clients potentiels dans votre zone. Paiement sécurisé via Stripe.",
            "pt": "Promova seu serviço para clientes em potencial na sua região. Pagamento seguro via Stripe ou PIX.",
            "nl": "Promoot uw dienst bij potentiële klanten in uw regio. Veilige betaling via Stripe.",
            "it": "Promuovi il tuo servizio ai potenziali clienti nella tua zona. Pagamento sicuro tramite Stripe.",
            "ru": "Продвигайте свою услугу потенциальным клиентам в вашем районе. Безопасная оплата через Stripe.",
            "tr": "Hizmetinizi bölgenizdeki potansiyel müşterilere tanıtın. Ödeme Stripe ile güvenle işlenir.",
            "ja": "地域の見込み顧客にサービスを宣伝しましょう。お支払いはStripeで安全に処理されます。",
            "zh-Hans": "向您所在区域的潜在客户推广您的服务。付款通过 Stripe 安全处理。",
            "zh-Hant": "向您所在區域的潛在客戶推廣您的服務。付款透過 Stripe 安全處理。",
            "uk": "Просувайте свою послугу серед потенційних клієнтів у вашому районі. Безпечна оплата через Stripe."
        ],
        "promote_success": [
            "en": "Your service promotion campaign is now active!",
            "pl": "Twoja kampania promocyjna usługi jest już aktywna!",
            "de": "Ihre Werbekampagne ist jetzt aktiv!",
            "es": "¡Tu campaña de promoción de servicio ya está activa!",
            "fr": "Votre campagne de promotion est maintenant active !",
            "pt": "Sua campanha de promoção de serviço está ativa!",
            "nl": "Uw promotiecampagne is nu actief!",
            "it": "La tua campagna promozionale è ora attiva!",
            "ru": "Ваша рекламная кампания теперь активна!",
            "tr": "Hizmet tanıtım kampanyanız artık aktif!",
            "ja": "サービスのプロモーションキャンペーンが有効になりました！",
            "zh-Hans": "您的服务推广活动现已激活！",
            "zh-Hant": "您的服務推廣活動現已啟用！",
            "uk": "Ваша рекламна кампанія послуги вже активна!"
        ],
        "promote_potential_customers": [
            "en": "Potential customers", "pl": "Potencjalni klienci", "de": "Potenzielle Kunden",
            "es": "Clientes potenciales", "fr": "Clients potentiels", "pt": "Clientes potenciais",
            "nl": "Potentiële klanten", "it": "Potenziali clienti", "ru": "Потенциальные клиенты",
            "tr": "Potansiyel müşteriler", "ja": "見込み客",
            "zh-Hans": "潜在客户", "zh-Hant": "潛在客戶", "uk": "Потенційні клієнти"
        ],
        "promote_send_amount": [
            "en": "Number of notifications", "pl": "Liczba powiadomień", "de": "Anzahl der Benachrichtigungen",
            "es": "Cantidad de envíos", "fr": "Nombre d'envois", "pt": "Quantidade de envios",
            "nl": "Aantal meldingen", "it": "Numero di invii", "ru": "Количество отправок",
            "tr": "Gönderim sayısı", "ja": "送信数",
            "zh-Hans": "发送数量", "zh-Hant": "發送數量", "uk": "Кількість сповіщень"
        ],
        "service_area_updated": [
            "en": "Service area updated.", "pl": "Zaktualizowano obszar świadczenia usług.",
            "de": "Servicebereich aktualisiert.", "es": "Área de servicio actualizada.",
            "fr": "Zone de service mise à jour.", "pt": "Área de atendimento atualizada.",
            "nl": "Servicegebied bijgewerkt.", "it": "Area di servizio aggiornata.",
            "ru": "Зона обслуживания обновлена.", "tr": "Hizmet alanı güncellendi.",
            "ja": "サービスエリアを更新しました。", "zh-Hans": "服务区域已更新。",
            "zh-Hant": "服務區域已更新。", "uk": "Зону обслуговування оновлено."
        ],
        "modify_service_area": [
            "en": "Modify service area", "pl": "Zmień obszar usług", "de": "Servicebereich ändern",
            "es": "Modificar área de servicio", "fr": "Modifier la zone de service",
            "pt": "Alterar área de serviço", "nl": "Servicegebied wijzigen", "it": "Modifica area di servizio",
            "ru": "Изменить зону обслуживания", "tr": "Hizmet alanını değiştir", "ja": "サービスエリアを変更",
            "zh-Hans": "修改服务区域", "zh-Hant": "修改服務區域", "uk": "Змінити зону послуг"
        ],
        "choose_service_area": [
            "en": "Choose service area", "pl": "Wybierz obszar usług", "de": "Servicebereich wählen",
            "es": "Elegir área de servicio", "fr": "Choisir la zone de service", "pt": "Escolher área de serviço",
            "nl": "Kies servicegebied", "it": "Scegli area di servizio", "ru": "Выберите зону обслуживания",
            "tr": "Hizmet alanını seçin", "ja": "サービスエリアを選択",
            "zh-Hans": "选择服务区域", "zh-Hant": "選擇服務區域", "uk": "Виберіть зону послуг"
        ],
        "refresh_list": [
            "en": "Refresh list", "pl": "Odśwież listę", "de": "Liste aktualisieren",
            "es": "Actualizar lista", "fr": "Actualiser la liste", "pt": "Atualizar lista",
            "nl": "Lijst vernieuwen", "it": "Aggiorna elenco", "ru": "Обновить список",
            "tr": "Listeyi yenile", "ja": "リストを更新",
            "zh-Hans": "刷新列表", "zh-Hant": "重新整理清單", "uk": "Оновити список"
        ],
        "open_requests_map": [
            "en": "Open requests map", "pl": "Mapa otwartych zleceń", "de": "Karte offener Anfragen",
            "es": "Mapa de solicitudes abiertas", "fr": "Carte des demandes ouvertes",
            "pt": "Mapa de solicitações abertas", "nl": "Kaart met open aanvragen", "it": "Mappa delle richieste aperte",
            "ru": "Карта открытых заявок", "tr": "Açık talepler haritası", "ja": "公開リクエストマップ",
            "zh-Hans": "开放请求地图", "zh-Hant": "開放請求地圖", "uk": "Карта відкритих заявок"
        ],
        "call_by_phone": [
            "en": "Call by phone", "pl": "Zadzwoń telefonicznie", "de": "Telefonisch anrufen",
            "es": "Llamar por teléfono", "fr": "Appeler par téléphone", "pt": "Ligar por telefone",
            "nl": "Bellen", "it": "Chiama telefonicamente", "ru": "Позвонить по телефону",
            "tr": "Telefonla ara", "ja": "電話をかける",
            "zh-Hans": "拨打电话", "zh-Hant": "撥打電話", "uk": "Зателефонувати"
        ],
        "call_by_whatsapp": [
            "en": "Contact via WhatsApp", "pl": "Kontakt przez WhatsApp", "de": "Über WhatsApp kontaktieren",
            "es": "Contactar por WhatsApp", "fr": "Contacter sur WhatsApp", "pt": "Contato via WhatsApp",
            "nl": "Contact via WhatsApp", "it": "Contatta su WhatsApp", "ru": "Связаться в WhatsApp",
            "tr": "WhatsApp ile iletişime geç", "ja": "WhatsAppで連絡",
            "zh-Hans": "通过 WhatsApp 联系", "zh-Hant": "透過 WhatsApp 聯繫", "uk": "Зв'язатися у WhatsApp"
        ],
        "whatsapp_unavailable": [
            "en": "WhatsApp is not available on this device.",
            "pl": "Aplikacja WhatsApp nie jest dostępna na tym urządzeniu.",
            "de": "WhatsApp ist auf diesem Gerät nicht verfügbar.",
            "es": "WhatsApp no está disponible en este dispositivo.",
            "fr": "WhatsApp n'est pas disponible sur cet appareil.",
            "pt": "O WhatsApp não está disponível neste dispositivo.",
            "nl": "WhatsApp is niet beschikbaar op dit apparaat.",
            "it": "WhatsApp non è disponibile su questo dispositivo.",
            "ru": "WhatsApp недоступен на этом устройстве.",
            "tr": "WhatsApp bu cihazda mevcut değil.",
            "ja": "このデバイスではWhatsAppを利用できません。",
            "zh-Hans": "此设备未安装 WhatsApp。",
            "zh-Hant": "此裝置未安裝 WhatsApp。",
            "uk": "WhatsApp недоступний на цьому пристрої."
        ],
        "save_in_calendar": [
            "en": "Save in calendar", "pl": "Zapisz w kalendarzu", "de": "Im Kalender speichern",
            "es": "Guardar en el calendario", "fr": "Enregistrer dans le calendrier",
            "pt": "Salvar no calendário", "nl": "Opslaan in agenda", "it": "Salva nel calendario",
            "ru": "Сохранить в календаре", "tr": "Takvime kaydet", "ja": "カレンダーに保存",
            "zh-Hans": "保存到日历", "zh-Hant": "儲存到行事曆", "uk": "Зберегти в календарі"
        ],
        "calendar_saved": [
            "en": "Event saved in calendar.", "pl": "Zdarzenie zostało zapisane w kalendarzu.",
            "de": "Termin im Kalender gespeichert.", "es": "Evento guardado en el calendario.",
            "fr": "Événement enregistré dans le calendrier.", "pt": "Evento salvo no calendário.",
            "nl": "Afspraak opgeslagen in agenda.", "it": "Evento salvato nel calendario.",
            "ru": "Событие сохранено в календаре.", "tr": "Etkinlik takvime kaydedildi.",
            "ja": "カレンダーに保存されました。", "zh-Hans": "活动已保存到日历。",
            "zh-Hant": "活動已儲存至行事曆。", "uk": "Подію збережено в календарі."
        ],
        "map_enlarge": [
            "en": "Enlarge map", "pl": "Powiększ mapę", "de": "Karte vergrößern",
            "es": "Ampliar mapa", "fr": "Agrandir la carte", "pt": "Ampliar mapa",
            "nl": "Kaart vergroten", "it": "Ingrandisci mappa", "ru": "Увеличить карту",
            "tr": "Haritayı büyüt", "ja": "地図を拡大",
            "zh-Hans": "放大地图", "zh-Hant": "放大地圖", "uk": "Збільшити карту"
        ],
        "close": [
            "en": "Close", "pl": "Zamknij", "de": "Schließen", "es": "Cerrar",
            "fr": "Fermer", "pt": "Fechar", "nl": "Sluiten", "it": "Chiudi",
            "ru": "Закрыть", "tr": "Kapat", "ja": "閉じる",
            "zh-Hans": "关闭", "zh-Hant": "關閉", "uk": "Закрити"
        ],
        "copy_number": [
            "en": "Copy number", "pl": "Kopiuj numer", "de": "Nummer kopieren",
            "es": "Copiar número", "fr": "Copier le numéro", "pt": "Copiar número",
            "nl": "Nummer kopiëren", "it": "Copia numero", "ru": "Копировать номер",
            "tr": "Numarayı kopyala", "ja": "番号をコピー",
            "zh-Hans": "复制号码", "zh-Hant": "複製號碼", "uk": "Копіювати номер"
        ],
        "phone_number_label": [
            "en": "Phone", "pl": "Telefon", "de": "Telefon", "es": "Teléfono",
            "fr": "Téléphone", "pt": "Telefone", "nl": "Telefoon", "it": "Telefono",
            "ru": "Телефон", "tr": "Telefon", "ja": "電話",
            "zh-Hans": "电话", "zh-Hant": "電話", "uk": "Телефон"
        ],
        "customer_label": [
            "en": "Customer", "pl": "Klient", "de": "Kunde", "es": "Cliente",
            "fr": "Client", "pt": "Cliente", "nl": "Klant", "it": "Cliente",
            "ru": "Клиент", "tr": "Müşteri", "ja": "顧客",
            "zh-Hans": "客户", "zh-Hant": "客戶", "uk": "Клієнт"
        ],
        "from_label": [
            "en": "From", "pl": "Od", "de": "Von", "es": "Desde",
            "fr": "De", "pt": "De", "nl": "Van", "it": "Da",
            "ru": "С", "tr": "Başlangıç", "ja": "開始",
            "zh-Hans": "从", "zh-Hant": "從", "uk": "Від"
        ],
        "to_label": [
            "en": "To", "pl": "Do", "de": "Bis", "es": "Hasta",
            "fr": "À", "pt": "Até", "nl": "Tot", "it": "A",
            "ru": "До", "tr": "Bitiş", "ja": "終了",
            "zh-Hans": "至", "zh-Hant": "至", "uk": "До"
        ],
        "address_label": [
            "en": "Address", "pl": "Adres", "de": "Adresse", "es": "Dirección",
            "fr": "Adresse", "pt": "Endereço", "nl": "Adres", "it": "Indirizzo",
            "ru": "Адрес", "tr": "Adres", "ja": "住所",
            "zh-Hans": "地址", "zh-Hant": "地址", "uk": "Адреса"
        ],
        "description_label": [
            "en": "Description", "pl": "Opis", "de": "Beschreibung", "es": "Descripción",
            "fr": "Description", "pt": "Descrição", "nl": "Beschrijving", "it": "Descrizione",
            "ru": "Описание", "tr": "Açıklama", "ja": "説明",
            "zh-Hans": "描述", "zh-Hant": "描述", "uk": "Опис"
        ],
        "attachments_label": [
            "en": "Attachments", "pl": "Załączniki", "de": "Anhänge", "es": "Adjuntos",
            "fr": "Pièces jointes", "pt": "Anexos", "nl": "Bijlagen", "it": "Allegati",
            "ru": "Вложения", "tr": "Ekler", "ja": "添付ファイル",
            "zh-Hans": "附件", "zh-Hant": "附件", "uk": "Вкладення"
        ],
        "details_of_order": [
            "en": "Order details", "pl": "Szczegóły zlecenia", "de": "Auftragsdetails",
            "es": "Detalles del pedido", "fr": "Détails de la commande", "pt": "Detalhes do pedido",
            "nl": "Opdrachtdetails", "it": "Dettagli ordine", "ru": "Детали заказа",
            "tr": "Sipariş detayları", "ja": "依頼の詳細",
            "zh-Hans": "订单详情", "zh-Hant": "訂單詳情", "uk": "Деталі замовлення"
        ],
        "tab_request": [
            "en": "Request Service", "pl": "Zamów usługę", "de": "Anfragen", "es": "Solicitar",
            "fr": "Demander", "pt": "Solicitar", "nl": "Aanvragen", "it": "Richiedi",
            "ru": "Заказать", "tr": "Talep Et", "ja": "依頼する",
            "zh-Hans": "请求服务", "zh-Hant": "請求服務", "uk": "Замовити"
        ],
        "tab_my_orders": [
            "en": "My orders", "pl": "Moje zlecenia", "de": "Meine Aufträge", "es": "Mis pedidos",
            "fr": "Mes demandes", "pt": "Meus pedidos", "nl": "Mijn opdrachten", "it": "I miei ordini",
            "ru": "Мои заказы", "tr": "Taleplerim", "ja": "依頼一覧",
            "zh-Hans": "我的订单", "zh-Hant": "我的訂單", "uk": "Мої замовлення"
        ],
        "tab_enquiry": [
            "en": "Enquiry", "pl": "Moje usługi", "de": "Anfragen", "es": "Solicitudes",
            "fr": "Demandes reçues", "pt": "Consultas", "nl": "Aanvragen", "it": "Richieste",
            "ru": "Заявки", "tr": "Gelen Talepler", "ja": "問い合わせ",
            "zh-Hans": "服务咨询", "zh-Hant": "服務諮詢", "uk": "Мої послуги"
        ],
        "enquiry_awaiting": [
            "en": "Awaiting", "pl": "Oczekujące", "de": "Ausstehend", "es": "En espera",
            "fr": "En attente", "pt": "Aguardando", "nl": "In afwachting", "it": "In attesa",
            "ru": "Ожидающие", "tr": "Bekleyen", "ja": "待機中",
            "zh-Hans": "待处理", "zh-Hant": "待處理", "uk": "Очікують"
        ],
        "enquiry_pending": [
            "en": "Pending", "pl": "W trakcie", "de": "In Bearbeitung", "es": "En curso",
            "fr": "En cours", "pt": "Em andamento", "nl": "In uitvoering", "it": "In corso",
            "ru": "В работе", "tr": "Devam eden", "ja": "進行中",
            "zh-Hans": "进行中", "zh-Hant": "進行中", "uk": "В роботі"
        ],
        "enquiry_completed": [
            "en": "Completed", "pl": "Zakończone", "de": "Abgeschlossen", "es": "Completadas",
            "fr": "Terminées", "pt": "Concluídas", "nl": "Voltooid", "it": "Completati",
            "ru": "Завершенные", "tr": "Tamamlanan", "ja": "完了",
            "zh-Hans": "已完成", "zh-Hant": "已完成", "uk": "Завершені"
        ],
        "empty_awaiting_enquiry": [
            "en": "You do not have at the moment any waiting inquiry. To increase opportunity potential, please promote your service or increase your service area.",
            "pl": "Nie masz obecnie żadnych oczekujących zapytań. Aby zwiększyć szanse na zlecenia, wypromuj swoją usługę lub zwiększ obszar świadczenia usług.",
            "de": "Sie haben derzeit keine offenen Anfragen. Bewerben Sie Ihren Service oder erweitern Sie Ihren Servicebereich.",
            "es": "No tienes solicitudes pendientes en este momento. Promociona tu servicio o amplía tu área de servicio.",
            "fr": "Vous n'avez aucune demande en attente pour le moment. Faites la promotion de votre service ou élargissez votre zone.",
            "pt": "Você não tem solicitações pendentes no momento. Promova seu serviço ou amplie sua área de atuação.",
            "nl": "U heeft momenteel geen openstaande aanvragen. Promoot uw dienst of vergroot uw servicegebied.",
            "it": "Al momento non hai richieste in attesa. Promuovi il tuo servizio o amplia l'area di servizio.",
            "ru": "Сейчас у вас нет ожидающих заявок. Продвигайте свою услугу или расширьте зону обслуживания.",
            "tr": "Şu anda bekleyen talebiniz yok. Hizmetinizi tanıtın veya hizmet alanınızı genişletin.",
            "ja": "現在待機中の依頼はありません。サービスを宣伝するか、対応エリアを拡大してください。",
            "zh-Hans": "您目前没有待处理的咨询。请推广您的服务或扩大服务区域。",
            "zh-Hant": "您目前沒有待處理的諮詢。請推廣您的服務或擴大服務區域。",
            "uk": "Наразі у вас немає очікуючих запитів. Просувайте свою послугу або розширте зону обслуговування."
        ],

        // MARK: - Geofencing / Arrival Tracking Consent
        "arrival_consent_title": [
            "en": "Automatic Arrival Notification", "pl": "Automatyczne powiadomienie o dojeździe",
            "de": "Automatische Ankunftsbenachrichtigung", "es": "Notificación automática de llegada",
            "fr": "Notification automatique d'arrivée", "pt": "Notificação automática de chegada",
            "nl": "Automatische aankomstmelding", "it": "Notifica automatica di arrivo",
            "ru": "Автоматическое уведомление о прибытии", "tr": "Otomatik varış bildirimi",
            "ja": "自動到着通知", "zh-Hans": "自动到达通知", "zh-Hant": "自動到達通知",
            "uk": "Автоматичне сповіщення про прибуття"
        ],
        "arrival_consent_body": [
            "en": "On the day of an accepted visit, ServiceApp can share your distance to the customer (2 km approaching, 200 m arrival) and automatically stop tracking once you arrive.",
            "pl": "W dniu zaakceptowanej wizyty ServiceApp może informować klienta o Twoim zbliżaniu się (2 km) i przyjeździe (200 m), a następnie automatycznie zatrzymać śledzenie.",
            "de": "Am Tag eines angenommenen Termins kann ServiceApp den Kunden bei 2 km Annäherung und 200 m Ankunft benachrichtigen und die Ortung danach automatisch beenden.",
            "es": "El día de una visita aceptada, ServiceApp puede avisar al cliente cuando estés a 2 km y confirmar tu llegada a 200 m, deteniendo el rastreo automáticamente.",
            "fr": "Le jour d'une visite acceptée, ServiceApp peut avertir le client à 2 km et confirmer votre arrivée à 200 m, puis arrêter automatiquement le suivi.",
            "pt": "No dia de uma visita aceita, o ServiceApp pode avisar o cliente quando você estiver a 2 km e confirmar sua chegada a 200 m, parando o rastreamento automaticamente.",
            "nl": "Op de dag van een geaccepteerd bezoek kan ServiceApp de klant waarschuwen bij 2 km en aankomst bevestigen bij 200 m, waarna tracking automatisch stopt.",
            "it": "Il giorno della visita accettata, ServiceApp può avvisare il cliente a 2 km e confermare l'arrivo a 200 m, interrompendo automaticamente il tracciamento.",
            "ru": "В день принятого визита ServiceApp уведомит клиента за 2 км и при прибытии (200 м), а затем автоматически остановит отслеживание.",
            "tr": "Kabul edilen ziyaret gününde ServiceApp müşteriye 2 km yaklaştığınızı ve 200 m'de vardığınızı bildirip takibi otomatik durdurabilir.",
            "ja": "承認された訪問日当日、2km接近時と200m到着時に顧客へ通知し、到着後に自動停止します。",
            "zh-Hans": "在已接受预约当天，ServiceApp 可在距客户 2 公里和到达 200 米时发送通知，并在到达后自动停止定位。",
            "zh-Hant": "在已接受預約當天，ServiceApp 可在距客戶 2 公里與到達 200 公尺時通知客戶，並在到達後自動停止定位。",
            "uk": "У день прийнятого візиту ServiceApp повідомить клієнта за 2 км і при прибутті (200 м), а потім автоматично зупинить відстеження."
        ],
        "arrival_allow": [
            "en": "Enable Arrival Updates", "pl": "Włącz powiadomienia o dojeździe",
            "de": "Ankunftsmeldungen aktivieren", "es": "Activar avisos de llegada",
            "fr": "Activer les alertes d'arrivée", "pt": "Ativar avisos de chegada",
            "nl": "Aankomstmeldingen inschakelen", "it": "Attiva avvisi di arrivo",
            "ru": "Включить уведомления о прибытии", "tr": "Varış bildirimlerini aç",
            "ja": "到着通知を有効にする", "zh-Hans": "开启到达通知", "zh-Hant": "開啟到達通知",
            "uk": "Увімкнути сповіщення про прибуття"
        ],
        "arrival_not_now": [
            "en": "Not now", "pl": "Nie teraz", "de": "Nicht jetzt", "es": "Ahora no",
            "fr": "Pas maintenant", "pt": "Agora não", "nl": "Niet nu", "it": "Non ora",
            "ru": "Не сейчас", "tr": "Şimdi değil", "ja": "今はしない",
            "zh-Hans": "暂不", "zh-Hant": "稍後再說", "uk": "Не зараз"
        ],

        // MARK: - Welcome Screen
        "splash_your_city": [
            "en": "Your City.", "pl": "Twoje Miasto.", "de": "Deine Stadt.", "es": "Tu Ciudad.",
            "fr": "Votre Ville.", "pt": "Sua Cidade.", "nl": "Jouw Stad.", "it": "La Tua Città.",
            "ru": "Ваш Город.", "tr": "Senin Şehrin.", "ja": "あなたの街。",
            "zh-Hans": "您的城市。", "zh-Hant": "您的城市。", "uk": "Ваше Місто."
        ],
        "splash_all_services": [
            "en": "All Services in One Place.", "pl": "Wszystkie usługi w jednym miejscu.",
            "de": "Alle Dienste an einem Ort.", "es": "Todos los servicios en un solo lugar.",
            "fr": "Tous les services au même endroit.", "pt": "Todos os serviços em um só lugar.",
            "nl": "Alle diensten op één plek.", "it": "Tutti i servizi in un unico posto.",
            "ru": "Все услуги в одном месте.", "tr": "Tüm hizmetler tek yerde.",
            "ja": "すべてのサービスをひとつに。", "zh-Hans": "所有服务汇聚一处。",
            "zh-Hant": "所有服務匯聚一處。", "uk": "Усі послуги в одному місці."
        ],
        "splash_find_providers": [
            "en": "Find trusted services near you", "pl": "Znajdź zaufane usługi w pobliżu",
            "de": "Finde zuverlässige Dienste in deiner Nähe", "es": "Encuentra servicios de confianza cerca de ti",
            "fr": "Trouvez des services de confiance près de chez vous", "pt": "Encontre serviços confiáveis perto de você",
            "nl": "Vind betrouwbare diensten bij jou in de buurt", "it": "Trova servizi affidabili vicino a te",
            "ru": "Найдите проверенные услуги рядом с вами", "tr": "Yakınındaki güvenilir hizmetleri bul",
            "ja": "近くの信頼できるサービスを見つける", "zh-Hans": "查找附近值得信赖的服务",
            "zh-Hant": "尋找附近值得信賴的服務", "uk": "Знайдіть перевірені послуги поруч"
        ],
        "splash_find_providers_city": [
            "en": "Find trusted services near you - %@", "pl": "Znajdź zaufane usługi w pobliżu - %@",
            "de": "Finde zuverlässige Dienste in deiner Nähe - %@", "es": "Encuentra servicios de confianza cerca de ti - %@",
            "fr": "Trouvez des services de confiance près de chez vous - %@", "pt": "Encontre serviços confiáveis perto de você - %@",
            "nl": "Vind betrouwbare diensten bij jou in de buurt - %@", "it": "Trova servizi affidabili vicino a te - %@",
            "ru": "Найдите проверенные услуги рядом с вами - %@", "tr": "Yakınındaki güvenilir hizmetleri bul - %@",
            "ja": "近くの信頼できるサービスを見つける - %@", "zh-Hans": "查找附近值得信赖的服务 - %@",
            "zh-Hant": "尋找附近值得信賴的服務 - %@", "uk": "Знайдіть перевірені послуги поруч - %@"
        ],
        "splash_location_loading": [
            "en": "Finding your town or city…", "pl": "Ustalanie miejscowości…",
            "de": "Standort wird ermittelt…", "es": "Buscando tu ciudad…",
            "fr": "Recherche de votre ville…", "pt": "Localizando sua cidade…",
            "nl": "Uw stad wordt gezocht…", "it": "Ricerca della tua città…",
            "ru": "Определяем ваш город…", "tr": "Şehriniz bulunuyor…",
            "ja": "現在地を取得しています…", "zh-Hans": "正在定位您的城市…",
            "zh-Hant": "正在定位您的城市…", "uk": "Визначаємо ваше місто…"
        ],
        "splash_location_permission": [
            "en": "Allow location access to show your town or city. Tap to retry.",
            "pl": "Zezwól na dostęp do lokalizacji, aby wyświetlić miejscowość. Dotknij, aby ponowić.",
            "de": "Erlaube den Standortzugriff, um deine Stadt anzuzeigen. Zum Wiederholen tippen.",
            "es": "Permite el acceso a la ubicación para mostrar tu ciudad. Toca para reintentar.",
            "fr": "Autorisez la localisation pour afficher votre ville. Touchez pour réessayer.",
            "pt": "Permita o acesso à localização para mostrar sua cidade. Toque para tentar novamente.",
            "nl": "Geef toegang tot uw locatie om uw stad te tonen. Tik om opnieuw te proberen.",
            "it": "Consenti l'accesso alla posizione per mostrare la tua città. Tocca per riprovare.",
            "ru": "Разрешите доступ к геолокации, чтобы показать ваш город. Нажмите для повтора.",
            "tr": "Şehrinizi göstermek için konum izni verin. Tekrar denemek için dokunun.",
            "ja": "現在地を表示するには位置情報を許可してください。タップして再試行。",
            "zh-Hans": "允许访问位置信息以显示您的城市。轻触重试。",
            "zh-Hant": "允許存取位置資訊以顯示您的城市。輕觸重試。",
            "uk": "Дозвольте доступ до геолокації, щоб показати ваше місто. Натисніть, щоб повторити."
        ],
        "splash_location_unavailable": [
            "en": "Location unavailable. Check location services and your connection, then tap to retry.",
            "pl": "Lokalizacja niedostępna. Sprawdź usługi lokalizacji i połączenie, a następnie dotknij, aby ponowić.",
            "de": "Standort nicht verfügbar. Prüfe Ortungsdienste und Verbindung, dann tippe zum Wiederholen.",
            "es": "Ubicación no disponible. Comprueba el GPS y la conexión y toca para reintentar.",
            "fr": "Localisation indisponible. Vérifiez le GPS et votre connexion puis touchez pour réessayer.",
            "pt": "Localização indisponível. Verifique o GPS e a conexão e toque para tentar novamente.",
            "nl": "Locatie niet beschikbaar. Controleer GPS en verbinding en tik om opnieuw te proberen.",
            "it": "Posizione non disponibile. Controlla GPS e connessione, poi tocca per riprovare.",
            "ru": "Геолокация недоступна. Проверьте GPS и интернет, затем нажмите для повтора.",
            "tr": "Konum alınamadı. Konum servislerini ve bağlantınızı kontrol edip tekrar dokunun.",
            "ja": "位置情報を取得できません。設定と接続を確認して再試行してください。",
            "zh-Hans": "位置信息不可用。请检查定位服务和网络连接后重试。",
            "zh-Hant": "位置資訊無法使用。請檢查定位服務與網路連線後重試。",
            "uk": "Геолокація недоступна. Перевірте GPS і з'єднання, потім натисніть ще раз."
        ],
        "splash_login_in": [
            "en": "Login", "pl": "Zaloguj się", "de": "Anmelden", "es": "Iniciar sesión",
            "fr": "Connexion", "pt": "Entrar", "nl": "Inloggen", "it": "Accedi",
            "ru": "Войти", "tr": "Giriş yap", "ja": "ログイン",
            "zh-Hans": "登录", "zh-Hant": "登入", "uk": "Увійти"
        ],
        "splash_register": [
            "en": "Register with phone number", "pl": "Zarejestruj się numerem telefonu",
            "de": "Mit Telefonnummer registrieren", "es": "Registrarse con número de teléfono",
            "fr": "S'inscrire avec un numéro de téléphone", "pt": "Cadastrar com número de telefone",
            "nl": "Registreren met telefoonnummer", "it": "Registrati con numero di telefono",
            "ru": "Регистрация по номеру телефона", "tr": "Telefon numarası ile kayıt ol",
            "ja": "電話番号で登録", "zh-Hans": "使用手机号注册", "zh-Hant": "使用手機號碼註冊",
            "uk": "Реєстрація за номером телефону"
        ],

        // MARK: - Login & Registration Screens
        "login_header": [
            "en": "Login", "pl": "Logowanie", "de": "Anmeldung", "es": "Iniciar sesión",
            "fr": "Connexion", "pt": "Entrar", "nl": "Inloggen", "it": "Accesso",
            "ru": "Вход", "tr": "Giriş", "ja": "ログイン",
            "zh-Hans": "登录", "zh-Hant": "登入", "uk": "Вхід"
        ],
        "login_subtitle": [
            "en": "Log in to access all features", "pl": "Zaloguj się, aby uzyskać dostęp do wszystkich funkcji",
            "de": "Melde dich an, um alle Funktionen zu nutzen", "es": "Inicia sesión para acceder a todas las funciones",
            "fr": "Connectez-vous pour accéder à toutes les fonctionnalités", "pt": "Faça login para acessar todos os recursos",
            "nl": "Log in voor toegang tot alle functies", "it": "Accedi per utilizzare tutte le funzionalità",
            "ru": "Войдите, чтобы получить доступ ко всем функциям", "tr": "Tüm özelliklere erişmek için giriş yapın",
            "ja": "すべての機能を利用するにはログインしてください", "zh-Hans": "登录以使用全部功能",
            "zh-Hant": "登入以使用全部功能", "uk": "Увійдіть, щоб отримати доступ до всіх функцій"
        ],
        "login_hint": [
            "en": "Login or e-mail address", "pl": "Login lub adres e-mail", "de": "Benutzername oder E-Mail",
            "es": "Usuario o correo electrónico", "fr": "Identifiant ou e-mail", "pt": "Login ou e-mail",
            "nl": "Gebruikersnaam of e-mail", "it": "Nome utente o e-mail", "ru": "Логин или e-mail",
            "tr": "Kullanıcı adı veya e-posta", "ja": "ログインIDまたはメールアドレス",
            "zh-Hans": "用户名或电子邮箱", "zh-Hant": "帳號或電子郵件", "uk": "Логін або e-mail"
        ],
        "password_hint": [
            "en": "Password", "pl": "Hasło", "de": "Passwort", "es": "Contraseña",
            "fr": "Mot de passe", "pt": "Senha", "nl": "Wachtwoord", "it": "Password",
            "ru": "Пароль", "tr": "Şifre", "ja": "パスワード",
            "zh-Hans": "密码", "zh-Hant": "密碼", "uk": "Пароль"
        ],
        "forgot_password_q": [
            "en": "Forgot password?", "pl": "Nie pamiętasz hasła?", "de": "Passwort vergessen?",
            "es": "¿Olvidaste tu contraseña?", "fr": "Mot de passe oublié ?", "pt": "Esqueceu a senha?",
            "nl": "Wachtwoord vergeten?", "it": "Password dimenticata?", "ru": "Забыли пароль?",
            "tr": "Şifrenizi mi unuttunuz?", "ja": "パスワードをお忘れですか？",
            "zh-Hans": "忘记密码？", "zh-Hant": "忘記密碼？", "uk": "Забули пароль?"
        ],
        "dont_have_account": [
            "en": "Don't have an account?", "pl": "Nie masz konta?", "de": "Noch kein Konto?",
            "es": "¿No tienes una cuenta?", "fr": "Vous n'avez pas de compte ?", "pt": "Não tem uma conta?",
            "nl": "Nog geen account?", "it": "Non hai un account?", "ru": "Нет аккаунта?",
            "tr": "Hesabınız yok mu?", "ja": "アカウントをお持ちでないですか？",
            "zh-Hans": "还没有账号？", "zh-Hant": "還沒有帳號？", "uk": "Немає акаунта?"
        ],
        "sign_up": [
            "en": "Sign up", "pl": "Zarejestruj się", "de": "Registrieren", "es": "Regístrate",
            "fr": "S'inscrire", "pt": "Cadastre-se", "nl": "Registreren", "it": "Registrati",
            "ru": "Регистрация", "tr": "Kayıt ol", "ja": "新規登録",
            "zh-Hans": "注册", "zh-Hant": "註冊", "uk": "Зареєструватися"
        ],
        "reg_enter_phone_title": [
            "en": "Enter phone number", "pl": "Wpisz numer telefonu", "de": "Telefonnummer eingeben",
            "es": "Ingresa tu número de teléfono", "fr": "Entrez le numéro de téléphone", "pt": "Digite o número de telefone",
            "nl": "Voer uw telefoonnummer in", "it": "Inserisci il numero di telefono", "ru": "Введите номер телефона",
            "tr": "Telefon numarasını girin", "ja": "電話番号を入力",
            "zh-Hans": "输入电话号码", "zh-Hant": "輸入電話號碼", "uk": "Введіть номер телефону"
        ],
        "reg_enter_phone_subtitle": [
            "en": "Your phone number will be used to log in", "pl": "Numer telefonu będzie używany do logowania",
            "de": "Deine Telefonnummer wird für die Anmeldung verwendet", "es": "Tu número de teléfono se usará para iniciar sesión",
            "fr": "Votre numéro de téléphone sera utilisé pour vous connecter", "pt": "Seu número de telefone será usado para login",
            "nl": "Uw telefoonnummer wordt gebruikt om in te loggen", "it": "Il tuo numero di telefono verrà usato per accedere",
            "ru": "Номер телефона будет использоваться для входа", "tr": "Telefon numaranız giriş için kullanılacaktır",
            "ja": "電話番号はログインに使用されます", "zh-Hans": "您的手机号将用于登录",
            "zh-Hant": "您的手機號碼將用於登入", "uk": "Номер телефону використовуватиметься для входу"
        ],
        "reg_select_country": [
            "en": "Select country", "pl": "Wybierz kraj", "de": "Land auswählen", "es": "Seleccionar país",
            "fr": "Sélectionner un pays", "pt": "Selecionar país", "nl": "Land selecteren", "it": "Seleziona paese",
            "ru": "Выберите страну", "tr": "Ülke seçin", "ja": "国を選択",
            "zh-Hans": "选择国家/地区", "zh-Hant": "選擇國家/地區", "uk": "Виберіть країну"
        ],
        "reg_sms_limit_info": [
            "en": "SMS codes are sent every 5 minutes and only 3 times per day. After sending 3 SMS codes you must wait 24 hours before requesting another code.",
            "pl": "Kody SMS są wysyłane co 5 minut i tylko 3 razy na dobę. Po wysłaniu 3 kodów SMS należy odczekać 24 godziny przed kolejną możliwością wysłania wiadomości SMS z kodem rejestracyjnym.",
            "de": "SMS-Codes werden alle 5 Minuten und maximal 3-mal pro Tag gesendet. Nach 3 Codes musst du 24 Stunden warten.",
            "es": "Los códigos SMS se envían cada 5 minutos y hasta 3 veces al día. Después de 3 envíos, espera 24 horas.",
            "fr": "Les codes SMS sont envoyés toutes les 5 minutes, jusqu'à 3 fois par jour. Après 3 envois, patientez 24 heures.",
            "pt": "Os códigos SMS são enviados a cada 5 minutos e no máximo 3 vezes por dia. Após 3 envios, aguarde 24 horas.",
            "nl": "SMS-codes worden elke 5 minuten en maximaal 3 keer per dag verzonden. Na 3 codes moet u 24 uur wachten.",
            "it": "I codici SMS vengono inviati ogni 5 minuti e massimo 3 volte al giorno. Dopo 3 invii attendi 24 ore.",
            "ru": "SMS-коды отправляются каждые 5 минут, максимум 3 раза в сутки. После 3 отправок нужно подождать 24 часа.",
            "tr": "SMS kodları 5 dakikada bir ve günde en fazla 3 kez gönderilir. 3 SMS'ten sonra 24 saat beklemeniz gerekir.",
            "ja": "SMSコードは5分おき、1日最大3回まで送信できます。3回送信後は24時間お待ちください。",
            "zh-Hans": "短信验证码每5分钟发送一次，每天最多3次。发送3次后需等待24小时。",
            "zh-Hant": "簡訊驗證碼每5分鐘發送一次，每天最多3次。發送3次後需等待24小時。",
            "uk": "SMS-коди надсилаються кожні 5 хвилин, максимум 3 рази на добу. Після 3 надсилань зачекайте 24 години."
        ],
        "reg_accept": [
            "en": "I accept", "pl": "Akceptuję", "de": "Ich akzeptiere", "es": "Acepto",
            "fr": "J'accepte", "pt": "Aceito", "nl": "Ik accepteer", "it": "Accetto",
            "ru": "Я принимаю", "tr": "Kabul ediyorum", "ja": "同意します",
            "zh-Hans": "我同意", "zh-Hant": "我同意", "uk": "Я приймаю"
        ],
        "reg_terms": [
            "en": "Terms & Conditions", "pl": "Regulamin", "de": "AGB", "es": "Términos y condiciones",
            "fr": "Conditions d'utilisation", "pt": "Termos de Uso", "nl": "Algemene voorwaarden", "it": "Termini e condizioni",
            "ru": "Условия использования", "tr": "Kullanım Koşulları", "ja": "利用規約",
            "zh-Hans": "服务条款", "zh-Hant": "服務條款", "uk": "Умови використання"
        ],
        "reg_and": [
            "en": "and", "pl": "i", "de": "und", "es": "y",
            "fr": "et", "pt": "e", "nl": "en", "it": "e",
            "ru": "и", "tr": "ve", "ja": "および",
            "zh-Hans": "和", "zh-Hant": "與", "uk": "та"
        ],
        "reg_privacy": [
            "en": "Privacy Policy", "pl": "Polityka prywatności", "de": "Datenschutz", "es": "Política de privacidad",
            "fr": "Politique de confidentialité", "pt": "Política de Privacidade", "nl": "Privacybeleid", "it": "Informativa sulla privacy",
            "ru": "Политика конфиденциальности", "tr": "Gizlilik Politikası", "ja": "プライバシーポリシー",
            "zh-Hans": "隐私政策", "zh-Hant": "隱私權政策", "uk": "Політика конфіденційності"
        ],
        "reg_next": [
            "en": "Next", "pl": "Dalej", "de": "Weiter", "es": "Siguiente",
            "fr": "Suivant", "pt": "Avançar", "nl": "Volgende", "it": "Avanti",
            "ru": "Далее", "tr": "İleri", "ja": "次へ",
            "zh-Hans": "下一步", "zh-Hant": "下一步", "uk": "Далі"
        ],
        "reg_code_title": [
            "en": "Verification code", "pl": "Kod weryfikacyjny", "de": "Bestätigungscode", "es": "Código de verificación",
            "fr": "Code de vérification", "pt": "Código de verificação", "nl": "Verificatiecode", "it": "Codice di verifica",
            "ru": "Код подтверждения", "tr": "Doğrulama kodu", "ja": "確認コード",
            "zh-Hans": "验证码", "zh-Hant": "驗證碼", "uk": "Код підтвердження"
        ],
        "reg_code_subtitle": [
            "en": "The code has been sent to %@. Enter it in the field below.",
            "pl": "Kod został wysłany na numer %@. Wpisz go w polu poniżej.",
            "de": "Der Code wurde an %@ gesendet. Gib ihn unten ein.",
            "es": "El código fue enviado a %@. Ingrésalo abajo.",
            "fr": "Le code a été envoyé au %@. Saisissez-le ci-dessous.",
            "pt": "O código foi enviado para %@. Digite-o abaixo.",
            "nl": "De code is verzonden naar %@. Voer deze hieronder in.",
            "it": "Il codice è stato inviato a %@. Inseriscilo qui sotto.",
            "ru": "Код отправлен на номер %@. Введите его ниже.",
            "tr": "Kod %@ numarasına gönderildi. Aşağıdaki alana girin.",
            "ja": "%@ にコードを送信しました。下に入力してください。",
            "zh-Hans": "验证码已发送至 %@，请在下方输入。",
            "zh-Hant": "驗證碼已發送至 %@，請在下方輸入。",
            "uk": "Код надіслано на номер %@. Введіть його нижче."
        ],
        "reg_form_title": [
            "en": "Registration form", "pl": "Formularz rejestracyjny", "de": "Registrierungsformular", "es": "Formulario de registro",
            "fr": "Formulaire d'inscription", "pt": "Formulário de cadastro", "nl": "Registratieformulier", "it": "Modulo di registrazione",
            "ru": "Регистрационная форма", "tr": "Kayıt formu", "ja": "登録フォーム",
            "zh-Hans": "注册表单", "zh-Hant": "註冊表單", "uk": "Реєстраційна форма"
        ],
        "reg_form_subtitle": [
            "en": "Fill in the form below", "pl": "Wypełnij poniższy formularz", "de": "Fülle das folgende Formular aus",
            "es": "Completa el siguiente formulario", "fr": "Remplissez le formulaire ci-dessous", "pt": "Preencha o formulário abaixo",
            "nl": "Vul het onderstaande formulier in", "it": "Compila il modulo seguente", "ru": "Заполните форму ниже",
            "tr": "Aşağıdaki formu doldurun", "ja": "以下のフォームに入力してください",
            "zh-Hans": "请填写以下表单", "zh-Hant": "請填寫以下表單", "uk": "Заповніть форму нижче"
        ],
        "reg_account_type": [
            "en": "Account type", "pl": "Typ konta", "de": "Kontotyp", "es": "Tipo de cuenta",
            "fr": "Type de compte", "pt": "Tipo de conta", "nl": "Accounttype", "it": "Tipo di account",
            "ru": "Тип аккаунта", "tr": "Hesap türü", "ja": "アカウント種別",
            "zh-Hans": "账户类型", "zh-Hant": "帳戶類型", "uk": "Тип акаунта"
        ],
        "reg_first_name": [
            "en": "First name", "pl": "Imię", "de": "Vorname", "es": "Nombre",
            "fr": "Prénom", "pt": "Nome", "nl": "Voornaam", "it": "Nome",
            "ru": "Имя", "tr": "Ad", "ja": "名",
            "zh-Hans": "名字", "zh-Hant": "名字", "uk": "Ім'я"
        ],
        "reg_surname": [
            "en": "Last name", "pl": "Nazwisko", "de": "Nachname", "es": "Apellido",
            "fr": "Nom", "pt": "Sobrenome", "nl": "Achternaam", "it": "Cognome",
            "ru": "Фамилия", "tr": "Soyad", "ja": "姓",
            "zh-Hans": "姓氏", "zh-Hant": "姓氏", "uk": "Прізвище"
        ],
        "reg_login_length": [
            "en": "Login must be between %d and %d characters.",
            "pl": "Login powinien mieć od %d do %d znaków.",
            "de": "Der Benutzername muss zwischen %d und %d Zeichen lang sein.",
            "es": "El usuario debe tener entre %d y %d caracteres.",
            "fr": "L'identifiant doit contenir entre %d et %d caractères.",
            "pt": "O login deve ter entre %d e %d caracteres.",
            "nl": "Gebruikersnaam moet tussen %d en %d tekens lang zijn.",
            "it": "Il nome utente deve avere tra %d e %d caratteri.",
            "ru": "Логин должен содержать от %d до %d символов.",
            "tr": "Kullanıcı adı %d ile %d karakter arasında olmalıdır.",
            "ja": "ログインIDは%d〜%d文字で入力してください。",
            "zh-Hans": "用户名长度需在 %d 到 %d 个字符之间。",
            "zh-Hant": "帳號長度需在 %d 到 %d 個字元之間。",
            "uk": "Логін має містити від %d до %d символів."
        ],
        "reg_inform_friend": [
            "en": "I will inform a friend about the system:", "pl": "Poinformuję znajomego o systemie:",
            "de": "Ich informiere einen Freund über das System:", "es": "Informaré a un amigo sobre el sistema:",
            "fr": "J'informerai un ami au sujet du système :", "pt": "Informarei um amigo sobre o sistema:",
            "nl": "Ik informeer een vriend over het systeem:", "it": "Informerò un amico sul sistema:",
            "ru": "Я расскажу другу о системе:", "tr": "Bir arkadaşımı sistem hakkında bilgilendireceğim:",
            "ja": "友人にこのシステムを知らせます：", "zh-Hans": "我将向朋友推荐此系统：",
            "zh-Hant": "我將向朋友推薦此系統：", "uk": "Я повідомлю знайомому про систему:"
        ],
        "reg_by_sms": [
            "en": "By SMS", "pl": "SMS-em", "de": "Per SMS", "es": "Por SMS",
            "fr": "Par SMS", "pt": "Por SMS", "nl": "Per SMS", "it": "Via SMS",
            "ru": "По SMS", "tr": "SMS ile", "ja": "SMSで",
            "zh-Hans": "通过短信", "zh-Hant": "透過簡訊", "uk": "Через SMS"
        ],
        "reg_by_email": [
            "en": "By e-mail", "pl": "E-mailem", "de": "Per E-Mail", "es": "Por correo",
            "fr": "Par e-mail", "pt": "Por e-mail", "nl": "Per e-mail", "it": "Via e-mail",
            "ru": "По e-mail", "tr": "E-posta ile", "ja": "メールで",
            "zh-Hans": "通过邮件", "zh-Hant": "透過郵件", "uk": "Через e-mail"
        ],
        "reg_provider_title": [
            "en": "Service provider details", "pl": "Dane usługodawcy", "de": "Dienstleisterdaten",
            "es": "Datos del proveedor", "fr": "Informations du prestataire", "pt": "Dados do prestador",
            "nl": "Gegevens dienstverlener", "it": "Dati del fornitore", "ru": "Данные исполнителя",
            "tr": "Hizmet sağlayıcı bilgileri", "ja": "サービス提供者情報",
            "zh-Hans": "服务商信息", "zh-Hant": "服務商資訊", "uk": "Дані виконавця"
        ],
        "reg_company_name": [
            "en": "Company name", "pl": "Nazwa firmy", "de": "Firmenname", "es": "Nombre de la empresa",
            "fr": "Nom de l'entreprise", "pt": "Nome da empresa", "nl": "Bedrijfsnaam", "it": "Nome azienda",
            "ru": "Название компании", "tr": "Şirket adı", "ja": "会社名",
            "zh-Hans": "公司名称", "zh-Hant": "公司名稱", "uk": "Назва компанії"
        ],
        "reg_street": [
            "en": "Street", "pl": "Ulica", "de": "Straße", "es": "Calle",
            "fr": "Rue", "pt": "Rua", "nl": "Straat", "it": "Via",
            "ru": "Улица", "tr": "Sokak", "ja": "通り・番地",
            "zh-Hans": "街道", "zh-Hant": "街道", "uk": "Вулиця"
        ],
        "reg_flat": [
            "en": "House / flat no.", "pl": "Numer domu lub mieszkania", "de": "Haus-/Wohnungsnr.",
            "es": "Número", "fr": "Numéro", "pt": "Número", "nl": "Huisnummer", "it": "Numero civico",
            "ru": "Дом / квартира", "tr": "Bina / Daire no", "ja": "建物・部屋番号",
            "zh-Hans": "门牌号", "zh-Hant": "門牌號碼", "uk": "Номер будинку / квартири"
        ],
        "reg_postal": [
            "en": "Postal code", "pl": "Kod pocztowy", "de": "Postleitzahl", "es": "Código postal",
            "fr": "Code postal", "pt": "CEP", "nl": "Postcode", "it": "CAP",
            "ru": "Почтовый индекс", "tr": "Posta kodu", "ja": "郵便番号",
            "zh-Hans": "邮政编码", "zh-Hant": "郵遞區號", "uk": "Поштовий індекс"
        ],
        "reg_city": [
            "en": "City", "pl": "Miejscowość", "de": "Stadt", "es": "Ciudad",
            "fr": "Ville", "pt": "Cidade", "nl": "Plaats", "it": "Città",
            "ru": "Город", "tr": "Şehir", "ja": "市区町村",
            "zh-Hans": "城市", "zh-Hant": "城市", "uk": "Місто"
        ],
        "reg_nip": [
            "en": "Tax ID / NIP", "pl": "NIP firmy", "de": "Steuer-ID / USt-IdNr.", "es": "NIF / Tax ID",
            "fr": "Numéro fiscal", "pt": "CNPJ / CPF", "nl": "Btw-nummer", "it": "Partita IVA",
            "ru": "ИНН", "tr": "Vergi No", "ja": "法人番号・納税者番号",
            "zh-Hans": "税号", "zh-Hant": "統一編號 / 稅號", "uk": "ІПН / ЄДРПОУ"
        ],
        "reg_company_email": [
            "en": "Company e-mail", "pl": "Adres e-mail firmy", "de": "Firmen-E-Mail", "es": "Correo de la empresa",
            "fr": "E-mail de l'entreprise", "pt": "E-mail da empresa", "nl": "Bedrijfs-e-mail", "it": "E-mail aziendale",
            "ru": "E-mail компании", "tr": "Şirket e-postası", "ja": "会社メール",
            "zh-Hans": "公司邮箱", "zh-Hant": "公司信箱", "uk": "E-mail компанії"
        ],
        "reg_service_area": [
            "en": "Service area", "pl": "Obszar działania", "de": "Servicebereich", "es": "Área de servicio",
            "fr": "Zone d'intervention", "pt": "Área de atuação", "nl": "Werkgebied", "it": "Area di servizio",
            "ru": "Зона работы", "tr": "Hizmet alanı", "ja": "対応エリア",
            "zh-Hans": "服务区域", "zh-Hant": "服務區域", "uk": "Зона діяльності"
        ],
        "reg_choose_services": [
            "en": "Choose service type", "pl": "Wybierz rodzaj usługi", "de": "Dienstleistung wählen",
            "es": "Elegir tipo de servicio", "fr": "Choisir le type de service", "pt": "Escolher tipo de serviço",
            "nl": "Kies soort dienst", "it": "Scegli tipo di servizio", "ru": "Выберите вид услуги",
            "tr": "Hizmet türünü seçin", "ja": "サービス種別を選択",
            "zh-Hans": "选择服务类型", "zh-Hant": "選擇服務類型", "uk": "Виберіть вид послуги"
        ],
        "reg_company_desc": [
            "en": "Company description", "pl": "Opis firmy", "de": "Firmenbeschreibung", "es": "Descripción de la empresa",
            "fr": "Description de l'entreprise", "pt": "Descrição da empresa", "nl": "Bedrijfsbeschrijving", "it": "Descrizione azienda",
            "ru": "Описание компании", "tr": "Şirket açıklaması", "ja": "会社概要",
            "zh-Hans": "公司简介", "zh-Hant": "公司簡介", "uk": "Опис компанії"
        ],
        "reg_search": [
            "en": "Search", "pl": "Szukaj", "de": "Suchen", "es": "Buscar",
            "fr": "Rechercher", "pt": "Procurar", "nl": "Zoeken", "it": "Cerca",
            "ru": "Поиск", "tr": "Ara", "ja": "検索",
            "zh-Hans": "搜索", "zh-Hant": "搜尋", "uk": "Пошук"
        ],
        "reg_save": [
            "en": "Save", "pl": "Zapisz", "de": "Speichern", "es": "Guardar",
            "fr": "Enregistrer", "pt": "Salvar", "nl": "Opslaan", "it": "Salva",
            "ru": "Сохранить", "tr": "Kaydet", "ja": "保存",
            "zh-Hans": "保存", "zh-Hant": "儲存", "uk": "Зберегти"
        ],
        "reg_friends_title": [
            "en": "Would you like to inform your friends about the app for free?",
            "pl": "Czy chcesz bezpłatnie poinformować znajomych o aplikacji?",
            "de": "Möchtest du deine Freunde kostenlos über die App informieren?",
            "es": "¿Te gustaría informar a tus amigos sobre la aplicación gratis?",
            "fr": "Souhaitez-vous informer gratuitement vos amis de l'application ?",
            "pt": "Deseja informar seus amigos sobre o app gratuitamente?",
            "nl": "Wilt u uw vrienden gratis over de app informeren?",
            "it": "Vuoi informare gratuitamente i tuoi amici sull'app?",
            "ru": "Хотите бесплатно рассказать друзьям о приложении?",
            "tr": "Arkadaşlarınızı uygulama hakkında ücretsiz bilgilendirmek ister misiniz?",
            "ja": "友人にこのアプリを無料で紹介しますか？",
            "zh-Hans": "您想免费向朋友推荐此应用吗？",
            "zh-Hant": "您想免費向朋友推薦此應用程式嗎？",
            "uk": "Бажаєте безкоштовно розповісти друзям про застосунок?"
        ],
        "reg_friends_sms": [
            "en": "Invite a friend via SMS", "pl": "Zarejestruj znajomego przez SMS",
            "de": "Freund per SMS einladen", "es": "Invitar amigo por SMS",
            "fr": "Inviter un ami par SMS", "pt": "Convidar amigo por SMS",
            "nl": "Vriend uitnodigen via SMS", "it": "Invita un amico via SMS",
            "ru": "Пригласить друга по SMS", "tr": "Arkadaşını SMS ile davet et",
            "ja": "SMSで友人を招待", "zh-Hans": "通过短信邀请好友",
            "zh-Hant": "透過簡訊邀請好友", "uk": "Запросити друга через SMS"
        ],
        "reg_friends_email": [
            "en": "Invite a friend via e-mail", "pl": "Zarejestruj znajomego przez e-mail",
            "de": "Freund per E-Mail einladen", "es": "Invitar amigo por correo",
            "fr": "Inviter un ami par e-mail", "pt": "Convidar amigo por e-mail",
            "nl": "Vriend uitnodigen via e-mail", "it": "Invita un amico via e-mail",
            "ru": "Пригласить друга по e-mail", "tr": "Arkadaşını e-posta ile davet et",
            "ja": "メールで友人を招待", "zh-Hans": "通过邮件邀请好友",
            "zh-Hant": "透過郵件邀請好友", "uk": "Запросити друга через e-mail"
        ],
        "reg_friends_skip": [
            "en": "Skip inviting friends", "pl": "Pomiń zapraszanie znajomego",
            "de": "Einladung überspringen", "es": "Omitir invitación",
            "fr": "Ignorer l'invitation", "pt": "Pular convite",
            "nl": "Uitnodigen overslaan", "it": "Salta invito",
            "ru": "Пропустить приглашение", "tr": "Daveti atla",
            "ja": "招待をスキップ", "zh-Hans": "跳过邀请",
            "zh-Hant": "略過邀請", "uk": "Пропустити запрошення"
        ],

        // MARK: - Geofence, Arrival Consent, Demand Consent & All Notifications
        "drawer_geofence": [
            "en": "Geofence — arrival alerts", "pl": "Geofence — powiadomienia o przyjeździe",
            "de": "Geofence — Ankunftsbenachrichtigungen", "es": "Geofence — alertas de llegada",
            "fr": "Geofence — alertes d'arrivée", "pt": "Geofence — alertas de chegada",
            "nl": "Geofence — aankomstmeldingen", "it": "Geofence — avvisi di arrivo",
            "ru": "Geofence — уведомления о прибытии", "tr": "Geofence — varış uyarıları",
            "ja": "ジオフェンス — 到着アラート", "zh-Hans": "地理围栏 — 到达提醒",
            "zh-Hant": "地理圍欄 — 到達提醒", "uk": "Geofence — сповіщення про прибуття"
        ],
        "arrival_screen_title": [
            "en": "ServiceApp • Arrival notifications", "pl": "ServiceApp • Powiadomienia o przyjeździe",
            "de": "ServiceApp • Ankunftsbenachrichtigungen", "es": "ServiceApp • Notificaciones de llegada",
            "fr": "ServiceApp • Notifications d'arrivée", "pt": "ServiceApp • Notificações de chegada",
            "nl": "ServiceApp • Aankomstmeldingen", "it": "ServiceApp • Notifiche di arrivo",
            "ru": "ServiceApp • Уведомления о прибытии", "tr": "ServiceApp • Varış bildirimleri",
            "ja": "ServiceApp • 到着通知", "zh-Hans": "ServiceApp • 到达通知",
            "zh-Hant": "ServiceApp • 到達通知", "uk": "ServiceApp • Сповіщення про прибуття"
        ],
        "arrival_full_disclosure": [
            "en": "ServiceApp uses the provider's precise location, including when the app is closed or not in use, to notify the customer of arrival.\n\nTracking applies to accepted orders only on the day of the visit. It stops automatically upon confirmed arrival within 200 m, cancellation, or completion. The customer receives a 2 km alert only 1–2 hours before the visit, and a 200 m alert regardless of that window.\n\nLocation is sent to ServiceApp servers only to verify distance. No route history is stored. You can decline or stop tracking at any time.",
            "pl": "ServiceApp korzysta z dokładnej lokalizacji usługodawcy, także gdy aplikacja jest zamknięta lub nieużywana, aby powiadomić klienta o przyjeździe.\n\nŚledzenie dotyczy zaakceptowanych zleceń wyłącznie w dniu wizyty. Kończy się po potwierdzonym przyjeździe w promień 200 m, anulowaniu lub zakończeniu zlecenia. Klient dostaje alert 2 km tylko 1–2 godziny przed wizytą, a alert 200 m niezależnie od tego okna.\n\nLokalizacja trafia do serwera ServiceApp w celu sprawdzenia odległości. Nie zapisujemy historii trasy. Możesz odmówić lub zatrzymać śledzenie w każdej chwili.",
            "de": "ServiceApp nutzt den genauen Standort des Dienstleisters (auch im Hintergrund), um den Kunden über die Ankunft zu informieren.\n\nDie Ortung gilt nur am Tag angenommener Aufträge und endet automatisch bei Ankunft innerhalb von 200 m, Stornierung oder Abschluss. Es wird kein Routenverlauf gespeichert. Sie können jederzeit ablehnen oder stoppen.",
            "es": "ServiceApp usa la ubicación precisa del proveedor, incluso con la app cerrada, para avisar al cliente de la llegada.\n\nEl seguimiento aplica solo el día de la visita aceptada y se detiene automáticamente al llegar a 200 m, cancelar o completar. No guardamos historial de rutas.",
            "fr": "ServiceApp utilise la position précise du prestataire, y compris en arrière-plan, pour informer le client de votre arrivée.\n\nLe suivi ne s'applique qu'au jour d'une visite acceptée et s'arrête automatiquement à 200 m, en cas d'annulation ou de clôture. Aucun historique d'itinéraire n'est conservé.",
            "pt": "O ServiceApp usa a localização precisa do prestador, mesmo com o app fechado, para avisar o cliente da chegada.\n\nO rastreamento vale apenas no dia da visita aceita e para automaticamente ao chegar a 200 m, cancelar ou concluir. Não armazenamos histórico de rotas. Você pode desativar a qualquer momento.",
            "nl": "ServiceApp gebruikt de nauwkeurige locatie van de dienstverlener, ook op de achtergrond, om de klant over de aankomst te informeren.\n\nTracking geldt alleen op de dag van het geaccepteerde bezoek en stopt automatisch binnen 200 m, bij annulering of voltooiing. Er wordt geen routegeschiedenis opgeslagen.",
            "it": "ServiceApp utilizza la posizione precisa del fornitore, anche ad app chiusa, per avvisare il cliente dell'arrivo.\n\nIl tracciamento vale solo il giorno della visita accettata e si ferma automaticamente entro 200 m, in caso di annullamento o completamento. Nessuna cronologia percorsi viene salvata.",
            "ru": "ServiceApp использует точное местоположение исполнителя (в том числе в фоне) для уведомления клиента о прибытии.\n\nОтслеживание работает только в день принятого визита и автоматически отключается в радиусе 200 м, при отмене или завершении заказа. История маршрута не сохраняется.",
            "tr": "ServiceApp, müşteriye varış bildirimi göndermek için uygulama kapalıyken bile sağlayıcının hassas konumunu kullanır.\n\nTakip yalnızca kabul edilen ziyaret gününde çalışır ve 200 m içinde varışta, iptalde veya tamamlandığında otomatik durur. Rota geçmişi saklanmaz.",
            "ja": "ServiceAppは到着通知のため、アプリが閉じている間も提供者の正確な位置情報を使用します。\n\n追跡は承認済み訪問日当日のみ行われ、200m以内の到着・キャンセル・完了時に自動停止します。経路履歴は保存されません。",
            "zh-Hans": "ServiceApp 会使用服务商的精确位置（包括应用关闭时）来通知客户到达进度。\n\n仅在已接受预约当天追踪，到达 200 米内、取消或完成时自动停止。不保存路线历史。",
            "zh-Hant": "ServiceApp 會使用服務商的精確位置（包含應用程式關閉時）來通知客戶到達進度。\n\n僅在已接受預約當天追蹤，到達 200 公尺內、取消或完成時自動停止。不儲存路線歷史。",
            "uk": "ServiceApp використовує точну геолокацію виконавця (навіть у фоні), щоб повідомити клієнта про прибуття.\n\nВідстеження працює лише в день прийнятого візиту й автоматично зупиняється в межах 200 м, при скасуванні чи завершенні. Історія маршруту не зберігається."
        ],
        "arrival_status_active": [
            "en": "Consent is active. Tracking runs only for valid accepted orders on the visit day.",
            "pl": "Zgoda jest aktywna. Śledzenie uruchamia się tylko dla właściwych zleceń i działającego serwera.",
            "de": "Zustimmung ist aktiv. Ortung läuft nur für angenommene Aufträge am Besuchstag.",
            "es": "Consentimiento activo. El seguimiento funciona solo para pedidos aceptados el día de la visita.",
            "fr": "Le consentement est actif. Le suivi ne fonctionne que pour les visites acceptées le jour prévu.",
            "pt": "Consentimento ativo. O rastreamento ocorre apenas para pedidos aceitos no dia da visita.",
            "nl": "Toestemming is actief. Tracking werkt alleen voor geaccepteerde opdrachten op de bezoekdag.",
            "it": "Consenso attivo. Il tracciamento funziona solo per ordini accettati nel giorno della visita.",
            "ru": "Согласие активно. Отслеживание работает только для принятых заказов в день визита.",
            "tr": "İzin aktif. Takip yalnızca ziyaret günündeki kabul edilmiş siparişler için çalışır.",
            "ja": "同意が有効です。追跡は訪問日当日の承認済み依頼に対してのみ実行されます。",
            "zh-Hans": "同意已生效。仅在预约当天对有效已接受订单启用追踪。",
            "zh-Hant": "同意已生效。僅在預約當天對有效已接受訂單啟用追蹤。",
            "uk": "Згода активна. Відстеження працює лише для прийнятих замовлень у день візиту."
        ],
        "arrival_status_inactive": [
            "en": "Tracking is turned off. You can change your consent anytime in the Geofence menu.",
            "pl": "Śledzenie jest wyłączone. Zgody możesz zmienić w dowolnym momencie w menu Geofence.",
            "de": "Ortung ist deaktiviert. Sie können Ihre Zustimmung jederzeit im Geofence-Menü ändern.",
            "es": "El seguimiento está desactivado. Puedes cambiarlo en el menú Geofence.",
            "fr": "Le suivi est désactivé. Vous pouvez modifier votre choix dans le menu Geofence.",
            "pt": "O rastreamento está desativado. Você pode alterar no menu Geofence.",
            "nl": "Tracking is uitgeschakeld. U kunt dit op elk moment wijzigen in het Geofence-menu.",
            "it": "Il tracciamento è disattivato. Puoi modificarlo nel menu Geofence.",
            "ru": "Отслеживание отключено. Вы можете изменить согласие в меню Geofence.",
            "tr": "Takip kapalı. İzninizi istediğiniz zaman Geofence menüsünden değiştirebilirsiniz.",
            "ja": "追跡はオフです。ジオフェンスメニューからいつでも変更できます。",
            "zh-Hans": "追踪已关闭。您可以随时在地理围栏菜单中更改。",
            "zh-Hant": "追蹤已關閉。您可以隨時在地理圍欄選單中變更。",
            "uk": "Відстеження вимкнено. Ви можете змінити згоду в будь-який момент у меню Geofence."
        ],
        "arrival_check_readiness": [
            "en": "Check geofence readiness", "pl": "Sprawdź gotowość geofence", "de": "Geofence-Status prüfen",
            "es": "Verificar estado de geofence", "fr": "Vérifier l'état du geofence", "pt": "Verificar status do geofence",
            "nl": "Geofence-status controleren", "it": "Verifica stato geofence", "ru": "Проверить статус geofence",
            "tr": "Geofence durumunu kontrol et", "ja": "ジオフェンス状態を確認",
            "zh-Hans": "检查地理围栏状态", "zh-Hant": "檢查地理圍欄狀態", "uk": "Перевірити готовність geofence"
        ],
        "arrival_agree_btn": [
            "en": "I agree — configure location", "pl": "Zgadzam się — skonfiguruj lokalizację",
            "de": "Einverstanden — Standort konfigurieren", "es": "Acepto — configurar ubicación",
            "fr": "J'accepte — configurer la localisation", "pt": "Concordo — configurar localização",
            "nl": "Ik ga akkoord — locatie instellen", "it": "Accetto — configura posizione",
            "ru": "Согласен — настроить геолокацию", "tr": "Kabul ediyorum — konumu ayarla",
            "ja": "同意して位置情報を設定", "zh-Hans": "同意并配置定位",
            "zh-Hant": "同意並設定定位", "uk": "Погоджуюсь — налаштувати геолокацію"
        ],
        "arrival_stop_btn": [
            "en": "Not now / stop tracking", "pl": "Nie teraz / zatrzymaj śledzenie",
            "de": "Nicht jetzt / Ortung stoppen", "es": "Ahora no / detener seguimiento",
            "fr": "Pas maintenant / arrêter le suivi", "pt": "Agora não / parar rastreamento",
            "nl": "Niet nu / tracking stoppen", "it": "Non ora / ferma tracciamento",
            "ru": "Не сейчас / остановить отслеживание", "tr": "Şimdi değil / takibi durdur",
            "ja": "今はしない / 追跡を停止", "zh-Hans": "暂不 / 停止追踪",
            "zh-Hant": "稍後 / 停止追蹤", "uk": "Не зараз / зупинити відстеження"
        ],
        "demand_consent_title": [
            "en": "Request sharing", "pl": "Udostępnianie zapytania", "de": "Anfrage teilen",
            "es": "Compartir solicitud", "fr": "Partage de la demande", "pt": "Compartilhamento da solicitação",
            "nl": "Aanvraag delen", "it": "Condivisione richiesta", "ru": "Общий доступ к заявке",
            "tr": "Talep paylaşımı", "ja": "リクエストの共有",
            "zh-Hans": "共享请求", "zh-Hant": "共享請求", "uk": "Поширення запиту"
        ],
        "demand_consent_checkbox": [
            "en": "Share request with other matching service providers",
            "pl": "Udostępnij zapytanie także innym pasującym usługodawcom",
            "de": "Anfrage auch mit anderen passenden Dienstleistern teilen",
            "es": "Compartir solicitud con otros proveedores compatibles",
            "fr": "Partager la demande avec d'autres prestataires correspondants",
            "pt": "Compartilhar solicitação com outros prestadores compatíveis",
            "nl": "Deel aanvraag met andere geschikte dienstverleners",
            "it": "Condividi la richiesta con altri fornitori idonei",
            "ru": "Поделиться заявкой с другими подходящими исполнителями",
            "tr": "Talebi diğer uygun hizmet sağlayıcılarla paylaş",
            "ja": "他の該当するサービス提供者にもリクエストを共有する",
            "zh-Hans": "与其他匹配的服务商共享此请求",
            "zh-Hant": "與其他符合條件的服務商共享此請求",
            "uk": "Поділитися запитом з іншими відповідними виконавцями"
        ],
        "demand_consent_body": [
            "en": "This consent applies only to this request. After expanding their service area, other providers in the same category may receive its details just like the selected companies. It does not mean automatic acceptance or payment. Without consent, the request goes only to the selected companies.",
            "pl": "Zgoda dotyczy tylko tego zapytania. Po rozszerzeniu obszaru działania inni usługodawcy tej samej kategorii mogą otrzymać jego szczegóły tak jak wybrane firmy. Nie oznacza to automatycznej akceptacji ani płatności. Bez zgody zapytanie trafi tylko do wybranych firm.",
            "de": "Diese Zustimmung gilt nur für diese Anfrage. Andere Dienstleister derselben Kategorie können nach Erweiterung ihres Gebiets die Details erhalten. Ohne Zustimmung geht die Anfrage nur an die gewählten Firmen.",
            "es": "Este consentimiento aplica solo a esta solicitud. Otros proveedores de la misma categoría pueden recibir los detalles al ampliar su área. Sin consentimiento, solo va a las empresas seleccionadas.",
            "fr": "Ce consentement s'applique uniquement à cette demande. D'autres prestataires de la même catégorie pourront en recevoir les détails. Sans consentement, elle est envoyée uniquement aux entreprises sélectionnées.",
            "pt": "Este consentimento vale apenas para esta solicitação. Outros prestadores da mesma categoria podem receber os detalhes ao expandir sua área. Sem consentimento, vai apenas às empresas selecionadas.",
            "nl": "Deze toestemming geldt alleen voor deze aanvraag. Andere dienstverleners in dezelfde categorie kunnen de details ontvangen. Zonder toestemming gaat de aanvraag alleen naar geselecteerde bedrijven.",
            "it": "Questo consenso vale solo per questa richiesta. Altri fornitori della stessa categoria potranno riceverne i dettagli. Senza consenso verrà inviata solo alle aziende selezionate.",
            "ru": "Согласие действует только для этой заявки. Другие исполнители той же категории смогут получить её детали при расширении зоны. Без согласия заявка отправится только выбранным компаниям.",
            "tr": "Bu onay yalnızca bu talep için geçerlidir. Aynı kategorideki diğer sağlayıcılar alanlarını genişlettiklerinde ayrıntıları görebilir. Onay olmadan yalnızca seçili firmalara gider.",
            "ja": "この同意はこのリクエストのみに適用されます。同意しない場合、選択した業者のみに送信されます。",
            "zh-Hans": "此同意仅适用于本次请求。未同意时，请求仅发送给所选公司。",
            "zh-Hant": "此同意僅適用於本次請求。未同意時，請求僅傳送給所選公司。",
            "uk": "Згода стосується лише цього запиту. Без згоди запит отримають лише вибрані компанії."
        ],
        "demand_consent_back": [
            "en": "Back", "pl": "Wróć", "de": "Zurück", "es": "Volver",
            "fr": "Retour", "pt": "Voltar", "nl": "Terug", "it": "Indietro",
            "ru": "Назад", "tr": "Geri", "ja": "戻る",
            "zh-Hans": "返回", "zh-Hant": "返回", "uk": "Назад"
        ],
        "demand_consent_send": [
            "en": "Send request →", "pl": "Wyślij zapytanie →", "de": "Anfrage senden →", "es": "Enviar solicitud →",
            "fr": "Envoyer la demande →", "pt": "Enviar solicitação →", "nl": "Aanvraag verzenden →", "it": "Invia richiesta →",
            "ru": "Отправить заявку →", "tr": "Talebi gönder →", "ja": "リクエストを送信 →",
            "zh-Hans": "发送请求 →", "zh-Hant": "傳送請求 →", "uk": "Надіслати запит →"
        ],
        "notif_prompt_body": [
            "en": "Turn on notifications for new requests, arrival alerts, and order updates.",
            "pl": "Włącz powiadomienia, aby otrzymywać nowe zlecenia, alerty przyjazdu i aktualizacje.",
            "de": "Aktiviere Benachrichtigungen für neue Anfragen, Ankunftsmeldungen und Updates.",
            "es": "Activa las notificaciones para recibir nuevas solicitudes, avisos de llegada y actualizaciones.",
            "fr": "Activez les notifications pour les nouvelles demandes, alertes d'arrivée et mises à jour.",
            "pt": "Ative as notificações para receber novas solicitações, alertas de chegada e atualizações.",
            "nl": "Schakel meldingen in voor nieuwe aanvragen, aankomstmeldingen en updates.",
            "it": "Attiva le notifiche per nuove richieste, avvisi di arrivo e aggiornamenti.",
            "ru": "Включите уведомления о новых заявках, прибытии и обновлениях.",
            "tr": "Yeni talepler, varış uyarıları ve sipariş güncellemeleri için bildirimleri açın.",
            "ja": "新しい依頼、到着通知、更新情報を受け取るために通知をオンにしてください。",
            "zh-Hans": "开启通知以接收新请求、到达提醒和订单更新。",
            "zh-Hant": "開啟通知以接收新請求、到達提醒和訂單更新。",
            "uk": "Увімкніть сповіщення про нові заявки, прибуття та оновлення."
        ],
        "notif_arrival_200_title": [
            "en": "Your service provider is at your door.", "pl": "Usługodawca już pod Twoimi drzwiami.",
            "de": "Ihr Dienstleister steht vor der Tür.", "es": "Tu proveedor ya está en tu puerta.",
            "fr": "Votre prestataire est à votre porte.", "pt": "Seu prestador chegou!",
            "nl": "Uw dienstverlener staat voor de deur.", "it": "Il tuo fornitore è alla porta.",
            "ru": "Исполнитель уже у вашей двери.", "tr": "Hizmet sağlayıcınız kapınızda.",
            "ja": "サービス提供者が到着しました。", "zh-Hans": "服务人员已到达门口。",
            "zh-Hant": "服務人員已到達門口。", "uk": "Виконавець вже біля ваших дверей."
        ],
        "notif_arrival_200_body": [
            "en": "No waiting. They're here!", "pl": "Zero czekania. Już jest!",
            "de": "Kein Warten mehr. Er ist da!", "es": "Sin esperas. ¡Ya está aquí!",
            "fr": "Plus d'attente. Il est arrivé !", "pt": "Sem espera. Ele chegou!",
            "nl": "Niet meer wachten. Hij is er!", "it": "Nessuna attesa. È arrivato!",
            "ru": "Ожидание окончено. Уже на месте!", "tr": "Bekleme bitti. Geldi!",
            "ja": "お待たせしました。到着しています！", "zh-Hans": "无需等待，已经到了！",
            "zh-Hant": "無需等待，已經到了！", "uk": "Без очікування. Вже на місці!"
        ],
        "notif_arrival_2000_title": [
            "en": "Your service provider is on the way", "pl": "Twój usługodawca już jedzie",
            "de": "Ihr Dienstleister ist unterwegs", "es": "Tu proveedor está en camino",
            "fr": "Votre prestataire est en route", "pt": "Seu prestador está a caminho",
            "nl": "Uw dienstverlener is onderweg", "it": "Il tuo fornitore è in arrivo",
            "ru": "Ваш исполнитель уже в пути", "tr": "Hizmet sağlayıcınız yolda",
            "ja": "サービス提供者が向かっています", "zh-Hans": "您的服务人员正在路上",
            "zh-Hant": "您的服務人員正在路上", "uk": "Ваш виконавець вже в дорозі"
        ],
        "notif_arrival_2000_body": [
            "en": "Arriving in about 5 minutes, get ready for the visit",
            "pl": "Za 5 minut będzie u Ciebie, przyszykuj się na wizytę",
            "de": "Ankunft in etwa 5 Minuten, bitte bereiten Sie sich vor",
            "es": "Llegará en unos 5 minutos, prepárate para la visita",
            "fr": "Arrivée dans environ 5 minutes, préparez-vous pour la visite",
            "pt": "Chegará em cerca de 5 minutos, prepare-se para a visita",
            "nl": "Aankomst over ongeveer 5 minuten, maak u klaar voor het bezoek",
            "it": "Arrivo tra circa 5 minuti, preparati per la visita",
            "ru": "Прибудет примерно через 5 минут, подготовьтесь к визиту",
            "tr": "Yaklaşık 5 dakika içinde gelecek, ziyarete hazırlanın",
            "ja": "約5分で到着します。訪問の準備をお願いします",
            "zh-Hans": "预计约5分钟后到达，请做好准备",
            "zh-Hant": "預計約5分鐘後到達，請做好準備",
            "uk": "Прибуде приблизно за 5 хвилин, підготуйтеся до візиту"
        ],
        "notif_demand_title": [
            "en": "Service providers needed", "pl": "Brakuje usługodawców",
            "de": "Dienstleister gesucht", "es": "Se necesitan proveedores",
            "fr": "Prestataires recherchés", "pt": "Faltam prestadores na região",
            "nl": "Dienstverleners gezocht", "it": "Fornitori richiesti",
            "ru": "Требуются исполнители", "tr": "Hizmet sağlayıcı aranıyor",
            "ja": "サービス提供者が必要です", "zh-Hans": "急需服务商",
            "zh-Hant": "急需服務商", "uk": "Потрібні виконавці"
        ],
        "notif_demand_body": [
            "en": "There are %@ open requests in your area. Expand your service area to win more orders!",
            "pl": "W Twojej okolicy brakuje usługodawców, jest %@ otwartych zapytań. Zwiększ swój obszar świadczenia usług i zgarnij zlecenia",
            "de": "Es gibt %@ offene Anfragen in Ihrer Nähe. Erweitern Sie Ihren Servicebereich für mehr Aufträge!",
            "es": "Hay %@ solicitudes abiertas en tu zona. ¡Amplía tu área de servicio!",
            "fr": "Il y a %@ demandes ouvertes dans votre région. Élargissez votre zone de service !",
            "pt": "Há %@ solicitações abertas na sua região. Aumente sua área de atendimento!",
            "nl": "Er zijn %@ open aanvragen in uw regio. Vergroot uw werkgebied voor meer opdrachten!",
            "it": "Ci sono %@ richieste aperte nella tua zona. Amplia l'area di servizio!",
            "ru": "В вашем районе %@ открытых заявок. Расширьте зону обслуживания и получите больше заказов!",
            "tr": "Bölgenizde %@ açık talep var. Daha fazla iş için hizmet alanınızı genişletin!",
            "ja": "お近くのエリアに%@件の公開リクエストがあります。エリアを拡大して受注しましょう！",
            "zh-Hans": "您所在区域有 %@ 个开放请求。扩大服务区域以获取更多订单！",
            "zh-Hant": "您所在區域有 %@ 個開放請求。擴大服務區域以獲取更多訂單！",
            "uk": "У вашому районі є %@ відкритих запитів. Розширте зону послуг, щоб отримати більше замовлень!"
        ],
        "notif_new_enquiry_title": [
            "en": "A new request for you! 🚀", "pl": "Nowe zlecenie dla Ciebie! 🚀",
            "de": "Eine neue Anfrage für dich! 🚀", "es": "¡Nueva solicitud para ti! 🚀",
            "fr": "Une nouvelle demande pour vous ! 🚀", "pt": "Nova solicitação para você! 🚀",
            "nl": "Een nieuwe aanvraag voor jou! 🚀", "it": "Una nuova richiesta per te! 🚀",
            "ru": "Новая заявка для вас! 🚀", "tr": "Sizin için yeni bir talep! 🚀",
            "ja": "新しい依頼が届きました！🚀", "zh-Hans": "您有新的服务请求！🚀",
            "zh-Hant": "您有新的服務請求！🚀", "uk": "Нове замовлення для вас! 🚀"
        ],
        "notif_order_accepted_title": [
            "en": "Service provider accepted your request!", "pl": "Usługodawca przyjął Twoje zgłoszenie!",
            "de": "Dienstleister hat Ihre Anfrage angenommen!", "es": "¡El proveedor aceptó tu solicitud!",
            "fr": "Le prestataire a accepté votre demande !", "pt": "O prestador aceitou sua solicitação!",
            "nl": "De dienstverlener heeft uw aanvraag geaccepteerd!", "it": "Il fornitore ha accettato la tua richiesta!",
            "ru": "Исполнитель принял вашу заявку!", "tr": "Hizmet sağlayıcı talebinizi kabul etti!",
            "ja": "サービス提供者が依頼を承認しました！", "zh-Hans": "服务商已接受您的请求！",
            "zh-Hant": "服務商已接受您的請求！", "uk": "Виконавець прийняв вашу заявку!"
        ],
        "notif_order_completed_title": [
            "en": "Order completed! 🎉", "pl": "Zlecenie zakończone! 🎉",
            "de": "Auftrag abgeschlossen! 🎉", "es": "¡Pedido completado! 🎉",
            "fr": "Commande terminée ! 🎉", "pt": "Pedido concluído! 🎉",
            "nl": "Opdracht voltooid! 🎉", "it": "Ordine completato! 🎉",
            "ru": "Заказ завершён! 🎉", "tr": "Sipariş tamamlandı! 🎉",
            "ja": "依頼が完了しました！🎉", "zh-Hans": "订单已完成！🎉",
            "zh-Hant": "訂單已完成！🎉", "uk": "Замовлення завершено! 🎉"
        ],
        "notif_order_expired_title": [
            "en": "Order expired ⌛", "pl": "Zlecenie straciło ważność ⌛",
            "de": "Auftrag abgelaufen ⌛", "es": "Pedido expirado ⌛",
            "fr": "Demande expirée ⌛", "pt": "Pedido expirado ⌛",
            "nl": "Aanvraag verlopen ⌛", "it": "Ordine scaduto ⌛",
            "ru": "Срок заказа истёк ⌛", "tr": "Talep süresi doldu ⌛",
            "ja": "依頼の期限が切れました ⌛", "zh-Hans": "订单已过期 ⌛",
            "zh-Hant": "訂單已過期 ⌛", "uk": "Термін замовлення минув ⌛"
        ],
        "notif_promo_nearby_title": [
            "en": "Service provider nearby", "pl": "Usługodawca w pobliżu",
            "de": "Dienstleister in der Nähe", "es": "Proveedor de servicios cerca",
            "fr": "Prestataire à proximité", "pt": "Prestador de serviço por perto",
            "nl": "Dienstverlener in de buurt", "it": "Fornitore nelle vicinanze",
            "ru": "Исполнитель поблизости", "tr": "Yakınınızda hizmet sağlayıcı",
            "ja": "近くのサービス提供者", "zh-Hans": "附近的服务商",
            "zh-Hant": "附近的服務商", "uk": "Виконавець поблизу"
        ],
        "notif_promo_reminder_title": [
            "en": "Increase your visibility!", "pl": "Zwiększ swoją widoczność!",
            "de": "Steigern Sie Ihre Sichtbarkeit!", "es": "¡Aumenta tu visibilidad!",
            "fr": "Augmentez votre visibilité !", "pt": "Aumente sua visibilidade!",
            "nl": "Vergroot uw zichtbaarheid!", "it": "Aumenta la tua visibilità!",
            "ru": "Повысьте свою видимость!", "tr": "Görünürlüğünüzü artırın!",
            "ja": "認知度を高めましょう！", "zh-Hans": "提升您的曝光率！",
            "zh-Hant": "提升您的曝光率！", "uk": "Підвищте свою видимість!"
        ],
        "notif_promo_reminder_body": [
            "en": "Promote your services and get more customers in your area.",
            "pl": "Promuj swoje usługi i zdobywaj więcej klientów w swojej okolicy.",
            "de": "Bewerben Sie Ihre Dienste und gewinnen Sie mehr Kunden in Ihrer Region.",
            "es": "Promociona tus servicios y consigue más clientes en tu zona.",
            "fr": "Faites la promotion de vos services et gagnez plus de clients près de chez vous.",
            "pt": "Promova seus serviços e conquiste mais clientes na sua região.",
            "nl": "Promoot uw diensten en krijg meer klanten in uw regio.",
            "it": "Promuovi i tuoi servizi e ottieni più clienti nella tua zona.",
            "ru": "Продвигайте свои услуги и привлекайте больше клиентов в вашем районе.",
            "tr": "Hizmetlerinizi tanıtın ve bölgenizde daha fazla müşteri kazanın.",
            "ja": "サービスを宣伝して地域の顧客を増やしましょう。",
            "zh-Hans": "推广您的服务，在您所在地区获得更多客户。",
            "zh-Hant": "推廣您的服務，在您所在地區獲得更多客戶。",
            "uk": "Просувайте свої послуги та залучайте більше клієнтів у вашому районі."
        ],
        "notif_saved_search_title": [
            "en": "A good time for your request! 🔔", "pl": "Dobry moment na Twoje zlecenie! 🔔",
            "de": "Guter Zeitpunkt für Ihre Anfrage! 🔔", "es": "¡Buen momento para tu solicitud! 🔔",
            "fr": "Le bon moment pour votre demande ! 🔔", "pt": "Ótimo momento para sua solicitação! 🔔",
            "nl": "Een goed moment voor uw aanvraag! 🔔", "it": "Un buon momento per la tua richiesta! 🔔",
            "ru": "Отличное время для вашей заявки! 🔔", "tr": "Talebiniz için harika bir zaman! 🔔",
            "ja": "リクエストに最適なタイミングです！🔔", "zh-Hans": "现在正是提交请求的好时机！🔔",
            "zh-Hant": "現在正是提交請求的好時機！🔔", "uk": "Вдалий час для вашого замовлення! 🔔"
        ],
        "notif_saved_search_body": [
            "en": "The service \"%@\" is now being offered in your area!",
            "pl": "Już jest oferowana usługa \"%@\" w Twojej okolicy!",
            "de": "Der Service „%@“ wird jetzt in Ihrer Nähe angeboten!",
            "es": "¡El servicio \"%@\" ya está disponible en tu zona!",
            "fr": "Le service « %@ » est maintenant proposé dans votre secteur !",
            "pt": "O serviço \"%@\" agora está disponível na sua região!",
            "nl": "De dienst \"%@\" wordt nu in uw regio aangeboden!",
            "it": "Il servizio \"%@\" è ora disponibile nella tua zona!",
            "ru": "Услуга «%@» теперь доступна в вашем районе!",
            "tr": "\"%@\" hizmeti artık bölgenizde sunuluyor!",
            "ja": "お近くのエリアで「%@」サービスが利用可能になりました！",
            "zh-Hans": "您所在区域现已提供“%@”服务！",
            "zh-Hant": "您所在區域現已提供「%@」服務！",
            "uk": "Послуга «%@» вже доступна у вашому районі!"
        ],
        "notif_calendar_reminder_title": [
            "en": "Reminder", "pl": "Przypomnienie", "de": "Erinnerung", "es": "Recordatorio",
            "fr": "Rappel", "pt": "Lembrete", "nl": "Herinnering", "it": "Promemoria",
            "ru": "Напоминание", "tr": "Hatırlatma", "ja": "リマインダー",
            "zh-Hans": "提醒", "zh-Hant": "提醒", "uk": "Нагадування"
        ],
        "notif_whatsapp_invite_title": [
            "en": "Help us reach more people! 🙌", "pl": "Pomóż nam dotrzeć dalej! 🙌",
            "de": "Hilf uns, mehr Menschen zu erreichen! 🙌", "es": "¡Ayúdanos a llegar más lejos! 🙌",
            "fr": "Aidez-nous à toucher plus de monde ! 🙌", "pt": "Ajude-nos a alcançar mais pessoas! 🙌",
            "nl": "Help ons meer mensen te bereiken! 🙌", "it": "Aiutaci a raggiungere più persone! 🙌",
            "ru": "Помогите нам охватить больше людей! 🙌", "tr": "Daha fazla kişiye ulaşmamıza yardım et! 🙌",
            "ja": "もっと多くの人に広めるお手伝いを！🙌", "zh-Hans": "帮我们触达更多人！🙌",
            "zh-Hant": "幫我們觸及更多人！🙌", "uk": "Допоможіть нам охопити більше людей! 🙌"
        ],

        // MARK: - Twilio SMS Rate Limiter & Verification
        "reg_sms_wait": [
            "en": "An SMS code was already sent. You can request another one in %d min.",
            "pl": "Kod SMS został już wysłany. Kolejny możesz zamówić za %d min.",
            "de": "Ein SMS-Code wurde bereits gesendet. Du kannst in %d Min. einen neuen anfordern.",
            "es": "Ya se envió un código SMS. Puedes solicitar otro en %d min.",
            "fr": "Un code SMS a déjà été envoyé. Vous pourrez en demander un autre dans %d min.",
            "pt": "Um código SMS já foi enviado. Você pode solicitar outro em %d min.",
            "nl": "Er is al een SMS-code verzonden. U kunt over %d min. een nieuwe aanvragen.",
            "it": "Un codice SMS è già stato inviato. Puoi richiederne un altro tra %d min.",
            "ru": "SMS-код уже отправлен. Повторный запрос возможен через %d мин.",
            "tr": "SMS kodu zaten gönderildi. %d dk sonra yenisini isteyebilirsiniz.",
            "ja": "SMSコードは既に送信済みです。%d分後に再送信できます。",
            "zh-Hans": "短信验证码已发送。请在 %d 分钟后重试。",
            "zh-Hant": "簡訊驗證碼已發送。請於 %d 分鐘後重試。",
            "uk": "SMS-код уже надіслано. Повторний запит можливий за %d хв."
        ],
        "reg_sms_blocked": [
            "en": "SMS limit of 3 codes reached. This number is blocked. Try again in %d h.",
            "pl": "Osiągnięto limit 3 kodów SMS. Ten numer jest zablokowany. Spróbuj ponownie za %d godz.",
            "de": "Limit von 3 SMS-Codes erreicht. Diese Nummer ist gesperrt. Versuch es in %d Std. erneut.",
            "es": "Se alcanzó el límite de 3 códigos SMS. Este número está bloqueado. Inténtalo en %d h.",
            "fr": "Limite de 3 codes SMS atteinte. Ce numéro est bloqué. Réessayez dans %d h.",
            "pt": "Limite de 3 códigos SMS atingido. Este número está bloqueado. Tente novamente em %d h.",
            "nl": "Limiet van 3 SMS-codes bereikt. Dit nummer is geblokkeerd. Probeer over %d uur opnieuw.",
            "it": "Limite di 3 codici SMS raggiunto. Questo numero è bloccato. Riprova tra %d ore.",
            "ru": "Достигнут лимит из 3 SMS-кодов. Номер заблокирован. Повторите через %d ч.",
            "tr": "3 SMS kodu sınırına ulaşıldı. Bu numara engellendi. %d saat sonra tekrar deneyin.",
            "ja": "SMSコードの上限（3回）に達しました。%d時間後に再試行してください。",
            "zh-Hans": "已达到每日3次短信上限，号码暂时锁定。请 %d 小时后重试。",
            "zh-Hant": "已達每日3次簡訊上限，號碼暫時鎖定。請於 %d 小時後重試。",
            "uk": "Досягнуто ліміт 3 SMS-кодів. Номер заблоковано. Спробуйте знову за %d год."
        ],
        "reg_resend_sms": [
            "en": "Resend SMS code", "pl": "Wyślij kod SMS ponownie", "de": "SMS-Code erneut senden",
            "es": "Reenviar código SMS", "fr": "Renvoyer le code SMS", "pt": "Reenviar código SMS",
            "nl": "SMS-code opnieuw verzenden", "it": "Invia di nuovo il codice SMS", "ru": "Отправить SMS-код повторно",
            "tr": "SMS kodunu tekrar gönder", "ja": "SMSコードを再送信",
            "zh-Hans": "重新发送短信验证码", "zh-Hant": "重新發送簡訊驗證碼", "uk": "Надіслати SMS-код повторно"
        ],
        "reg_sms_countdown": [
            "en": "Next code available in: %@",
            "pl": "Następny kod możesz zamówić za: %@",
            "de": "Nächster Code verfügbar in: %@",
            "es": "Próximo código disponible en: %@",
            "fr": "Prochain code disponible dans : %@",
            "pt": "Próximo código disponível em: %@",
            "nl": "Volgende code beschikbaar over: %@",
            "it": "Prossimo codice disponibile tra: %@",
            "ru": "Следующий код через: %@",
            "tr": "Sonraki kod için kalan süre: %@",
            "ja": "次のコード送信まで: %@",
            "zh-Hans": "下次可重新获取验证码：%@",
            "zh-Hant": "下次可重新取得驗證碼：%@",
            "uk": "Наступний код можна замовити через: %@"
        ],
        "reg_sms_daily_limit_countdown": [
            "en": "Daily limit (3/day) reached. Next code in: %@",
            "pl": "Osiągnięto limit 3 kodów dziennie. Następny kod za: %@",
            "de": "Tageslimit (3/Tag) erreicht. Nächster Code in: %@",
            "es": "Límite diario (3/día) alcanzado. Próximo código en: %@",
            "fr": "Limite quotidienne (3/jour) atteinte. Prochain code dans : %@",
            "pt": "Limite diário (3/dia) atingido. Próximo código em: %@",
            "nl": "Daglimiet (3/dag) bereikt. Volgende code over: %@",
            "it": "Limite giornaliero (3/giorno) raggiunto. Prossimo codice tra: %@",
            "ru": "Достигнут дневной лимит (3/день). Следующий код через: %@",
            "tr": "Günlük sınır (3/gün) doldu. Sonraki kod için: %@",
            "ja": "1日の上限（3回）に達しました。次回まで: %@",
            "zh-Hans": "已达每日3次上限，下次可用：%@",
            "zh-Hant": "已達每日3次上限，下次可用：%@",
            "uk": "Досягнуто денний ліміт (3/день). Наступний код через: %@"
        ],
        "reg_sms_resent": [
            "en": "A new verification SMS code has been sent.", "pl": "Nowy kod weryfikacyjny SMS został wysłany.",
            "de": "Ein neuer Bestätigungscode wurde per SMS gesendet.", "es": "Se ha enviado un nuevo código de verificación SMS.",
            "fr": "Un nouveau code de vérification SMS a été envoyé.", "pt": "Um novo código de verificação SMS foi enviado.",
            "nl": "Een nieuwe verificatiecode is per SMS verzonden.", "it": "È stato inviato un nuovo codice SMS di verifica.",
            "ru": "Новый SMS-код подтверждения отправлен.", "tr": "Yeni doğrulama SMS kodu gönderildi.",
            "ja": "新しい確認用SMSコードを送信しました。", "zh-Hans": "新的短信验证码已发送。",
            "zh-Hant": "新的簡訊驗證碼已發送。", "uk": "Новий SMS-код підтвердження надіслано."
        ],
        "reg_code_invalid": [
            "en": "Enter a valid 6-character verification code.", "pl": "Wpisz poprawny 6-znakowy kod weryfikacyjny.",
            "de": "Gib einen gültigen 6-stelligen Bestätigungscode ein.", "es": "Ingresa un código de verificación válido de 6 caracteres.",
            "fr": "Saisissez un code de vérification valide à 6 caractères.", "pt": "Digite um código de verificação válido de 6 caracteres.",
            "nl": "Voer een geldige verificatiecode van 6 tekens in.", "it": "Inserisci un codice di verifica valido di 6 caratteri.",
            "ru": "Введите корректный 6-значный код подтверждения.", "tr": "Geçerli 6 karakterli doğrulama kodunu girin.",
            "ja": "有効な6文字の確認コードを入力してください。", "zh-Hans": "请输入有效的6位验证码。",
            "zh-Hant": "請輸入有效的6位驗證碼。", "uk": "Введіть коректний 6-значний код підтвердження."
        ],

        // MARK: - WhatsApp Invite Campaign & Contacts Invite
        "whatsapp_invite_title": [
            "en": "Help us reach more people! 🙌", "pl": "Pomóż nam dotrzeć dalej! 🙌",
            "de": "Hilf uns, mehr Menschen zu erreichen! 🙌", "es": "¡Ayúdanos a llegar más lejos! 🙌",
            "fr": "Aidez-nous à toucher plus de monde ! 🙌", "pt": "Ajude-nos a alcançar mais pessoas! 🙌",
            "nl": "Help ons meer mensen te bereiken! 🙌", "it": "Aiutaci a raggiungere più persone! 🙌",
            "ru": "Помогите нам охватить больше людей! 🙌", "tr": "Daha fazla kişiye ulaşmamıza yardım et! 🙌",
            "ja": "もっと多くの人に広めるお手伝いを！🙌", "zh-Hans": "帮我们触达更多人！🙌",
            "zh-Hant": "幫我們觸及更多人！🙌", "uk": "Допоможіть нам охопити більше людей! 🙌"
        ],
        "whatsapp_invite_body": [
            "en": "Send ServiceApp to a friend", "pl": "Wyślij ServiceApp znajomemu",
            "de": "Sende ServiceApp an einen Freund", "es": "Envía ServiceApp a un amigo",
            "fr": "Envoyez ServiceApp à un ami", "pt": "Envie o ServiceApp para um amigo",
            "nl": "Stuur ServiceApp naar een vriend", "it": "Invia ServiceApp a un amico",
            "ru": "Отправьте ServiceApp другу", "tr": "ServiceApp'i bir arkadaşına gönder",
            "ja": "友人にServiceAppを送る", "zh-Hans": "将 ServiceApp 分享给朋友",
            "zh-Hant": "將 ServiceApp 分享給朋友", "uk": "Надішліть ServiceApp другу"
        ],
        "whatsapp_invite_action": [
            "en": "Send via WhatsApp →", "pl": "Wyślij przez WhatsApp →",
            "de": "Per WhatsApp senden →", "es": "Enviar por WhatsApp →",
            "fr": "Envoyer via WhatsApp →", "pt": "Enviar pelo WhatsApp →",
            "nl": "Verstuur via WhatsApp →", "it": "Invia tramite WhatsApp →",
            "ru": "Отправить в WhatsApp →", "tr": "WhatsApp ile gönder →",
            "ja": "WhatsAppで送信 →", "zh-Hans": "通过 WhatsApp 发送 →",
            "zh-Hant": "透過 WhatsApp 傳送 →", "uk": "Надіслати у WhatsApp →"
        ],
        "whatsapp_invite_message": [
            "en": "Hi! 👋 Check out ServiceApp — book trusted local services fast: https://serviceapp.mobi/#/",
            "pl": "Cześć! 👋 Sprawdź aplikację ServiceApp — szybkie zamawianie sprawdzonych usług w Twojej okolicy: https://serviceapp.mobi/#/",
            "de": "Hallo! 👋 Entdecke ServiceApp — zuverlässige lokale Dienste schnell buchen: https://serviceapp.mobi/#/",
            "es": "¡Hola! 👋 Descubre ServiceApp — solicita servicios locales de confianza rápidamente: https://serviceapp.mobi/#/",
            "fr": "Salut ! 👋 Découvre ServiceApp — réservez rapidement des services locaux de confiance : https://serviceapp.mobi/#/",
            "pt": "Oi! 👋 Conheça o ServiceApp — encontre prestadores de serviços confiáveis perto de você: https://serviceapp.mobi/#/",
            "nl": "Hoi! 👋 Ontdek ServiceApp — boek snel betrouwbare lokale diensten: https://serviceapp.mobi/#/",
            "it": "Ciao! 👋 Scopri ServiceApp — prenota rapidamente servizi locali affidabili: https://serviceapp.mobi/#/",
            "ru": "Привет! 👋 Попробуй ServiceApp — быстрый заказ проверенных услуг рядом: https://serviceapp.mobi/#/",
            "tr": "Merhaba! 👋 ServiceApp'i keşfet — güvenilir yerel hizmetleri hızlıca bul: https://serviceapp.mobi/#/",
            "ja": "こんにちは！👋 ServiceAppをチェックしてみてください — 地域の信頼できるサービスを素早く予約：https://serviceapp.mobi/#/",
            "zh-Hans": "你好！👋 试试 ServiceApp — 快速预约附近值得信赖的本地服务：https://serviceapp.mobi/#/",
            "zh-Hant": "你好！👋 試試 ServiceApp — 快速預約附近值得信賴的在地服務：https://serviceapp.mobi/#/",
            "uk": "Привіт! 👋 Спробуй ServiceApp — швидке замовлення перевірених послуг поруч: https://serviceapp.mobi/#/"
        ],
        "whatsapp_invite_not_now": [
            "en": "Not now", "pl": "Nie teraz", "de": "Nicht jetzt", "es": "Ahora no",
            "fr": "Pas maintenant", "pt": "Agora não", "nl": "Niet nu", "it": "Non ora",
            "ru": "Не сейчас", "tr": "Şimdi değil", "ja": "今はしない",
            "zh-Hans": "暂不", "zh-Hant": "稍後再說", "uk": "Не зараз"
        ],
        "invite_via_whatsapp": [
            "en": "VIA WHATSAPP", "pl": "PRZEZ WHATSAPP", "de": "ÜBER WHATSAPP", "es": "POR WHATSAPP",
            "fr": "VIA WHATSAPP", "pt": "VIA WHATSAPP", "nl": "VIA WHATSAPP", "it": "VIA WHATSAPP",
            "ru": "ЧЕРЕЗ WHATSAPP", "tr": "WHATSAPP İLE", "ja": "WHATSAPPで",
            "zh-Hans": "通过 WHATSAPP", "zh-Hant": "透過 WHATSAPP", "uk": "ЧЕРЕЗ WHATSAPP"
        ],
        "invite_contacts_title_sms": [
            "en": "Invite friends by SMS", "pl": "Zaproś znajomych przez SMS",
            "de": "Freunde per SMS einladen", "es": "Invitar amigos por SMS",
            "fr": "Inviter des amis par SMS", "pt": "Convidar amigos por SMS",
            "nl": "Vrienden uitnodigen via SMS", "it": "Invita amici via SMS",
            "ru": "Пригласить друзей по SMS", "tr": "Arkadaşları SMS ile davet et",
            "ja": "SMSで友人を招待", "zh-Hans": "通过短信邀请好友",
            "zh-Hant": "透過簡訊邀請好友", "uk": "Запросити друзів через SMS"
        ],
        "invite_contacts_title_email": [
            "en": "Invite friends by e-mail", "pl": "Zaproś znajomych przez e-mail",
            "de": "Freunde per E-Mail einladen", "es": "Invitar amigos por correo",
            "fr": "Inviter des amis par e-mail", "pt": "Convidar amigos por e-mail",
            "nl": "Vrienden uitnodigen via e-mail", "it": "Invita amici via e-mail",
            "ru": "Пригласить друзей по e-mail", "tr": "Arkadaşları e-posta ile davet et",
            "ja": "メールで友人を招待", "zh-Hans": "通过邮件邀请好友",
            "zh-Hant": "透過郵件邀請好友", "uk": "Запросити друзів через e-mail"
        ],
        "invite_contacts_send": [
            "en": "Send invitations (%d)", "pl": "Wyślij zaproszenia (%d)",
            "de": "Einladungen senden (%d)", "es": "Enviar invitaciones (%d)",
            "fr": "Envoyer les invitations (%d)", "pt": "Enviar convites (%d)",
            "nl": "Uitnodigingen verzenden (%d)", "it": "Invia inviti (%d)",
            "ru": "Отправить приглашения (%d)", "tr": "Davet gönder (%d)",
            "ja": "招待を送信 (%d)", "zh-Hans": "发送邀请 (%d)",
            "zh-Hant": "發送邀請 (%d)", "uk": "Надіслати запрошення (%d)"
        ],
        "invite_contacts_empty": [
            "en": "No contacts found for this channel.", "pl": "Brak kontaktów z odpowiednim numerem telefonu lub adresem e-mail.",
            "de": "Keine passenden Kontakte gefunden.", "es": "No se encontraron contactos para este canal.",
            "fr": "Aucun contact trouvé pour ce canal.", "pt": "Nenhum contato encontrado para este canal.",
            "nl": "Geen contacten gevonden voor dit kanaal.", "it": "Nessun contatto trovato per questo canale.",
            "ru": "Подходящие контакты не найдены.", "tr": "Bu kanal için kişi bulunamadı.",
            "ja": "該当する連絡先が見つかりませんでした。", "zh-Hans": "未找到适用的联系人。",
            "zh-Hant": "找不到適用的聯絡人。", "uk": "Відповідних контактів не знайдено."
        ],
        "invite_contacts_permission": [
            "en": "Please allow Contacts access in Settings to send invitations.",
            "pl": "Zezwól na dostęp do kontaktów w Ustawieniach, aby wysłać zaproszenia.",
            "de": "Bitte erlaube den Zugriff auf Kontakte in den Einstellungen, um Einladungen zu senden.",
            "es": "Permite el acceso a Contactos en Ajustes para enviar invitaciones.",
            "fr": "Autorisez l'accès aux Contacts dans les Réglages pour envoyer des invitations.",
            "pt": "Permita o acesso aos Contatos nos Ajustes para enviar convites.",
            "nl": "Sta toegang tot Contacten toe in Instellingen om uitnodigingen te versturen.",
            "it": "Consenti l'accesso ai Contatti nelle Impostazioni per inviare inviti.",
            "ru": "Разрешите доступ к Контактам в Настройках для отправки приглашений.",
            "tr": "Davet göndermek için Ayarlar'dan Kişiler erişimine izin verin.",
            "ja": "招待を送信するには設定で連絡先へのアクセスを許可してください。",
            "zh-Hans": "请在设置中允许访问通讯录以发送邀请。",
            "zh-Hant": "請在設定中允許存取聯絡人以發送邀請。",
            "uk": "Дозвольте доступ до Контактів у Налаштуваннях, щоб надіслати запрошення."
        ],
        "invite_contacts_sent": [
            "en": "Invitations have been sent.", "pl": "Powiadomienia zostały wysłane.",
            "de": "Einladungen wurden gesendet.", "es": "Las invitaciones han sido enviadas.",
            "fr": "Les invitations ont été envoyées.", "pt": "Os convites foram enviados.",
            "nl": "Uitnodigingen zijn verzonden.", "it": "Gli inviti sono stati inviati.",
            "ru": "Приглашения отправлены.", "tr": "Davetiyeler gönderildi.",
            "ja": "招待を送信しました。", "zh-Hans": "邀请已发送。",
            "zh-Hant": "邀請已發送。", "uk": "Запрошення надіслано."
        ],
        "dial_call_action": [
            "en": "Call", "pl": "Zadzwoń", "de": "Anrufen", "es": "Llamar",
            "fr": "Appeler", "pt": "Ligar", "nl": "Bellen", "it": "Chiama",
            "ru": "Позвонить", "tr": "Ara", "ja": "発信",
            "zh-Hans": "拨打", "zh-Hant": "撥打", "uk": "Зателефонувати"
        ],
        "promo_min_recipients_notice": [
            "en": "Minimum %d recipients required (%@). Increase your service area if fewer customers are available.",
            "pl": "Wymagane minimum: %d odbiorców (%@). Zwiększ obszar usług, jeśli w zasięgu jest mniej klientów.",
            "de": "Mindestens %d Empfänger erforderlich (%@). Erweitern Sie Ihren Servicebereich bei weniger Kunden.",
            "es": "Se requieren al menos %d destinatarios (%@). Amplía tu área de servicio si hay menos clientes.",
            "fr": "Minimum %d destinataires requis (%@). Élargissez votre zone si moins de clients sont disponibles.",
            "pt": "Mínimo de %d destinatários necessário (%@). Amplie sua área de atuação se houver menos clientes.",
            "nl": "Minimaal %d ontvangers vereist (%@). Vergroot uw servicegebied als er minder klanten zijn.",
            "it": "Minimo %d destinatari richiesti (%@). Amplia la tua area se ci sono meno clienti.",
            "ru": "Минимум %d получателей (%@). Расширьте зону обслуживания, если клиентов меньше.",
            "tr": "En az %d alıcı gereklidir (%@). Daha az müşteri varsa hizmet alanınızı genişletin.",
            "ja": "最低%d人の対象が必要です（%@）。対象が少ない場合は対応エリアを拡大してください。",
            "zh-Hans": "至少需要 %d 位接收者（%@）。如客户较少，请扩大服务范围。",
            "zh-Hant": "至少需要 %d 位接收者（%@）。若客戶較少，請擴大服務範圍。",
            "uk": "Мінімум %d отримувачів (%@). Збільште зону послуг, якщо клієнтів менше."
        ],
        "promo_too_few_recipients": [
            "en": "At least %d eligible recipients are required to start a promotion (currently %d). Expand your service area to continue.",
            "pl": "Do uruchomienia promocji wymaganych jest co najmniej %d kwalifikujących się odbiorców (obecnie %d). Zwiększ obszar usług, aby kontynuować.",
            "de": "Für eine Werbung sind mindestens %d Empfänger erforderlich (derzeit %d). Erweitern Sie Ihren Servicebereich.",
            "es": "Se necesitan al menos %d destinatarios elegibles para promocionar (actualmente %d). Amplía tu área de servicio.",
            "fr": "Au moins %d destinataires éligibles sont requis (actuellement %d). Élargissez votre zone de service.",
            "pt": "São necessários pelo menos %d destinatários elegíveis (atualmente %d). Amplie sua área de serviço.",
            "nl": "Minimaal %d ontvangers vereist om te promoten (momenteel %d). Vergroot uw servicegebied.",
            "it": "Servono almeno %d destinatari idonei (attualmente %d). Amplia la tua area di servizio.",
            "ru": "Для продвижения нужно не менее %d получателей (сейчас %d). Расширьте зону обслуживания.",
            "tr": "Tanıtım için en az %d uygun alıcı gereklidir (şu an %d). Hizmet alanınızı genişletin.",
            "ja": "プロモーション開始には最低%d人の対象が必要です（現在%d人）。対応エリアを拡大してください。",
            "zh-Hans": "至少需要 %d 位符合条件的客户才能推广（当前 %d 位）。请扩大服务范围。",
            "zh-Hant": "至少需要 %d 位符合條件的客戶才能推廣（目前 %d 位）。請擴大服務範圍。",
            "uk": "Для просування потрібно щонайменше %d отримувачів (зараз %d). Збільште зону послуг."
        ],
        "promo_min_payment_pill": [
            "en": "Minimum: %d recipients • Min. charge: %@",
            "pl": "Minimum: %d odbiorców • Min. kwota: %@",
            "de": "Minimum: %d Empfänger • Mindestbetrag: %@",
            "es": "Mínimo: %d destinatarios • Importe mín.: %@",
            "fr": "Minimum : %d destinataires • Montant min. : %@",
            "pt": "Mínimo: %d destinatários • Valor mín.: %@",
            "nl": "Minimum: %d ontvangers • Min. bedrag: %@",
            "it": "Minimo: %d destinatari • Importo min.: %@",
            "ru": "Минимум: %d получателей • Мин. сумма: %@",
            "tr": "Minimum: %d alıcı • Min. tutar: %@",
            "ja": "最小：%d人 • 最低金額：%@",
            "zh-Hans": "最低：%d 位接收者 • 最低金额：%@",
            "zh-Hant": "最低：%d 位接收者 • 最低金額：%@",
            "uk": "Мінімум: %d отримувачів • Мін. сума: %@"
        ],
        "done_label": [
            "en": "Done", "pl": "Gotowe", "de": "Fertig", "es": "Listo",
            "fr": "Terminé", "pt": "Concluir", "nl": "Gereed", "it": "Fine",
            "ru": "Готово", "tr": "Bitti", "ja": "完了",
            "zh-Hans": "完成", "zh-Hant": "完成", "uk": "Готово"
        ],
        "rate_service_title": [
            "en": "Rate service", "pl": "Oceń usługę", "de": "Service bewerten", "es": "Valorar servicio",
            "fr": "Évaluer le service", "pt": "Avaliar serviço", "nl": "Dienst beoordelen", "it": "Valuta servizio",
            "ru": "Оценить услугу", "tr": "Hizmeti değerlendir", "ja": "サービスを評価",
            "zh-Hans": "评价服务", "zh-Hant": "評價服務", "uk": "Оцінити послугу"
        ],
        "rate_service_subtitle": [
            "en": "Rate your satisfaction with the service below", "pl": "Oceń w poniższej skali zadowolenie z usługi",
            "de": "Bewerten Sie Ihre Zufriedenheit mit dem Service", "es": "Valora tu satisfacción con el servicio",
            "fr": "Évaluez votre satisfaction concernant le service", "pt": "Avalie sua satisfação com o serviço",
            "nl": "Beoordeel uw tevredenheid over de dienst", "it": "Valuta la tua soddisfazione per il servizio",
            "ru": "Оцените качество выполненной услуги", "tr": "Hizmetten memnuniyetinizi puanlayın",
            "ja": "サービスの満足度を評価してください", "zh-Hans": "请在下方评价您对服务的满意度",
            "zh-Hant": "請在下方評價您對服務的滿意度", "uk": "Оцініть задоволеність наданою послугою"
        ],
        "rate_service_comment_placeholder": [
            "en": "Describe how the service was performed…", "pl": "Opisz szczegóły wykonania usługi…",
            "de": "Beschreiben Sie die Ausführung des Services…", "es": "Describe cómo se realizó el servicio…",
            "fr": "Décrivez comment le service a été réalisé…", "pt": "Descreva como o serviço foi realizado…",
            "nl": "Beschrijf hoe de dienst is uitgevoerd…", "it": "Descrivi come è stato svolto il servizio…",
            "ru": "Опишите, как была выполнена услуга…", "tr": "Hizmetin nasıl yapıldığını açıklayın…",
            "ja": "サービスの実施内容を入力してください…", "zh-Hans": "请描述服务执行情况…",
            "zh-Hant": "請描述服務執行情況…", "uk": "Опишіть деталі виконання послуги…"
        ],
        "rate_service_submit": [
            "en": "Rate service provider", "pl": "Oceń usługodawcę", "de": "Dienstleister bewerten", "es": "Valorar proveedor",
            "fr": "Évaluer le prestataire", "pt": "Avaliar prestador", "nl": "Dienstverlener beoordelen", "it": "Valuta fornitore",
            "ru": "Оценить исполнителя", "tr": "Hizmet sağlayıcıyı değerlendir", "ja": "提供者を評価",
            "zh-Hans": "提交评价", "zh-Hant": "提交評價", "uk": "Оцінити виконавця"
        ],
        "skip_label": [
            "en": "Skip", "pl": "Pomiń", "de": "Überspringen", "es": "Omitir",
            "fr": "Passer", "pt": "Pular", "nl": "Overslaan", "it": "Salta",
            "ru": "Пропустить", "tr": "Atla", "ja": "スキップ",
            "zh-Hans": "跳过", "zh-Hant": "略過", "uk": "Пропустити"
        ],
        "set_current_datetime": [
            "en": "Set current date & time", "pl": "Ustaw bieżącą datę i godzinę",
            "de": "Aktuelles Datum & Uhrzeit setzen", "es": "Establecer fecha y hora actual",
            "fr": "Date et heure actuelles", "pt": "Definir data e hora atuais",
            "nl": "Huidige datum en tijd instellen", "it": "Imposta data e ora attuali",
            "ru": "Установить текущую дату и время", "tr": "Şu anki tarih ve saati ayarla",
            "ja": "現在の日時を設定", "zh-Hans": "设为当前日期和时间",
            "zh-Hant": "設為目前日期與時間", "uk": "Встановити поточну дату і час"
        ],
        "next_step_label": [
            "en": "Next", "pl": "Przejdź dalej", "de": "Weiter", "es": "Siguiente",
            "fr": "Suivant", "pt": "Próximo", "nl": "Volgende", "it": "Avanti",
            "ru": "Далее", "tr": "İleri", "ja": "次へ",
            "zh-Hans": "下一步", "zh-Hant": "下一步", "uk": "Далі"
        ],
        "notif_now_label": [
            "en": "now", "pl": "teraz", "de": "jetzt", "es": "ahora",
            "fr": "à l'instant", "pt": "agora", "nl": "nu", "it": "ora",
            "ru": "сейчас", "tr": "şimdi", "ja": "今",
            "zh-Hans": "刚刚", "zh-Hant": "剛剛", "uk": "зараз"
        ],
        "or_label": [
            "en": "or", "pl": "lub", "de": "oder", "es": "o",
            "fr": "ou", "pt": "ou", "nl": "of", "it": "o",
            "ru": "или", "tr": "veya", "ja": "または",
            "zh-Hans": "或", "zh-Hant": "或", "uk": "або"
        ],
        "drawer_menu_header": [
            "en": "Menu", "pl": "Menu",
            "de": "Menü", "es": "Menú",
            "fr": "Menu", "pt": "Menu",
            "nl": "Menu", "it": "Menu",
            "ru": "Меню", "tr": "Menü",
            "ja": "メニュー", "zh-Hans": "菜单",
            "zh-Hant": "選單", "uk": "Меню"
        ],
        "drawer_close": [
            "en": "Close menu", "pl": "Zamknij menu",
            "de": "Menü schließen", "es": "Cerrar menú",
            "fr": "Fermer le menu", "pt": "Fechar menu",
            "nl": "Menu sluiten", "it": "Chiudi menu",
            "ru": "Закрыть меню", "tr": "Menüyü kapat",
            "ja": "メニューを閉じる", "zh-Hans": "关闭菜单",
            "zh-Hant": "關閉選單", "uk": "Закрити меню"
        ],
        "drawer_role_provider": [
            "en": "Service provider", "pl": "Usługodawca",
            "de": "Dienstleister", "es": "Proveedor de servicios",
            "fr": "Prestataire de services", "pt": "Prestador de serviços",
            "nl": "Dienstverlener", "it": "Fornitore di servizi",
            "ru": "Поставщик услуг", "tr": "Hizmet sağlayıcı",
            "ja": "サービス提供者", "zh-Hans": "服务提供商",
            "zh-Hant": "服務提供者", "uk": "Постачальник послуг"
        ],
        "drawer_sub_services": [
            "en": "Orders and enquiries", "pl": "Zlecenia i zapytania",
            "de": "Aufträge und Anfragen", "es": "Pedidos y consultas",
            "fr": "Commandes et demandes", "pt": "Pedidos e consultas",
            "nl": "Opdrachten en aanvragen", "it": "Ordini e richieste",
            "ru": "Заказы и запросы", "tr": "Siparişler ve talepler",
            "ja": "注文と問い合わせ", "zh-Hans": "订单与询价",
            "zh-Hant": "訂單與詢價", "uk": "Замовлення та запити"
        ],
        "drawer_sub_community": [
            "en": "Contact details and board", "pl": "Dane kontaktowe i zarząd",
            "de": "Kontaktdaten und Vorstand", "es": "Datos de contacto y junta",
            "fr": "Coordonnées et conseil", "pt": "Contatos e administração",
            "nl": "Contactgegevens en bestuur", "it": "Contatti e consiglio",
            "ru": "Контакты и правление", "tr": "İletişim bilgileri ve yönetim",
            "ja": "連絡先と理事会", "zh-Hans": "联系方式与管理委员会",
            "zh-Hant": "聯絡方式與管理委員會", "uk": "Контакти та правління"
        ],
        "drawer_sub_finances": [
            "en": "Balance and payments", "pl": "Saldo i płatności",
            "de": "Saldo und Zahlungen", "es": "Saldo y pagos",
            "fr": "Solde et paiements", "pt": "Saldo e pagamentos",
            "nl": "Saldo en betalingen", "it": "Saldo e pagamenti",
            "ru": "Баланс и платежи", "tr": "Bakiye ve ödemeler",
            "ja": "残高と支払い", "zh-Hans": "余额与付款",
            "zh-Hant": "餘額與付款", "uk": "Баланс і платежі"
        ],
        "drawer_sub_info": [
            "en": "Announcements and reports", "pl": "Ogłoszenia i zgłoszenia",
            "de": "Mitteilungen und Meldungen", "es": "Anuncios e incidencias",
            "fr": "Annonces et signalements", "pt": "Avisos e ocorrências",
            "nl": "Mededelingen en meldingen", "it": "Avvisi e segnalazioni",
            "ru": "Объявления и заявки", "tr": "Duyurular ve bildirimler",
            "ja": "お知らせと報告", "zh-Hans": "公告与报修",
            "zh-Hant": "公告與報修", "uk": "Оголошення та заявки"
        ],
        "drawer_sub_messages": [
            "en": "Messages from your manager", "pl": "Wiadomości od zarządcy",
            "de": "Nachrichten der Verwaltung", "es": "Mensajes de la administración",
            "fr": "Messages du gestionnaire", "pt": "Mensagens da administração",
            "nl": "Berichten van de beheerder", "it": "Messaggi dall'amministratore",
            "ru": "Сообщения от управляющего", "tr": "Yöneticiden mesajlar",
            "ja": "管理者からのメッセージ", "zh-Hans": "物业管理方的消息",
            "zh-Hant": "管理方的訊息", "uk": "Повідомлення від керуючого"
        ],
        "drawer_sub_profile": [
            "en": "Your details and services", "pl": "Twoje dane i usługi",
            "de": "Deine Daten und Dienste", "es": "Tus datos y servicios",
            "fr": "Vos données et services", "pt": "Seus dados e serviços",
            "nl": "Je gegevens en diensten", "it": "I tuoi dati e servizi",
            "ru": "Ваши данные и услуги", "tr": "Bilgileriniz ve hizmetleriniz",
            "ja": "登録情報とサービス", "zh-Hans": "您的资料与服务",
            "zh-Hant": "您的資料與服務", "uk": "Ваші дані та послуги"
        ],
        "apple_signin_no_email": [
            "en": "Apple did not share your e-mail address, so we cannot find your account. In iPhone Settings › Apple Account › Sign in with Apple, remove ServiceApp and try again.",
            "pl": "Apple nie przekazało adresu e-mail, więc nie możemy odnaleźć Twojego konta. W Ustawieniach iPhone'a › Konto Apple › Zaloguj się przez Apple usuń ServiceApp i spróbuj ponownie.",
            "de": "Apple hat deine E-Mail-Adresse nicht übermittelt, daher können wir dein Konto nicht finden. Entferne ServiceApp in den iPhone-Einstellungen › Apple Account › Mit Apple anmelden und versuche es erneut.",
            "es": "Apple no compartió tu correo electrónico, por lo que no podemos encontrar tu cuenta. En Ajustes del iPhone › Cuenta de Apple › Iniciar sesión con Apple, elimina ServiceApp e inténtalo de nuevo.",
            "fr": "Apple n'a pas transmis votre adresse e-mail, nous ne pouvons donc pas trouver votre compte. Dans Réglages de l'iPhone › Compte Apple › Se connecter avec Apple, supprimez ServiceApp puis réessayez.",
            "pt": "A Apple não compartilhou seu e-mail, por isso não conseguimos encontrar sua conta. Em Ajustes do iPhone › Conta Apple › Iniciar sessão com a Apple, remova o ServiceApp e tente novamente.",
            "nl": "Apple heeft je e-mailadres niet gedeeld, dus we kunnen je account niet vinden. Verwijder ServiceApp in iPhone-instellingen › Apple Account › Log in met Apple en probeer het opnieuw.",
            "it": "Apple non ha condiviso il tuo indirizzo e-mail, quindi non possiamo trovare il tuo account. In Impostazioni iPhone › Account Apple › Accedi con Apple, rimuovi ServiceApp e riprova.",
            "ru": "Apple не передала ваш адрес e-mail, поэтому мы не можем найти ваш аккаунт. В Настройках iPhone › Аккаунт Apple › Вход с Apple удалите ServiceApp и повторите попытку.",
            "tr": "Apple e-posta adresinizi paylaşmadı, bu yüzden hesabınızı bulamıyoruz. iPhone Ayarları › Apple Hesabı › Apple ile Giriş Yap bölümünden ServiceApp'i kaldırıp tekrar deneyin.",
            "ja": "Appleからメールアドレスが共有されなかったため、アカウントを特定できません。iPhoneの「設定」›「Appleアカウント」›「Appleでサインイン」からServiceAppを削除して、もう一度お試しください。",
            "zh-Hans": "Apple 未提供您的电子邮件地址，因此无法找到您的账号。请在 iPhone“设置”›“Apple 账户”›“通过 Apple 登录”中移除 ServiceApp 后重试。",
            "zh-Hant": "Apple 未提供您的電子郵件地址，因此無法找到您的帳號。請在 iPhone「設定」›「Apple 帳號」›「使用 Apple 登入」中移除 ServiceApp 後再試一次。",
            "uk": "Apple не передала вашу адресу e-mail, тому ми не можемо знайти ваш обліковий запис. У Параметрах iPhone › Обліковий запис Apple › Вхід з Apple видаліть ServiceApp і спробуйте ще раз."
        ],
        "apple_signin_failed": [
            "en": "Sign in with Apple failed. Please try again.",
            "pl": "Logowanie przez Apple nie powiodło się. Spróbuj ponownie.",
            "de": "Die Anmeldung mit Apple ist fehlgeschlagen. Bitte versuche es erneut.",
            "es": "No se pudo iniciar sesión con Apple. Inténtalo de nuevo.",
            "fr": "La connexion avec Apple a échoué. Veuillez réessayer.",
            "pt": "Não foi possível entrar com a Apple. Tente novamente.",
            "nl": "Inloggen met Apple is mislukt. Probeer het opnieuw.",
            "it": "Accesso con Apple non riuscito. Riprova.",
            "ru": "Не удалось войти через Apple. Повторите попытку.",
            "tr": "Apple ile giriş başarısız oldu. Lütfen tekrar deneyin.",
            "ja": "Appleでのサインインに失敗しました。もう一度お試しください。",
            "zh-Hans": "通过 Apple 登录失败，请重试。",
            "zh-Hant": "使用 Apple 登入失敗，請再試一次。",
            "uk": "Не вдалося увійти через Apple. Спробуйте ще раз."
        ],
        "promote_service": [
            "en": "Promote service", "de": "Dienst bewerben", "es": "Promocionar servicio",
            "fr": "Promouvoir le service", "pt": "Promover serviço", "nl": "Dienst promoten",
            "it": "Promuovi servizio", "ru": "Продвигать услугу", "tr": "Hizmeti tanıt",
            "ja": "サービスを宣伝", "zh-Hans": "推广服务", "zh-Hant": "推廣服務", "uk": "Просувати послугу"
        ],
        "app_settings_title": [
            "en": "Settings", "pt": "Configurações", "es": "Ajustes", "de": "Einstellungen",
            "fr": "Paramètres", "it": "Impostazioni", "nl": "Instellingen", "ru": "Настройки",
            "tr": "Ayarlar", "ja": "設定", "zh-Hans": "设置", "zh-Hant": "設定", "uk": "Налаштування"
        ],
        "notif_lang_section": [
            "en": "Notification & Information Language",
            "pt": "Idioma de notificações e informações",
            "es": "Idioma de notificaciones e información",
            "de": "Sprache für Benachrichtigungen & Infos",
            "fr": "Langue des notifications et informations",
            "it": "Lingua di notifiche e informazioni",
            "nl": "Taal voor meldingen en informatie",
            "ru": "Язык уведомлений и информации",
            "tr": "Bildirim ve bilgi dili",
            "ja": "通知・情報の言語",
            "zh-Hans": "通知与信息语言",
            "zh-Hant": "通知與資訊語言",
            "uk": "Мова сповіщень та інформації"
        ],
        "notif_lang_desc": [
            "en": "Select the language in which you want to receive notifications, call summaries, and app information.",
            "pt": "Escolha o idioma em que deseja receber notificações, resumos de chamadas e informações no aplicativo.",
            "es": "Selecciona el idioma en el que deseas recibir notificaciones, resúmenes de llamadas e información.",
            "de": "Wählen Sie die Sprache für Benachrichtigungen, Gesprächszusammenfassungen und App-Informationen.",
            "fr": "Choisissez la langue dans laquelle vous souhaitez recevoir vos notifications, résumés d'appels et informations.",
            "it": "Seleziona la lingua in cui desideri ricevere notifiche, riepiloghi chiamate e informazioni.",
            "nl": "Kies de taal waarin u meldingen, gesprekssamenvattingen en informatie wilt ontvangen.",
            "ru": "Выберите язык, на котором вы хотите получать уведомления, сводки звонков и информацию.",
            "tr": "Bildirimleri, arama özetlerini ve uygulama bilgilerini almak istediğiniz dili seçin.",
            "ja": "通知、通話の概要、アプリ情報を受け取る言語を選択してください。",
            "zh-Hans": "选择您希望接收通知、通话摘要和应用信息的语言。",
            "zh-Hant": "選擇您希望接收通知、通話摘要與應用程式資訊的語言。",
            "uk": "Виберіть мову, якою ви хочете отримувати сповіщення, підсумки дзвінків та інформацію."
        ],
        "notif_lang_saved": [
            "en": "Language saved", "pt": "Idioma salvo", "es": "Idioma guardado",
            "de": "Sprache gespeichert", "fr": "Langue enregistrée", "it": "Lingua salvata",
            "nl": "Taal opgeslagen", "ru": "Язык сохранён", "tr": "Dil kaydedildi",
            "ja": "言語を保存しました", "zh-Hans": "语言已保存", "zh-Hant": "語言已儲存", "uk": "Мову збережено"
        ],
        "rec_play_original": [
            "en": "Play original call", "pt": "Reproduzir chamada original", "es": "Reproducir llamada original",
            "de": "Originalanruf abspielen", "fr": "Écouter l'appel original", "it": "Riproduci chiamata originale",
            "nl": "Origineel gesprek afspelen", "ru": "Оригинал разговора", "tr": "Orijinal aramayı oynat",
            "ja": "元の通話を再生", "zh-Hans": "播放原语言通话", "zh-Hant": "播放原語言通話", "uk": "Відтворити оригінал розмови"
        ],
        "rec_play_my_lang": [
            "en": "Play in my language", "pt": "Reproduzir no meu idioma", "es": "Reproducir en mi idioma",
            "de": "In meiner Sprache abspielen", "fr": "Écouter dans ma langue", "it": "Riproduci nella mia lingua",
            "nl": "Afspelen in mijn taal", "ru": "На моём языке", "tr": "Kendi dilimde oynat",
            "ja": "自分の言語で再生", "zh-Hans": "用我的语言播放", "zh-Hant": "用我的語言播放", "uk": "Відтворити моєю мовою"
        ],
        "rec_translating": [
            "en": "Translating conversation…", "pt": "Traduzindo conversa…", "es": "Traduciendo conversación…",
            "de": "Gespräch wird übersetzt…", "fr": "Traduction de la conversation…", "it": "Traduzione conversazione…",
            "nl": "Gesprek vertalen…", "ru": "Перевод разговора…", "tr": "Konuşma çevriliyor…",
            "ja": "会話を翻訳中…", "zh-Hans": "正在翻译对话…", "zh-Hant": "正在翻譯對話…", "uk": "Переклад розмови…"
        ],
        "rec_c1_1": [
            "en": "Good morning, ServiceApp AI Receptionist. Could you please tell me your first and last name?",
            "pt": "Bom dia, recepcionista virtual do ServiceApp. Pode me informar seu nome e sobrenome, por favor?",
            "es": "Buenos días, recepcionista virtual de ServiceApp. ¿Me puede indicar su nombre y apellido, por favor?",
            "de": "Guten Morgen, KI-Rezeption von ServiceApp. Könnten Sie mir bitte Ihren Vor- und Nachnamen nennen?",
            "fr": "Bonjour, réceptionniste IA ServiceApp. Pourriez-vous m'indiquer votre prénom et votre nom ?",
            "it": "Buongiorno, reception IA di ServiceApp. Può dirmi nome e cognome, per favore?",
            "nl": "Goedemorgen, AI-receptie van ServiceApp. Mag ik uw voor- en achternaam?",
            "ru": "Доброе утро, ИИ-ресепшен ServiceApp. Назовите, пожалуйста, ваши имя и фамилию.",
            "tr": "Günaydın, ServiceApp yapay zeka resepsiyonu. Lütfen adınızı ve soyadınızı söyler misiniz?",
            "ja": "おはようございます、ServiceApp AI受付です。お名前（フルネーム）を教えていただけますか？",
            "zh-Hans": "早上好，这里是 ServiceApp 智能前台。请问您的姓名是？",
            "zh-Hant": "早安，這裡是 ServiceApp 智慧前台。請問您的姓名是？",
            "uk": "Доброго ранку, ШІ-рецепція ServiceApp. Назвіть, будь ласка, ваше ім'я та прізвище."
        ],
        "rec_c1_2": [
            "en": "Good morning, my name is Pedro Silva.",
            "pt": "Bom dia, meu nome é Pedro Silva.",
            "es": "Buenos días, me llamo Pedro Silva.",
            "de": "Guten Morgen, mein Name ist Pedro Silva.",
            "fr": "Bonjour, je m'appelle Pedro Silva.",
            "it": "Buongiorno, mi chiamo Pedro Silva.",
            "nl": "Goedemorgen, mijn naam is Pedro Silva.",
            "ru": "Доброе утро, меня зовут Педро Силва.",
            "tr": "Günaydın, adım Pedro Silva.",
            "ja": "おはようございます、ペドロ・シルバと申します。",
            "zh-Hans": "早上好，我叫 Pedro Silva。",
            "zh-Hant": "早安，我叫 Pedro Silva。",
            "uk": "Доброго ранку, мене звати Педро Сілва."
        ],
        "rec_c1_3": [
            "en": "Thank you, Pedro. What issue or problem would you like to discuss?",
            "pt": "Obrigada, Pedro. Qual problema ou assunto o senhor gostaria de tratar?",
            "es": "Gracias, Pedro. ¿Qué problema o asunto desea comentar?",
            "de": "Danke, Pedro. Welches Problem oder Anliegen möchten Sie besprechen?",
            "fr": "Merci, Pedro. Quel problème ou sujet souhaitez-vous aborder ?",
            "it": "Grazie, Pedro. Quale problema o argomento desidera discutere?",
            "nl": "Dank u, Pedro. Welk probleem wilt u bespreken?",
            "ru": "Спасибо, Педро. Какую проблему или вопрос вы хотите обсудить?",
            "tr": "Teşekkürler Pedro. Hangi sorunu veya konuyu görüşmek istiyorsunuz?",
            "ja": "ありがとうございます。どのようなご相談・お困りごとでしょうか？",
            "zh-Hans": "谢谢您，Pedro。请问您想沟通什么问题？",
            "zh-Hant": "謝謝您，Pedro。請問您想溝通什麼問題？",
            "uk": "Дякую, Педро. Яку проблему чи питання ви хочете обговорити?"
        ],
        "rec_c1_4": [
            "en": "My kitchen tap is leaking badly and needs repair.",
            "pt": "A torneira da minha cozinha está vazando bastante e precisa de conserto.",
            "es": "El grifo de mi cocina pierde mucha agua y necesita reparación.",
            "de": "Mein Küchenwasserhahn tropft stark und muss repariert werden.",
            "fr": "Le robinet de ma cuisine fuit beaucoup et doit être réparé.",
            "it": "Il rubinetto della cucina perde molta acqua e va riparato.",
            "nl": "Mijn keukenkraan lekt flink en moet gerepareerd worden.",
            "ru": "На кухне сильно течёт кран, нужен ремонт.",
            "tr": "Mutfak musluğum su kaçırıyor, tamir edilmesi gerekiyor.",
            "ja": "キッチンの蛇口から水漏れしていて修理をお願いしたいです。",
            "zh-Hans": "我家厨房水龙头漏水严重，需要维修。",
            "zh-Hant": "我家廚房水龍頭漏水嚴重，需要維修。",
            "uk": "На кухні сильно протікає кран, потрібен ремонт."
        ],
        "rec_c1_5": [
            "en": "Would you like the specialist to call you back, or would you like to book an appointment — and if so, for what date and time?",
            "pt": "O senhor prefere que o profissional retorne a ligação ou deseja agendar uma visita — e para qual data e horário?",
            "es": "¿Prefiere que le devuelvan la llamada o desea agendar una cita — y para qué fecha y hora?",
            "de": "Möchten Sie einen Rückruf oder möchten Sie einen Termin buchen — und für welches Datum und welche Uhrzeit?",
            "fr": "Souhaitez-vous être rappelé ou prendre rendez-vous — et à quelle date et heure ?",
            "it": "Preferisce essere richiamato o fissare un appuntamento — e per quale data e ora?",
            "nl": "Wilt u teruggebeld worden of een afspraak inplannen — en op welke datum en tijd?",
            "ru": "Вы хотите, чтобы вам перезвонили, или записаться на встречу — и на какую дату и время?",
            "tr": "Sizi geri aramalarını mı istersiniz, yoksa randevu mu almak istersiniz — hangi tarih ve saat için?",
            "ja": "折り返しのお電話をご希望ですか、それとも訪問予約をご希望ですか？ご希望の日時も教えてください。",
            "zh-Hans": "您希望对方给您回电，还是预约上门时间？如果预约，请告知日期和时间。",
            "zh-Hant": "您希望對方給您回電，還是預約上門時間？如果預約，請告知日期和時間。",
            "uk": "Бажаєте, щоб вам передзвонили, чи записатися на зустріч — і на яку дату та годину?"
        ],
        "rec_c1_6": [
            "en": "I'd like to book an appointment for Thursday at 09:00.",
            "pt": "Quero agendar uma visita para quinta-feira às 09:00.",
            "es": "Quiero agendar una cita para el jueves a las 09:00.",
            "de": "Ich möchte einen Termin für Donnerstag um 09:00 Uhr buchen.",
            "fr": "Je voudrais prendre rendez-vous pour jeudi à 09h00.",
            "it": "Vorrei fissare un appuntamento per giovedì alle 09:00.",
            "nl": "Ik wil graag een afspraak boeken voor donderdag om 09:00 uur.",
            "ru": "Хочу записаться на встречу в четверг на 09:00.",
            "tr": "Perşembe saat 09:00 için randevu almak istiyorum.",
            "ja": "木曜日の朝9時に予約したいです。",
            "zh-Hans": "我想预约周四上午 09:00。",
            "zh-Hant": "我想預約週四上午 09:00。",
            "uk": "Хочу записатися на зустріч у четвер о 09:00."
        ],
        "rec_c1_7": [
            "en": "Thursday at 09:00 is available. What is the exact address where the specialist should arrive?",
            "pt": "Quinta-feira às 09:00 está disponível. Qual é o endereço completo onde o profissional deve comparecer?",
            "es": "El jueves a las 09:00 está disponible. ¿Cuál es la dirección exacta a la que debe acudir?",
            "de": "Donnerstag 09:00 Uhr ist frei. Wie lautet die genaue Adresse für den Besuch?",
            "fr": "Jeudi à 09h00 est disponible. Quelle est l'adresse exacte où le professionnel doit se rendre ?",
            "it": "Giovedì alle 09:00 è libero. Qual è l'indirizzo esatto dove deve recarsi?",
            "nl": "Donderdag om 09:00 uur is vrij. Wat is het adres waar de vakman naartoe moet komen?",
            "ru": "Четверг в 09:00 свободен. Подскажите точный адрес, куда должен приехать специалист?",
            "tr": "Perşembe 09:00 uygun. Uzmanın gelmesi gereken tam adres nedir?",
            "ja": "木曜日の9時は空いております。訪問先の正確なご住所を教えていただけますか？",
            "zh-Hans": "周四 09:00 可以安排。请问服务人员上门的详细地址是哪里？",
            "zh-Hant": "週四 09:00 可以安排。請問服務人員上門的詳細地址是哪裡？",
            "uk": "Четвер о 09:00 вільний. Назвіть точну адресу, куди має приїхати спеціаліст?"
        ],
        "rec_c1_8": [
            "en": "Rua Augusta 120, apartment 14, São Paulo.",
            "pt": "Rua Augusta 120, apartamento 14, São Paulo.",
            "es": "Rua Augusta 120, apartamento 14, São Paulo.",
            "de": "Rua Augusta 120, Wohnung 14, São Paulo.",
            "fr": "Rua Augusta 120, appartement 14, São Paulo.",
            "it": "Rua Augusta 120, interno 14, São Paulo.",
            "nl": "Rua Augusta 120, appartement 14, São Paulo.",
            "ru": "Rua Augusta 120, кв. 14, Сан-Паулу.",
            "tr": "Rua Augusta 120, daire 14, São Paulo.",
            "ja": "サンパウロ、Rua Augusta 120、14号室です。",
            "zh-Hans": "圣保罗 Rua Augusta 120 号 14 室。",
            "zh-Hant": "聖保羅 Rua Augusta 120 號 14 室。",
            "uk": "Rua Augusta 120, кв. 14, Сан-Паулу."
        ],
        "rec_c1_9": [
            "en": "Booked for Pedro Silva: tap repair on Thursday at 09:00, Rua Augusta 120. Thank you!",
            "pt": "Agendado para Pedro Silva: conserto de torneira na quinta-feira às 09:00, Rua Augusta 120. Obrigada!",
            "es": "Reservado para Pedro Silva: reparación de grifo el jueves a las 09:00, Rua Augusta 120. ¡Gracias!",
            "de": "Gebucht für Pedro Silva: Wasserhahnreparatur am Donnerstag um 09:00 Uhr, Rua Augusta 120. Danke!",
            "fr": "Réservé pour Pedro Silva : réparation de robinet jeudi à 09h00, Rua Augusta 120. Merci !",
            "it": "Prenotato per Pedro Silva: riparazione rubinetto giovedì ore 09:00, Rua Augusta 120. Grazie!",
            "nl": "Geboekt voor Pedro Silva: kraanreparatie donderdag 09:00, Rua Augusta 120. Bedankt!",
            "ru": "Записано для Педро Силва: ремонт крана в четверг в 09:00, Rua Augusta 120. Спасибо!",
            "tr": "Pedro Silva için kaydedildi: Perşembe 09:00 musluk tamiri, Rua Augusta 120. Teşekkürler!",
            "ja": "ペドロ・シルバ様、木曜日9:00にRua Augusta 120で蛇口修理をご予約いたしました。ありがとうございます！",
            "zh-Hans": "已为 Pedro Silva 预约：周四 09:00 水龙头维修，地址 Rua Augusta 120。谢谢！",
            "zh-Hant": "已為 Pedro Silva 預約：週四 09:00 水龍頭維修，地址 Rua Augusta 120。謝謝！",
            "uk": "Записано для Педро Сілва: ремонт крана у четвер о 09:00, Rua Augusta 120. Дякую!"
        ],
        "rec_c2_2": [
            "en": "Hi, my name is Ana Costa. I need air-conditioning maintenance — by the way, what brand of AC should I buy?",
            "pt": "Olá, meu nome é Ana Costa. Preciso de manutenção no ar-condicionado — aliás, qual marca você recomenda comprar?",
            "es": "Hola, soy Ana Costa. Necesito mantenimiento de aire acondicionado — por cierto, ¿qué marca me recomienda comprar?",
            "de": "Hallo, ich heiße Ana Costa. Ich brauche eine Klimaanlagenwartung — welche Marke empfehlen Sie übrigens?",
            "fr": "Bonjour, je suis Ana Costa. J'ai besoin d'un entretien de climatisation — au fait, quelle marque conseillez-vous ?",
            "it": "Salve, sono Ana Costa. Ho bisogno di manutenzione al climatizzatore — a proposito, che marca mi consiglia?",
            "nl": "Hallo, ik ben Ana Costa. Ik heb airco-onderhoud nodig — welk merk raadt u trouwens aan?",
            "ru": "Здравствуйте, меня зовут Ана Коста. Нужно обслуживание кондиционера — кстати, какую марку лучше купить?",
            "tr": "Merhaba, ben Ana Costa. Klima bakımı gerekiyor — bu arada hangi marka klima önerirsiniz?",
            "ja": "こんにちは、アナ・コスタです。エアコン点検をお願いしたいのですが、おすすめのメーカーはありますか？",
            "zh-Hans": "您好，我是 Ana Costa，需要空调保养——顺便问一下买什么牌子的空调好？",
            "zh-Hant": "您好，我是 Ana Costa，需要冷氣保養——順便問一下買什麼牌子的冷氣好？",
            "uk": "Вітаю, мене звати Ана Коста. Потрібне обслуговування кондиціонера — до речі, яку марку порадите?"
        ],
        "rec_c2_3": [
            "en": "I'm sorry, I only answer calls to save notes or book appointments — please discuss other topics directly with the specialist. Would you like a call back, or to schedule a date and time?",
            "pt": "Peço desculpas, apenas atendo para registrar recados ou agendar horários — outros assuntos devem ser tratados diretamente com o profissional. Prefere retorno de ligação ou agendar data e hora?",
            "es": "Disculpe, solo atiendo para anotar recados o agendar citas; otros temas debe comentarlos con el especialista. ¿Prefiere que le llame o agendar fecha y hora?",
            "de": "Entschuldigung, ich nehme nur Notizen auf oder vereinbare Termine — weitere Fragen besprechen Sie bitte direkt mit dem Fachmann. Wünschen Sie einen Rückruf oder einen Termin?",
            "fr": "Je suis désolée, je prends uniquement les notes ou les rendez-vous — les autres sujets doivent être vus avec le spécialiste. Préférez-vous un rappel ou fixer une date et heure ?",
            "it": "Mi scusi, rispondo solo per registrare note o fissare appuntamenti; gli altri argomenti vanno discussi con il professionista. Preferisce essere richiamata o fissare data e ora?",
            "nl": "Sorry, ik neem alleen notities aan of plan afspraken in — andere vragen bespreekt u met de specialist. Wilt u teruggebeld worden of een datum en tijd kiezen?",
            "ru": "Извините, я только записываю заметки или назначаю встречи — остальные вопросы нужно обсудить со специалистом. Вам перезвонить или запишем дату и время?",
            "tr": "Özür dilerim, yalnızca not alıyor veya randevu oluşturuyorum; diğer konuları uzmanla görüşebilirsiniz. Geri aranmak mı yoksa tarih ve saat belirlemek mi istersiniz?",
            "ja": "恐れ入りますが、私はご用件の記録と予約受付のみ行っており、その他のご質問は担当者へ直接お願いいたします。折り返しをご希望ですか、日時予約をご希望ですか？",
            "zh-Hans": "抱歉，我仅负责记录留言或预约时间，其他问题请直接与专业人员沟通。请问您希望回电还是预约日期和时间？",
            "zh-Hant": "抱歉，我僅負責記錄留言或預約時間，其他問題請直接與專業人員溝通。請問您希望回電還是預約日期和時間？",
            "uk": "Перепрошую, я лише записую нотатки або бронюю зустрічі — інші питання потрібно обговорити зі спеціалістом. Вам передзвонити чи узгодимо дату й час?"
        ],
        "rec_c2_4": [
            "en": "Understood, let's book Friday at 14:00. The address is Av. Paulista 900, São Paulo.",
            "pt": "Entendido, vamos agendar para sexta-feira às 14:00. O endereço é Av. Paulista 900, São Paulo.",
            "es": "Entendido, agendemos el viernes a las 14:00. La dirección es Av. Paulista 900, São Paulo.",
            "de": "Verstanden, buchen wir Freitag um 14:00 Uhr. Die Adresse ist Av. Paulista 900, São Paulo.",
            "fr": "Compris, réservons vendredi à 14h00. L'adresse est Av. Paulista 900, São Paulo.",
            "it": "Capito, prenotiamo venerdì alle 14:00. L'indirizzo è Av. Paulista 900, São Paulo.",
            "nl": "Begrepen, laten we vrijdag om 14:00 boeken. Het adres is Av. Paulista 900, São Paulo.",
            "ru": "Понятно, давайте на пятницу в 14:00. Адрес: Av. Paulista 900, Сан-Паулу.",
            "tr": "Anlaşıldı, Cuma 14:00 için randevu alalım. Adres Av. Paulista 900, São Paulo.",
            "ja": "わかりました、金曜日の14:00でお願いします。住所はサンパウロのAv. Paulista 900です。",
            "zh-Hans": "明白了，预约周五 14:00，地址是圣保罗 Av. Paulista 900。",
            "zh-Hant": "明白了，預約週五 14:00，地址是聖保羅 Av. Paulista 900。",
            "uk": "Зрозуміло, запишіть на п'ятницю о 14:00. Адреса: Av. Paulista 900, Сан-Паулу."
        ],
        "rec_c2_5": [
            "en": "Confirmed for Ana Costa: Friday at 14:00 at Av. Paulista 900. Thank you!",
            "pt": "Confirmado para Ana Costa: sexta-feira às 14:00 na Av. Paulista 900. Obrigada!",
            "es": "Confirmado para Ana Costa: viernes a las 14:00 en Av. Paulista 900. ¡Gracias!",
            "de": "Bestätigt für Ana Costa: Freitag 14:00 Uhr, Av. Paulista 900. Vielen Dank!",
            "fr": "Confirmé pour Ana Costa : vendredi à 14h00 au Av. Paulista 900. Merci !",
            "it": "Confermato per Ana Costa: venerdì ore 14:00 in Av. Paulista 900. Grazie!",
            "nl": "Bevestigd voor Ana Costa: vrijdag 14:00 op Av. Paulista 900. Bedankt!",
            "ru": "Подтверждено для Ана Коста: пятница 14:00, Av. Paulista 900. Спасибо!",
            "tr": "Ana Costa için onaylandı: Cuma 14:00, Av. Paulista 900. Teşekkürler!",
            "ja": "アナ・コスタ様、金曜日14:00にAv. Paulista 900で予約を確定しました。ありがとうございます！",
            "zh-Hans": "已为 Ana Costa 确认预约：周五 14:00，Av. Paulista 900。谢谢！",
            "zh-Hant": "已為 Ana Costa 確認預約：週五 14:00，Av. Paulista 900。謝謝！",
            "uk": "Підтверджено для Ана Коста: п'ятниця о 14:00, Av. Paulista 900. Дякую!"
        ],
        "rec_c3_2": [
            "en": "Hello, my name is Mateo García. I want to discuss an electrical inspection.",
            "pt": "Olá, meu nome é Mateo García. Quero falar sobre uma revisão elétrica.",
            "es": "Hola, me llamo Mateo García. Quiero comentar una revisión eléctrica.",
            "de": "Hallo, ich heiße Mateo García. Es geht um eine Elektroprüfung.",
            "fr": "Bonjour, je m'appelle Mateo García. C'est au sujet d'une vérification électrique.",
            "it": "Salve, mi chiamo Mateo García. Vorrei parlare di un controllo elettrico.",
            "nl": "Hallo, ik heet Mateo García. Het gaat over een elektrische keuring.",
            "ru": "Здравствуйте, меня зовут Матео Гарсия. Хочу обсудить проверку электрики.",
            "tr": "Merhaba, adım Mateo García. Elektrik kontrolü hakkında görüşmek istiyorum.",
            "ja": "こんにちは、マテオ・ガルシアです。電気設備の点検について相談したいです。",
            "zh-Hans": "您好，我叫 Mateo García，想咨询电路检查的问题。",
            "zh-Hant": "您好，我叫 Mateo García，想諮詢電路檢查的問題。",
            "uk": "Вітаю, мене звати Матео Гарсія. Хочу обговорити перевірку електрики."
        ],
        "rec_c3_3": [
            "en": "I prefer that the specialist calls me back first — please don't book an appointment yet.",
            "pt": "Prefiro que o profissional me ligue de volta primeiro — não precisa agendar visita agora.",
            "es": "Prefiero que la persona me devuelva la llamada primero — no reserve cita todavía.",
            "de": "Ich möchte lieber zuerst zurückgerufen werden — bitte noch keinen Termin buchen.",
            "fr": "Je préfère que la personne me rappelle d'abord — ne fixez pas de rendez-vous maintenant.",
            "it": "Preferisco essere richiamato prima — non fissi alcun appuntamento per ora.",
            "nl": "Ik word liever eerst teruggebeld — plan nu nog geen afspraak in.",
            "ru": "Я предпочитаю, чтобы мне сначала перезвонили — встречу пока не бронируйте.",
            "tr": "Önce beni geri aramasını tercih ederim — şimdilik randevu oluşturmayın.",
            "ja": "今は予約せず、先に担当者から折り返し電話をいただきたいです。",
            "zh-Hans": "我希望对方先给我回电，暂时不要预约上门。",
            "zh-Hant": "我希望對方先給我回電，暫時不要預約上門。",
            "uk": "Я хочу, щоб мені спочатку передзвонили — зустріч поки не бронюйте."
        ],
        "rec_c3_4": [
            "en": "Of course, Mateo García. I did not book an appointment — I saved your note and call-back request. Thank you!",
            "pt": "Com certeza, Mateo García. Não agendei visita — registrei sua nota e o pedido de retorno de ligação. Obrigada!",
            "es": "Por supuesto, Mateo García. No he reservado cita; dejé anotado su problema y la solicitud de llamada. ¡Gracias!",
            "de": "Natürlich, Mateo García. Ich habe keinen Termin gebucht, sondern Ihre Notiz mit Rückrufbitte gespeichert. Danke!",
            "fr": "Bien sûr, Mateo García. Je n'ai pas fixé de rendez-vous — j'ai enregistré votre note et demande de rappel. Merci !",
            "it": "Certamente, Mateo García. Non ho fissato alcun appuntamento: ho salvato la nota e la richiesta di richiamata. Grazie!",
            "nl": "Natuurlijk, Mateo García. Ik heb geen afspraak geboekt, maar uw notitie en terugbelverzoek opgeslagen. Bedankt!",
            "ru": "Конечно, Матео Гарсия. Встречу не бронирую — я сохранила вашу заметку и просьбу перезвонить. Спасибо!",
            "tr": "Tabii Mateo García. Randevu oluşturmadım; notunuzu ve geri arama talebinizi kaydettim. Teşekkürler!",
            "ja": "承知いたしました、マテオ・ガルシア様。予約は行わず、ご用件のメモと折り返し依頼を記録しました。ありがとうございます！",
            "zh-Hans": "好的，Mateo García。我没有预约上门，已记录您的问题和回电请求。谢谢！",
            "zh-Hant": "好的，Mateo García。我沒有預約上門，已記錄您的問題與回電請求。謝謝！",
            "uk": "Звісно, Матео Гарсія. Зустріч не бронюю — я зберегла вашу нотатку та прохання передзвонити. Дякую!"
        ]
    ]
}
