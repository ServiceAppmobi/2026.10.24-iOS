//
//  ReceptionistScreens.swift
//  ServiceApp — "Moja Recepcjonistka" (AI receptionist): home, settings, call summary, live call, help.
//
//  Demo example calls use the natural recordings from receptionist.serviceapp.mobi
//  (ServiceApp-owned website audio, /audio/{language}-{scenario}.mp3).
//

import UIKit
import AVFoundation
import EventKit
import UserNotifications

// MARK: - Model

enum ReceptionistWorkMode: Int, CaseIterable {
    case manual, auto, calendar

    var title: String {
        switch self {
        case .manual: return DK.tr("Odbieram sam", "I answer")
        case .auto: return DK.tr("Automat", "Auto")
        case .calendar: return DK.tr("Auto - kalendarz", "Auto - calendar")
        }
    }

    var detail: String {
        switch self {
        case .manual: return DK.tr("Ręcznie odbierasz połączenia", "You answer calls yourself")
        case .auto: return DK.tr("AI odpowiada automatycznie", "AI answers automatically")
        case .calendar: return DK.tr("Zgodnie z kalendarzem", "According to your calendar")
        }
    }

    var explanation: String {
        switch self {
        case .manual:
            return DK.tr("AI Recepcjonistka jest wstrzymana — wszystkie połączenia trafiają bezpośrednio do Ciebie.",
                         "The AI Receptionist is paused — every incoming call goes straight to your phone.")
        case .auto:
            return DK.tr("AI odbiera połączenie po ustawionym czasie dzwonienia, wita klienta Twoją wiadomością, zbiera opis usługi i preferowany termin, a następnie zapisuje podsumowanie na liście „Ostatnie połączenia”.",
                         "AI answers after the configured ring time, greets the client with your message, collects the service description and preferred date, then saves a summary in “Recent calls”.")
        case .calendar:
            return DK.tr("AI dodatkowo sprawdza Twoje godziny pracy i automatycznie rezerwuje wizytę w kalendarzu (z opcjonalnym potwierdzeniem SMS dla klienta).",
                         "AI also checks your working hours and books the visit in your calendar automatically (with an optional SMS confirmation for the client).")
        }
    }

    var symbolName: String {
        switch self {
        case .manual: return "phone.fill"
        case .auto: return "sparkles"
        case .calendar: return "calendar.badge.clock"
        }
    }
}

/// Declared in the order the summary screen cycles through.
enum ReceptionistCallStatus: CaseIterable {
    case booked, callback, missed

    var title: String {
        switch self {
        case .booked: return DK.tr("Zarezerwowano", "Booked")
        case .callback: return DK.tr("Do oddzwonienia", "Call back")
        case .missed: return DK.tr("Nie odebrano", "Missed")
        }
    }

    var tint: UIColor {
        switch self {
        case .booked: return DK.green
        case .callback: return DK.amber
        case .missed: return DK.muted
        }
    }

    var background: UIColor {
        switch self {
        case .booked: return DK.greenSoft
        case .callback: return DK.amberSoft
        case .missed: return DK.tile
        }
    }
}

enum ReceptionistSpeaker {
    case ai, client, you, silence
}

struct ReceptionistLine {
    let speaker: ReceptionistSpeaker
    let text: String
    var i18nKey: String? = nil
}

struct ReceptionistCallRecord {
    let id: String
    let name: String
    let service: String
    let time: String
    let dateLabel: String
    let phone: String
    let duration: String
    var status: ReceptionistCallStatus
    let summary: String
    let calendarNote: String
    let transcript: [ReceptionistLine]
    var originalLanguageCode: String = "pt"
    var recordingUrl: String? = nil
    /// Website example scenario index (0=plumber, 1=electrician, 2=HVAC) for demo calls.
    var exampleScenarioIndex: Int? = nil
    var fromLive = false
    var isRealBackendCall = false
}


/// Natural example-call recordings hosted on Pawel's Receptionist website.
/// Mapping: Pedro Silva (tap/plumbing) -> scenario 0, Mateo Garcia (electrical) -> 1,
/// Ana Costa (air conditioning) -> 2. All eight Receptionist languages use the
/// same URL pattern: /audio/{language}-{scenario}.mp3.
/// NOTE (hosting upload still needed before release): en/es/pt/fr files are
/// already on receptionist.serviceapp.mobi; the pl/de/it/nl recordings
/// (pl-0/1/2, de-0/1/2, it-0/1/2, nl-0/1/2 .mp3) must be created and uploaded
/// to that host — until then those four languages show the transcript below
/// without the natural recording.
enum ReceptionistExampleAudio {
    static let supportedLanguageCodes: Set<String> = ["pt", "es", "en", "fr", "pl", "de", "it", "nl"]

    static func url(languageCode: String, scenarioIndex: Int) -> URL? {
        guard supportedLanguageCodes.contains(languageCode) else { return nil }
        return URL(string: "https://receptionist.serviceapp.mobi/audio/\(languageCode)-\(scenarioIndex).mp3")
    }

    static func lines(languageCode: String, scenarioIndex: Int) -> [ReceptionistLine]? {
        transcripts[languageCode]?[scenarioIndex]
    }

    private static let transcripts: [String: [Int: [ReceptionistLine]]] = [
        "en": [
            0: [
                ReceptionistLine(speaker: .client, text: "Hi, my pipe burst! Water is everywhere."),
                ReceptionistLine(speaker: .ai, text: "Hello, this is Receptionist for plumbing services. How can I help you?"),
                ReceptionistLine(speaker: .client, text: "I need a plumber urgently. Can someone come tomorrow morning?"),
                ReceptionistLine(speaker: .ai, text: "Of course. I have tomorrow at 9:00. What is your address?"),
                ReceptionistLine(speaker: .client, text: "Yes, 9:00 works. It’s 12 Maple Street."),
                ReceptionistLine(speaker: .ai, text: "Perfect, I booked it in the calendar and I’m sending you an SMS / WhatsApp confirmation right now. See you tomorrow!"),
                ReceptionistLine(speaker: .client, text: "Thank you so much! See you tomorrow."),
            ],
            1: [
                ReceptionistLine(speaker: .client, text: "Hi, half my kitchen has no power. The lights keep flickering."),
                ReceptionistLine(speaker: .ai, text: "Hello, this is Receptionist for electrical services. How can I help?"),
                ReceptionistLine(speaker: .client, text: "I need an electrician today, in the afternoon if possible."),
                ReceptionistLine(speaker: .ai, text: "I have today at 4:30. What is your address and phone number?"),
                ReceptionistLine(speaker: .client, text: "Yes, 4:30 is perfect. It’s 8 Oak Avenue."),
                ReceptionistLine(speaker: .ai, text: "Perfect, I booked it in the calendar and I’m sending you an SMS / WhatsApp confirmation right now. See you today!"),
                ReceptionistLine(speaker: .client, text: "Great, thank you! See you at 4:30."),
            ],
            2: [
                ReceptionistLine(speaker: .client, text: "Hi, our air conditioning stopped cooling. It is so hot inside."),
                ReceptionistLine(speaker: .ai, text: "Hello, this is Receptionist for air conditioning services. How can I help?"),
                ReceptionistLine(speaker: .client, text: "Can someone check it tomorrow morning?"),
                ReceptionistLine(speaker: .ai, text: "Yes, I have tomorrow at 11:00. What is your address?"),
                ReceptionistLine(speaker: .client, text: "Yes, 11:00 works for me. It’s 45 Pine Road."),
                ReceptionistLine(speaker: .ai, text: "Perfect, I booked it in the calendar and I’m sending you an SMS / WhatsApp confirmation right now. See you tomorrow!"),
                ReceptionistLine(speaker: .client, text: "Thank you! See you tomorrow."),
            ],
        ],
        "es": [
            0: [
                ReceptionistLine(speaker: .client, text: "Hola, ¡se me reventó una tubería! Hay agua por todos lados."),
                ReceptionistLine(speaker: .ai, text: "Hola, soy Recepcionista de servicios de fontanería. ¿Cómo puedo ayudarte?"),
                ReceptionistLine(speaker: .client, text: "Necesito un fontanero urgente. ¿Puede venir alguien mañana por la mañana?"),
                ReceptionistLine(speaker: .ai, text: "Claro. Tengo mañana a las 9:00. ¿Cuál es tu dirección?"),
                ReceptionistLine(speaker: .client, text: "Sí, las 9:00 me viene bien. Es Maple Street 12."),
                ReceptionistLine(speaker: .ai, text: "Perfecto, lo he reservado en el calendario y te envío ahora mismo la confirmación por SMS / WhatsApp. ¡Nos vemos mañana!"),
                ReceptionistLine(speaker: .client, text: "¡Muchas gracias! ¡Nos vemos mañana!"),
            ],
            1: [
                ReceptionistLine(speaker: .client, text: "Hola, la mitad de mi cocina no tiene luz. Las luces parpadean."),
                ReceptionistLine(speaker: .ai, text: "Hola, soy Recepcionista de servicios eléctricos. ¿Cómo puedo ayudarte?"),
                ReceptionistLine(speaker: .client, text: "Necesito un electricista hoy, por la tarde si es posible."),
                ReceptionistLine(speaker: .ai, text: "Tengo hoy a las 4:30. ¿Cuál es tu dirección y teléfono?"),
                ReceptionistLine(speaker: .client, text: "Sí, las 4:30 es perfecto. Es Oak Avenue 8."),
                ReceptionistLine(speaker: .ai, text: "Perfecto, lo he reservado en el calendario y te envío ahora mismo la confirmación por SMS / WhatsApp. ¡Nos vemos hoy!"),
                ReceptionistLine(speaker: .client, text: "¡Genial, gracias! Nos vemos a las 4:30."),
            ],
            2: [
                ReceptionistLine(speaker: .client, text: "Hola, nuestro aire acondicionado dejó de enfriar. Hace mucho calor dentro."),
                ReceptionistLine(speaker: .ai, text: "Hola, soy Recepcionista de servicios de climatización. ¿Cómo puedo ayudarte?"),
                ReceptionistLine(speaker: .client, text: "¿Puede alguien revisarlo mañana por la mañana?"),
                ReceptionistLine(speaker: .ai, text: "Sí, tengo mañana a las 11:00. ¿Cuál es tu dirección?"),
                ReceptionistLine(speaker: .client, text: "Sí, las 11:00 me viene bien. Es Pine Road 45."),
                ReceptionistLine(speaker: .ai, text: "Perfecto, lo he reservado en el calendario y te envío ahora mismo la confirmación por SMS / WhatsApp. ¡Nos vemos mañana!"),
                ReceptionistLine(speaker: .client, text: "¡Gracias! ¡Nos vemos mañana!"),
            ],
        ],
        "pt": [
            0: [
                ReceptionistLine(speaker: .client, text: "Olá, meu cano estourou! Água por todo lado!"),
                ReceptionistLine(speaker: .ai, text: "Olá, aqui é a Recepcionista de serviços de encanamento. Como posso ajudar?"),
                ReceptionistLine(speaker: .client, text: "Preciso de um encanador urgente. Alguém pode vir amanhã de manhã?"),
                ReceptionistLine(speaker: .ai, text: "Claro. Tenho amanhã às 9h. Qual é o seu endereço?"),
                ReceptionistLine(speaker: .client, text: "Sim, 9h funciona. É Maple Street, 12."),
                ReceptionistLine(speaker: .ai, text: "Perfeito, agendei no calendário e estou enviando agora a confirmação por SMS / WhatsApp. Até amanhã!"),
                ReceptionistLine(speaker: .client, text: "Muito obrigada! Até amanhã!"),
            ],
            1: [
                ReceptionistLine(speaker: .client, text: "Olá, metade da minha cozinha está sem energia. As luzes estão piscando."),
                ReceptionistLine(speaker: .ai, text: "Olá, aqui é a Recepcionista de serviços elétricos. Como posso ajudar?"),
                ReceptionistLine(speaker: .client, text: "Preciso de um eletricista hoje, à tarde se possível."),
                ReceptionistLine(speaker: .ai, text: "Tenho hoje às 16h30. Qual é o seu endereço e telefone?"),
                ReceptionistLine(speaker: .client, text: "Sim, 16h30 é perfeito. É Oak Avenue, 8."),
                ReceptionistLine(speaker: .ai, text: "Perfeito, agendei no calendário e estou enviando agora a confirmação por SMS / WhatsApp. Até hoje!"),
                ReceptionistLine(speaker: .client, text: "Ótimo, obrigada! Até às 16h30."),
            ],
            2: [
                ReceptionistLine(speaker: .client, text: "Olá, nosso ar-condicionado parou de gelar. Está muito quente aqui dentro."),
                ReceptionistLine(speaker: .ai, text: "Olá, aqui é a Recepcionista de serviços de climatização. Como posso ajudar?"),
                ReceptionistLine(speaker: .client, text: "Alguém pode verificar amanhã de manhã?"),
                ReceptionistLine(speaker: .ai, text: "Sim, tenho amanhã às 11h. Qual é o seu endereço?"),
                ReceptionistLine(speaker: .client, text: "Sim, 11h funciona para mim. É Pine Road, 45."),
                ReceptionistLine(speaker: .ai, text: "Perfeito, agendei no calendário e estou enviando agora a confirmação por SMS / WhatsApp. Até amanhã!"),
                ReceptionistLine(speaker: .client, text: "Obrigada! Até amanhã!"),
            ],
        ],
        "fr": [
            0: [
                ReceptionistLine(speaker: .client, text: "Bonjour, mon tuyau a éclaté ! Il y a de l’eau partout !"),
                ReceptionistLine(speaker: .ai, text: "Bonjour, c’est Réceptionniste pour les services de plomberie. Comment puis-je vous aider ?"),
                ReceptionistLine(speaker: .client, text: "J’ai besoin d’un plombier en urgence. Quelqu’un peut venir demain matin ?"),
                ReceptionistLine(speaker: .ai, text: "Bien sûr. J’ai demain à 9h00. Quelle est votre adresse ?"),
                ReceptionistLine(speaker: .client, text: "Oui, 9h00 me convient. C’est au 12, rue Maple."),
                ReceptionistLine(speaker: .ai, text: "Parfait, j’ai réservé dans le calendrier et je vous envoie tout de suite la confirmation par SMS / WhatsApp. À demain !"),
                ReceptionistLine(speaker: .client, text: "Merci beaucoup ! À demain !"),
            ],
            1: [
                ReceptionistLine(speaker: .client, text: "Bonjour, la moitié de ma cuisine n’a plus de courant. Les lumières clignotent."),
                ReceptionistLine(speaker: .ai, text: "Bonjour, c’est Réceptionniste pour les services électriques. Comment puis-je vous aider ?"),
                ReceptionistLine(speaker: .client, text: "J’ai besoin d’un électricien aujourd’hui, l’après-midi si possible."),
                ReceptionistLine(speaker: .ai, text: "J’ai aujourd’hui à 16h30. Quelle est votre adresse et votre numéro ?"),
                ReceptionistLine(speaker: .client, text: "Oui, 16h30 c’est parfait. C’est au 8, avenue Oak."),
                ReceptionistLine(speaker: .ai, text: "Parfait, j’ai réservé dans le calendrier et je vous envoie tout de suite la confirmation par SMS / WhatsApp. À tout à l’heure !"),
                ReceptionistLine(speaker: .client, text: "Super, merci ! À 16h30."),
            ],
            2: [
                ReceptionistLine(speaker: .client, text: "Bonjour, notre climatisation ne refroidit plus. Il fait très chaud à l’intérieur."),
                ReceptionistLine(speaker: .ai, text: "Bonjour, c’est Réceptionniste pour la climatisation. Comment puis-je vous aider ?"),
                ReceptionistLine(speaker: .client, text: "Quelqu’un peut vérifier demain matin ?"),
                ReceptionistLine(speaker: .ai, text: "Oui, j’ai demain à 11h00. Quelle est votre adresse ?"),
                ReceptionistLine(speaker: .client, text: "Oui, 11h00 me convient. C’est au 45, rue Pine."),
                ReceptionistLine(speaker: .ai, text: "Parfait, j’ai réservé dans le calendrier et je vous envoie tout de suite la confirmation par SMS / WhatsApp. À demain !"),
                ReceptionistLine(speaker: .client, text: "Merci ! À demain !"),
            ],
        ],
        "pl": [
            0: [
                ReceptionistLine(speaker: .client, text: "Cześć, pękła mi rura! Woda jest wszędzie."),
                ReceptionistLine(speaker: .ai, text: "Dzień dobry, tu Recepcjonistka usług hydraulicznych. W czym mogę pomóc?"),
                ReceptionistLine(speaker: .client, text: "Pilnie potrzebuję hydraulika. Czy ktoś może przyjechać jutro rano?"),
                ReceptionistLine(speaker: .ai, text: "Oczywiście. Mam wolny termin jutro o 9:00. Jaki jest Pana adres?"),
                ReceptionistLine(speaker: .client, text: "Tak, 9:00 mi pasuje. Maple Street 12."),
                ReceptionistLine(speaker: .ai, text: "Świetnie, zapisałam wizytę w kalendarzu i wysyłam teraz potwierdzenie SMS / WhatsApp. Do jutra!"),
                ReceptionistLine(speaker: .client, text: "Bardzo dziękuję! Do jutra!"),
            ],
            1: [
                ReceptionistLine(speaker: .client, text: "Cześć, w połowie kuchni nie mam prądu. Światła migoczą."),
                ReceptionistLine(speaker: .ai, text: "Dzień dobry, tu Recepcjonistka usług elektrycznych. W czym mogę pomóc?"),
                ReceptionistLine(speaker: .client, text: "Potrzebuję elektryka dziś, najlepiej po południu."),
                ReceptionistLine(speaker: .ai, text: "Mam wolny termin dziś o 16:30. Jaki jest Pana adres i numer telefonu?"),
                ReceptionistLine(speaker: .client, text: "Tak, 16:30 jest idealnie. Oak Avenue 8."),
                ReceptionistLine(speaker: .ai, text: "Świetnie, zapisałam wizytę w kalendarzu i wysyłam teraz potwierdzenie SMS / WhatsApp. Do zobaczenia dziś!"),
                ReceptionistLine(speaker: .client, text: "Świetnie, dziękuję! Do 16:30."),
            ],
            2: [
                ReceptionistLine(speaker: .client, text: "Cześć, nasza klimatyzacja przestała chłodzić. W środku jest bardzo gorąco."),
                ReceptionistLine(speaker: .ai, text: "Dzień dobry, tu Recepcjonistka usług klimatyzacyjnych. W czym mogę pomóc?"),
                ReceptionistLine(speaker: .client, text: "Czy ktoś może to sprawdzić jutro rano?"),
                ReceptionistLine(speaker: .ai, text: "Tak, mam wolny termin jutro o 11:00. Jaki jest Pana adres?"),
                ReceptionistLine(speaker: .client, text: "Tak, 11:00 mi pasuje. Pine Road 45."),
                ReceptionistLine(speaker: .ai, text: "Świetnie, zapisałam wizytę w kalendarzu i wysyłam teraz potwierdzenie SMS / WhatsApp. Do jutra!"),
                ReceptionistLine(speaker: .client, text: "Dziękuję! Do jutra!"),
            ],
        ],
        "de": [
            0: [
                ReceptionistLine(speaker: .client, text: "Hallo, mein Rohr ist geplatzt! Überall ist Wasser."),
                ReceptionistLine(speaker: .ai, text: "Guten Tag, hier ist die Rezeptionistin für Sanitärdienste. Wie kann ich helfen?"),
                ReceptionistLine(speaker: .client, text: "Ich brauche dringend einen Klempner. Kann jemand morgen früh kommen?"),
                ReceptionistLine(speaker: .ai, text: "Natürlich. Ich habe morgen um 9:00 Uhr einen Termin frei. Wie ist Ihre Adresse?"),
                ReceptionistLine(speaker: .client, text: "Ja, 9:00 Uhr passt. Maple Street 12."),
                ReceptionistLine(speaker: .ai, text: "Perfekt, ich habe den Termin im Kalender eingetragen und sende Ihnen jetzt die Bestätigung per SMS / WhatsApp. Bis morgen!"),
                ReceptionistLine(speaker: .client, text: "Vielen Dank! Bis morgen!"),
            ],
            1: [
                ReceptionistLine(speaker: .client, text: "Hallo, in der Hälfte meiner Küche gibt es keinen Strom. Die Lichter flackern."),
                ReceptionistLine(speaker: .ai, text: "Guten Tag, hier ist die Rezeptionistin für Elektroarbeiten. Wie kann ich helfen?"),
                ReceptionistLine(speaker: .client, text: "Ich brauche heute einen Elektriker, wenn möglich am Nachmittag."),
                ReceptionistLine(speaker: .ai, text: "Ich habe heute um 16:30 Uhr einen Termin frei. Wie sind Ihre Adresse und Telefonnummer?"),
                ReceptionistLine(speaker: .client, text: "Ja, 16:30 Uhr ist perfekt. Oak Avenue 8."),
                ReceptionistLine(speaker: .ai, text: "Perfekt, ich habe den Termin im Kalender eingetragen und sende Ihnen jetzt die Bestätigung per SMS / WhatsApp. Bis heute!"),
                ReceptionistLine(speaker: .client, text: "Toll, danke! Bis 16:30 Uhr."),
            ],
            2: [
                ReceptionistLine(speaker: .client, text: "Hallo, unsere Klimaanlage kühlt nicht mehr. Es ist sehr heiß drinnen."),
                ReceptionistLine(speaker: .ai, text: "Guten Tag, hier ist die Rezeptionistin für Klimatechnik. Wie kann ich helfen?"),
                ReceptionistLine(speaker: .client, text: "Kann das jemand morgen früh überprüfen?"),
                ReceptionistLine(speaker: .ai, text: "Ja, ich habe morgen um 11:00 Uhr einen Termin frei. Wie ist Ihre Adresse?"),
                ReceptionistLine(speaker: .client, text: "Ja, 11:00 Uhr passt mir. Pine Road 45."),
                ReceptionistLine(speaker: .ai, text: "Perfekt, ich habe den Termin im Kalender eingetragen und sende Ihnen jetzt die Bestätigung per SMS / WhatsApp. Bis morgen!"),
                ReceptionistLine(speaker: .client, text: "Danke! Bis morgen!"),
            ],
        ],
        "it": [
            0: [
                ReceptionistLine(speaker: .client, text: "Ciao, mi si è rotto un tubo! C’è acqua ovunque."),
                ReceptionistLine(speaker: .ai, text: "Buongiorno, sono la Receptionist per i servizi idraulici. Come posso aiutarla?"),
                ReceptionistLine(speaker: .client, text: "Ho bisogno urgente di un idraulico. Qualcuno può venire domani mattina?"),
                ReceptionistLine(speaker: .ai, text: "Certo. Ho disponibilità domani alle 9:00. Qual è il suo indirizzo?"),
                ReceptionistLine(speaker: .client, text: "Sì, le 9:00 vanno bene. Maple Street 12."),
                ReceptionistLine(speaker: .ai, text: "Perfetto, ho prenotato nel calendario e le invio subito la conferma via SMS / WhatsApp. A domani!"),
                ReceptionistLine(speaker: .client, text: "Grazie mille! A domani!"),
            ],
            1: [
                ReceptionistLine(speaker: .client, text: "Ciao, metà della mia cucina è senza corrente. Le luci lampeggiano."),
                ReceptionistLine(speaker: .ai, text: "Buongiorno, sono la Receptionist per i servizi elettrici. Come posso aiutarla?"),
                ReceptionistLine(speaker: .client, text: "Ho bisogno di un elettricista oggi, nel pomeriggio se possibile."),
                ReceptionistLine(speaker: .ai, text: "Ho disponibilità oggi alle 16:30. Quali sono il suo indirizzo e numero di telefono?"),
                ReceptionistLine(speaker: .client, text: "Sì, le 16:30 sono perfette. Oak Avenue 8."),
                ReceptionistLine(speaker: .ai, text: "Perfetto, ho prenotato nel calendario e le invio subito la conferma via SMS / WhatsApp. A più tardi!"),
                ReceptionistLine(speaker: .client, text: "Ottimo, grazie! Alle 16:30."),
            ],
            2: [
                ReceptionistLine(speaker: .client, text: "Ciao, il nostro condizionatore ha smesso di raffreddare. Dentro fa molto caldo."),
                ReceptionistLine(speaker: .ai, text: "Buongiorno, sono la Receptionist per i servizi di climatizzazione. Come posso aiutarla?"),
                ReceptionistLine(speaker: .client, text: "Qualcuno può controllarlo domani mattina?"),
                ReceptionistLine(speaker: .ai, text: "Sì, ho disponibilità domani alle 11:00. Qual è il suo indirizzo?"),
                ReceptionistLine(speaker: .client, text: "Sì, le 11:00 vanno bene per me. Pine Road 45."),
                ReceptionistLine(speaker: .ai, text: "Perfetto, ho prenotato nel calendario e le invio subito la conferma via SMS / WhatsApp. A domani!"),
                ReceptionistLine(speaker: .client, text: "Grazie! A domani!"),
            ],
        ],
        "nl": [
            0: [
                ReceptionistLine(speaker: .client, text: "Hallo, mijn leiding is gebarsten! Overal is water."),
                ReceptionistLine(speaker: .ai, text: "Goedendag, u spreekt met de Receptioniste voor loodgietersdiensten. Hoe kan ik helpen?"),
                ReceptionistLine(speaker: .client, text: "Ik heb dringend een loodgieter nodig. Kan er morgen vroeg iemand komen?"),
                ReceptionistLine(speaker: .ai, text: "Natuurlijk. Ik heb morgen om 9:00 uur een plek vrij. Wat is uw adres?"),
                ReceptionistLine(speaker: .client, text: "Ja, 9:00 uur past. Maple Street 12."),
                ReceptionistLine(speaker: .ai, text: "Perfect, ik heb het in de agenda gezet en stuur u nu de bevestiging via sms / WhatsApp. Tot morgen!"),
                ReceptionistLine(speaker: .client, text: "Hartelijk dank! Tot morgen!"),
            ],
            1: [
                ReceptionistLine(speaker: .client, text: "Hallo, de helft van mijn keuken heeft geen stroom. De lichten flikkeren."),
                ReceptionistLine(speaker: .ai, text: "Goedendag, u spreekt met de Receptioniste voor elektrotechnische diensten. Hoe kan ik helpen?"),
                ReceptionistLine(speaker: .client, text: "Ik heb vandaag een elektricien nodig, als het kan in de middag."),
                ReceptionistLine(speaker: .ai, text: "Ik heb vandaag om 16:30 uur een plek vrij. Wat zijn uw adres en telefoonnummer?"),
                ReceptionistLine(speaker: .client, text: "Ja, 16:30 uur is perfect. Oak Avenue 8."),
                ReceptionistLine(speaker: .ai, text: "Perfect, ik heb het in de agenda gezet en stuur u nu de bevestiging via sms / WhatsApp. Tot vandaag!"),
                ReceptionistLine(speaker: .client, text: "Geweldig, bedankt! Tot 16:30 uur."),
            ],
            2: [
                ReceptionistLine(speaker: .client, text: "Hallo, onze airconditioning koelt niet meer. Het is heel warm binnen."),
                ReceptionistLine(speaker: .ai, text: "Goedendag, u spreekt met de Receptioniste voor klimaatdiensten. Hoe kan ik helpen?"),
                ReceptionistLine(speaker: .client, text: "Kan iemand er morgen vroeg naar kijken?"),
                ReceptionistLine(speaker: .ai, text: "Ja, ik heb morgen om 11:00 uur een plek vrij. Wat is uw adres?"),
                ReceptionistLine(speaker: .client, text: "Ja, 11:00 uur past mij. Pine Road 45."),
                ReceptionistLine(speaker: .ai, text: "Perfect, ik heb het in de agenda gezet en stuur u nu de bevestiging via sms / WhatsApp. Tot morgen!"),
                ReceptionistLine(speaker: .client, text: "Bedankt! Tot morgen!"),
            ],
        ],
    ]
}

struct ReceptionistService: Codable, Equatable {
    let id: String
    var name: String
    var price: Int
}

struct ReceptionistDaySchedule: Codable, Equatable {
    var weekday: Int   // Calendar weekday: 1=Sun, 2=Mon ... 7=Sat
    var isOpen: Bool
    var startHour: Int
    var endHour: Int
}

struct ReceptionistSettings {
    var google: Bool
    var outlook: Bool
    var languages: Set<Int>
    var whatsapp: Bool
    var whatsappConsentGiven: Bool
    var push: Bool
    var services: [ReceptionistService]
}

/// Native iOS EventKit bridge so Receptionist bookings sync with Apple / Outlook / iCloud calendars on the phone.
enum ReceptionistCalendarSync {
    private static let store = EKEventStore()
    private static let syncedKey = "serviceapp_receptionist_synced_event_ids"

    static func isAuthorized() -> Bool {
        let status = EKEventStore.authorizationStatus(for: .event)
        if #available(iOS 17.0, *) {
            return status == .fullAccess || status == .writeOnly
        }
        return status == .authorized
    }

    static func requestAccess() async -> Bool {
        if isAuthorized() { return true }
        do {
            if #available(iOS 17.0, *) {
                return try await store.requestFullAccessToEvents()
            } else {
                return try await store.requestAccess(to: .event)
            }
        } catch {
            return false
        }
    }

    static func syncBookings(_ bookings: [ReceptionistAPI.Booking], defaultDurationMinutes: Int) {
        guard ReceptionistPrefs.outlookCalendarEnabled, isAuthorized() else { return }
        for b in bookings where b.status != "cancelled" {
            saveEventIfNeeded(
                id: "booking-\(b.id)",
                title: "ServiceApp: \(b.callerName)",
                notes: [b.callerPhone, b.callerEmail, b.notes].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " • "),
                startDate: b.startsAtDate,
                durationMinutes: defaultDurationMinutes
            )
        }
    }

    static func saveEventIfNeeded(id: String, title: String, notes: String, startDate: Date, durationMinutes: Int) {
        guard ReceptionistPrefs.outlookCalendarEnabled, isAuthorized(),
              let cal = store.defaultCalendarForNewEvents else { return }
        var synced = Set(UserDefaults.standard.stringArray(forKey: syncedKey) ?? [])
        guard !synced.contains(id) else { return }
        let event = EKEvent(eventStore: store)
        event.title = title
        event.notes = notes
        event.startDate = startDate
        event.endDate = startDate.addingTimeInterval(TimeInterval(max(15, durationMinutes) * 60))
        event.calendar = cal
        if (try? store.save(event, span: .thisEvent, commit: true)) != nil {
            synced.insert(id)
            UserDefaults.standard.set(Array(synced), forKey: syncedKey)
        }
    }
}

/// Persistent Receptionist preferences stored in UserDefaults and synced with the backend config.
enum ReceptionistPrefs {

    static let ringDelays = [10, 15, 20, 1]
    static let visitDurations = [30, 45, 60, 90]
    /// All Receptionist languages, in the order shown in Settings.
    /// (The app UI language list in ServiceAppI18n is separate and unchanged;
    /// Polish is a Receptionist language even though it is not an app UI language.)
    static let languageCodes = ["pt", "es", "en", "fr", "pl", "de", "it", "nl", "ar", "bn", "hi", "ja", "ko", "ru", "tr", "ur", "vi", "zh"]
    /// Pre-expansion order, only used to migrate saved index-based selections.
    private static let legacyLanguageCodes = ["es", "en", "pt"]
    private static var defaults: UserDefaults { .standard }

    static func nativeLanguageName(_ code: String) -> String {
        switch code {
        case "pt": return "Português"
        case "es": return "Español"
        case "en": return "English"
        case "fr": return "Français"
        case "pl": return "Polski"
        case "de": return "Deutsch"
        case "it": return "Italiano"
        case "nl": return "Nederlands"
        case "ar": return "العربية"
        case "bn": return "বাংলা"
        case "hi": return "हिन्दी"
        case "ja": return "日本語"
        case "ko": return "한국어"
        case "ru": return "Русский"
        case "tr": return "Türkçe"
        case "ur": return "اردو"
        case "vi": return "Tiếng Việt"
        case "zh": return "中文"
        default: return code.uppercased()
        }
    }

    static func voiceBcp47(for code: String) -> String {
        switch code {
        case "pt": return "pt-BR"
        case "es": return "es-ES"
        case "fr": return "fr-FR"
        case "pl": return "pl-PL"
        case "de": return "de-DE"
        case "it": return "it-IT"
        case "nl": return "nl-NL"
        case "ar": return "ar-SA"
        case "bn": return "bn-BD"
        case "hi": return "hi-IN"
        case "ja": return "ja-JP"
        case "ko": return "ko-KR"
        case "ru": return "ru-RU"
        case "tr": return "tr-TR"
        case "ur": return "ur-PK"
        case "vi": return "vi-VN"
        case "zh": return "zh-CN"
        default: return "en-US"
        }
    }

    /// Default Receptionist languages (primary first) for a backend region,
    /// mirroring the all-regions price catalogue.
    static func defaultLanguageCodes(forRegion region: String) -> [String]? {
        switch region.uppercased() {
        case "BR": return ["pt"]
        case "CA": return ["en", "fr"]
        case "CL", "CO", "MX", "PE", "UY", "LATAM", "LATAM_USD": return ["es"]
        case "PL": return ["pl"]
        case "GB": return ["en"]
        case "US": return ["en", "es"]
        case "EU_WEST": return ["en", "de", "fr", "es", "it", "nl", "pt"]
        case "EU_EAST": return ["en", "pl", "de"]
        case "WORLD", "WORLD_MID": return ["en", "es", "fr", "de", "pt", "ar", "hi", "ja", "ko", "ru", "tr", "vi", "zh"]
        default: return nil
        }
    }

    /// Default Receptionist languages (primary first) for a device country,
    /// used until the backend plans endpoint reports its region/languages.
    static func defaultLanguageCodes(forCountry country: String) -> [String] {
        switch country.uppercased() {
        case "BR": return ["pt"]
        case "CA": return ["en", "fr"]
        case "CL", "CO", "MX", "PE", "UY",
             "AR", "BO", "CR", "CU", "DO", "EC", "GT", "HN", "NI", "PA", "PR", "PY", "SV", "VE":
            return ["es"]
        case "PL": return ["pl"]
        case "GB": return ["en"]
        case "US": return ["en", "es"]
        case "AT", "BE", "CH", "DE", "DK", "ES", "FI", "FR", "GR", "IE", "IT",
             "LU", "MT", "NL", "NO", "PT", "SE", "IS", "LI", "AD", "MC", "SM", "VA":
            return ["en", "de", "fr", "es", "it", "nl", "pt"] // EU_WEST
        case "BG", "CZ", "EE", "HR", "HU", "LT", "LV", "RO", "SI", "SK",
             "AL", "BA", "ME", "MK", "RS", "UA", "MD":
            return ["en", "pl", "de"] // EU_EAST
        case "JP": return ["ja", "en"]
        case "KR": return ["ko", "en"]
        case "CN", "TW", "HK", "SG": return ["zh", "en"]
        case "IN": return ["hi", "en"]
        case "BD": return ["bn", "en"]
        case "VN": return ["vi", "en"]
        case "TR": return ["tr", "en"]
        case "RU", "BY", "KZ": return ["ru", "en"]
        case "SA", "AE", "EG", "QA", "KW", "BH", "OM", "JO", "LB", "IQ", "MA", "TN", "DZ":
            return ["ar", "en"]
        case "PK": return ["ur", "en"]
        default:
            return ["en", "es", "fr", "de", "pt"] // WORLD_MID
        }
    }

    /// Region/country default selection: backend-reported languages win,
    /// then the backend region, then the device country.
    static var defaultLanguageCodes: [String] {
        if let backend = defaults.stringArray(forKey: "serviceapp_receptionist_backend_languages") {
            let valid = backend.map { $0.lowercased() }.filter { languageCodes.contains($0) }
            if !valid.isEmpty { return valid }
        }
        if let region = defaults.string(forKey: "serviceapp_receptionist_region"),
           let byRegion = defaultLanguageCodes(forRegion: region) {
            return byRegion
        }
        return defaultLanguageCodes(forCountry: ReceptionistAPI.deviceCountry)
    }

    static var currencySymbol: String { "R$" }

    static var mode: ReceptionistWorkMode {
        get { ReceptionistWorkMode(rawValue: defaults.object(forKey: "serviceapp_receptionist_mode") as? Int ?? 0) ?? .manual }
        set { defaults.set(newValue.rawValue, forKey: "serviceapp_receptionist_mode") }
    }

    /// Owner-written greeting. Empty means: use the standard greeting,
    /// which names no company or service.
    static var greeting: String {
        get {
            let stored = (defaults.string(forKey: "serviceapp_receptionist_greeting") ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return legacyDefaultGreetings.contains(stored) ? "" : stored
        }
        set {
            let value = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            defaults.set(legacyDefaultGreetings.contains(value) ? "" : value,
                         forKey: "serviceapp_receptionist_greeting")
        }
    }

    private static let legacyDefaultGreetings: Set<String> = [
        "Dzień dobry, dodzwoniłeś się do ServiceApp. W czym mogę pomóc i jaki termin wizyty zapisać?",
        "Hello, you've reached ServiceApp. How can I help you and what appointment time works best?",
        "Hello, thank you for calling ServiceApp. How can I help you today?"
    ]

    /// Standard greeting used when the owner leaves the field empty.
    /// It deliberately does not name any company or service.
    static var standardGreeting: String {
        DK.tr("Dzień dobry, dziękuję za telefon. W czym mogę pomóc?",
              "Hello, thank you for calling. How can I help you?")
    }

    static var forwardPhone: String {
        get { defaults.string(forKey: "serviceapp_receptionist_forward_phone") ?? "" }
        set { defaults.set(newValue, forKey: "serviceapp_receptionist_forward_phone") }
    }

    static var ringDelaySeconds: Int {
        get {
            let value = defaults.integer(forKey: "serviceapp_receptionist_ring_delay")
            return value > 0 ? value : 15
        }
        set { defaults.set(newValue, forKey: "serviceapp_receptionist_ring_delay") }
    }

    static var defaultSchedule: [ReceptionistDaySchedule] {
        [2, 3, 4, 5, 6, 7, 1].map { wd in
            ReceptionistDaySchedule(weekday: wd, isOpen: (2...6).contains(wd), startHour: 9, endHour: 18)
        }
    }

    static var daySchedule: [ReceptionistDaySchedule] {
        get {
            guard let data = defaults.data(forKey: "serviceapp_receptionist_day_schedule"),
                  let decoded = try? JSONDecoder().decode([ReceptionistDaySchedule].self, from: data),
                  decoded.count == 7 else {
                return defaultSchedule
            }
            return decoded
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                defaults.set(data, forKey: "serviceapp_receptionist_day_schedule")
            }
            workHours = formatScheduleSummary(newValue)
        }
    }

    static func formatScheduleSummary(_ schedule: [ReceptionistDaySchedule]) -> String {
        let shortNames: [Int: String] = [
            2: DK.tr("Pn", "Mon"), 3: DK.tr("Wt", "Tue"), 4: DK.tr("Śr", "Wed"),
            5: DK.tr("Cz", "Thu"), 6: DK.tr("Pt", "Fri"), 7: DK.tr("Sb", "Sat"), 1: DK.tr("Nd", "Sun")
        ]
        let ordered = [2, 3, 4, 5, 6, 7, 1].compactMap { wd in schedule.first { $0.weekday == wd && $0.isOpen } }
        guard let first = ordered.first else { return DK.tr("Brak dni roboczych", "Closed all week") }
        let sameHours = ordered.allSatisfy { $0.startHour == first.startHour && $0.endHour == first.endHour }
        let hoursStr = String(format: "%02d:00–%02d:00", first.startHour, first.endHour)
        let openWeekdays = ordered.map { $0.weekday }
        if openWeekdays == [2, 3, 4, 5, 6], sameHours {
            return "\(shortNames[2]!)–\(shortNames[6]!) \(hoursStr)"
        }
        if sameHours {
            let names = openWeekdays.compactMap { shortNames[$0] }.joined(separator: ", ")
            return "\(names) \(hoursStr)"
        }
        return ordered.map {
            "\(shortNames[$0.weekday] ?? "") \(String(format: "%02d–%02d", $0.startHour, $0.endHour))"
        }.joined(separator: ", ")
    }

    static var workHours: String {
        get { defaults.string(forKey: "serviceapp_receptionist_work_hours") ?? formatScheduleSummary(daySchedule) }
        set { defaults.set(newValue, forKey: "serviceapp_receptionist_work_hours") }
    }

    static var visitDurationMinutes: Int {
        get {
            let value = defaults.integer(forKey: "serviceapp_receptionist_visit_duration")
            return value > 0 ? value : 60
        }
        set { defaults.set(newValue, forKey: "serviceapp_receptionist_visit_duration") }
    }

    static var autoCalendarEnabled: Bool {
        get { defaults.object(forKey: "serviceapp_receptionist_auto_calendar") == nil ? false : defaults.bool(forKey: "serviceapp_receptionist_auto_calendar") }
        set { defaults.set(newValue, forKey: "serviceapp_receptionist_auto_calendar") }
    }

    static var googleCalendarEnabled: Bool {
        get { defaults.object(forKey: "serviceapp_receptionist_google_cal") == nil ? false : defaults.bool(forKey: "serviceapp_receptionist_google_cal") }
        set { defaults.set(newValue, forKey: "serviceapp_receptionist_google_cal") }
    }

    static var outlookCalendarEnabled: Bool {
        get { defaults.object(forKey: "serviceapp_receptionist_outlook_cal") == nil ? false : defaults.bool(forKey: "serviceapp_receptionist_outlook_cal") }
        set { defaults.set(newValue, forKey: "serviceapp_receptionist_outlook_cal") }
    }

    /// Selected languages as indices into `languageCodes` (existing UI shape).
    /// Persisted by code so reordering/expanding the list cannot silently
    /// change a saved selection; old index-based saves are migrated once.
    static var selectedLanguages: Set<Int> {
        get {
            if let saved = defaults.stringArray(forKey: "serviceapp_receptionist_language_codes") {
                let idxs = saved.compactMap { languageCodes.firstIndex(of: $0) }
                if !idxs.isEmpty { return Set(idxs) }
            }
            if let legacy = defaults.array(forKey: "serviceapp_receptionist_languages") as? [Int] {
                let codes = legacy.compactMap {
                    $0 >= 0 && $0 < legacyLanguageCodes.count ? legacyLanguageCodes[$0] : nil
                }
                let idxs = codes.compactMap { languageCodes.firstIndex(of: $0) }
                if !idxs.isEmpty { return Set(idxs) }
            }
            return Set(defaultLanguageCodes.compactMap { languageCodes.firstIndex(of: $0) })
        }
        set {
            let codes = newValue.sorted().compactMap {
                $0 >= 0 && $0 < languageCodes.count ? languageCodes[$0] : nil
            }
            defaults.set(codes, forKey: "serviceapp_receptionist_language_codes")
        }
    }

    static var selectedLanguageCodes: [String] {
        selectedLanguages.sorted().compactMap {
            $0 >= 0 && $0 < languageCodes.count ? languageCodes[$0] : nil
        }
    }

    /// Language the user last switched on in Settings, if any. It becomes the
    /// primary (voice + demo playback) language.
    static var explicitPrimaryLanguageCode: String? {
        get { defaults.string(forKey: "serviceapp_receptionist_primary_language") }
        set { defaults.set(newValue, forKey: "serviceapp_receptionist_primary_language") }
    }

    /// Primary Receptionist language: explicit choice first, then the app
    /// language when it is one of the eight, then the region/country default.
    /// This keeps Polish reachable (region default / explicit chip) even
    /// though Polish is not an app UI language.
    static var primaryLanguageCode: String {
        if let explicit = explicitPrimaryLanguageCode, languageCodes.contains(explicit) {
            return explicit
        }
        // An app language the user explicitly picked in the app settings wins;
        // otherwise a non-English system language, else the region default
        // (English is also the app fallback for e.g. Polish devices).
        if let savedApp = defaults.string(forKey: "serviceapp_notification_language"),
           languageCodes.contains(savedApp) {
            return savedApp
        }
        let app = ServiceAppI18n.currentLanguageCode
        if languageCodes.contains(app), app != "en" {
            return app
        }
        return defaultLanguageCodes.first ?? "en"
    }

    static var smsConfirmationEnabled: Bool {
        get { defaults.object(forKey: "serviceapp_receptionist_sms_confirm") == nil ? true : defaults.bool(forKey: "serviceapp_receptionist_sms_confirm") }
        set { defaults.set(newValue, forKey: "serviceapp_receptionist_sms_confirm") }
    }

    static var whatsappSummariesEnabled: Bool {
        get {
            defaults.bool(forKey: "serviceapp_receptionist_whatsapp")
                && whatsappConsentGiven
        }
        set {
            defaults.set(newValue && whatsappConsentGiven, forKey: "serviceapp_receptionist_whatsapp")
        }
    }

    static var whatsappConsentGiven: Bool {
        get { defaults.bool(forKey: "serviceapp_receptionist_whatsapp_consent_given") }
        set {
            defaults.set(newValue, forKey: "serviceapp_receptionist_whatsapp_consent_given")
            if !newValue { defaults.set(false, forKey: "serviceapp_receptionist_whatsapp") }
        }
    }

    static var pushNotificationsEnabled: Bool {
        get { defaults.object(forKey: "serviceapp_receptionist_push") == nil ? true : defaults.bool(forKey: "serviceapp_receptionist_push") }
        set { defaults.set(newValue, forKey: "serviceapp_receptionist_push") }
    }

    /// Becomes true permanently the moment a paid subscription is active
    /// (card active/trialing or a running PIX month). From then on demo/test
    /// data never shows again — also after cancellation/expiry, when only
    /// real calls, bookings and contacts remain visible.
    static var demoDataPurged: Bool {
        get { defaults.bool(forKey: "serviceapp_receptionist_demo_purged") }
        set { defaults.set(newValue, forKey: "serviceapp_receptionist_demo_purged") }
    }

    /// Required step: tracks whether incoming calls on the user's phone are forwarded to the AI Receptionist.
    static var forwardingConfigured: Bool {
        get { defaults.bool(forKey: "serviceapp_receptionist_forwarding_configured") }
        set { defaults.set(newValue, forKey: "serviceapp_receptionist_forwarding_configured") }
    }

    /// Carrier acknowledged the USSD code, but no forwarded test call has been detected yet.
    static var forwardingAcknowledged: Bool {
        get { defaults.bool(forKey: "serviceapp_receptionist_forwarding_acknowledged") }
        set { defaults.set(newValue, forKey: "serviceapp_receptionist_forwarding_acknowledged") }
    }

    static var services: [ReceptionistService] {
        get {
            if let data = defaults.data(forKey: "serviceapp_receptionist_services"),
               let decoded = try? JSONDecoder().decode([ReceptionistService].self, from: data) {
                return decoded
            }
            return [
                ReceptionistService(id: "srv-1", name: ReceptionistDemoStore.consultation, price: 150),
                ReceptionistService(id: "srv-2", name: ReceptionistDemoStore.visit, price: 800)
            ]
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                defaults.set(data, forKey: "serviceapp_receptionist_services")
            }
        }
    }

    static func loadSettingsStruct() -> ReceptionistSettings {
        ReceptionistSettings(
            google: googleCalendarEnabled,
            outlook: outlookCalendarEnabled,
            languages: selectedLanguages,
            whatsapp: whatsappSummariesEnabled,
            whatsappConsentGiven: whatsappConsentGiven,
            push: pushNotificationsEnabled,
            services: services
        )
    }

    static func saveSettingsStruct(_ s: ReceptionistSettings) {
        googleCalendarEnabled = s.google
        outlookCalendarEnabled = s.outlook
        selectedLanguages = s.languages
        whatsappSummariesEnabled = s.whatsapp && s.whatsappConsentGiven
        whatsappConsentGiven = s.whatsappConsentGiven
        pushNotificationsEnabled = s.push
        services = s.services
    }

    /// Computes the next open working slot Date + display label according to `daySchedule`.
    static func nextAvailableSlot() -> (date: Date, label: String) {
        let cal = Calendar.current
        let now = Date()
        let sched = daySchedule
        for offset in 0..<8 {
            guard let candidateDay = cal.date(byAdding: .day, value: offset, to: now) else { continue }
            let wd = cal.component(.weekday, from: candidateDay)
            guard let entry = sched.first(where: { $0.weekday == wd && $0.isOpen }) else { continue }
            let hour = offset == 0 ? max(entry.startHour, cal.component(.hour, from: now) + 1) : entry.startHour
            guard hour < entry.endHour,
                  let slot = cal.date(bySettingHour: hour, minute: 0, second: 0, of: candidateDay) else { continue }
            let df = DateFormatter()
            df.dateFormat = "EEEE HH:mm"
            return (slot, df.string(from: slot).capitalized)
        }
        let fallback = now.addingTimeInterval(86400)
        return (fallback, DK.tr("Jutro 10:00", "Tomorrow 10:00"))
    }

    static let curatedVoices: [(id: String, label: String)] = [
        ("Aoede", "Sofia (Warm)"),
        ("Kore", "Clara (Pro)"),
        ("Leda", "Elena (Friendly)"),
        ("Zephyr", "Maya (Calm)"),
        ("Puck", "Lucas (Upbeat)"),
        ("Charon", "Mateo (Deep)"),
        ("Fenrir", "Rafael (Steady)")
    ]

    static var voiceName: String {
        get { defaults.string(forKey: "serviceapp_receptionist_voice_name") ?? "Aoede" }
        set { defaults.set(newValue, forKey: "serviceapp_receptionist_voice_name") }
    }

    static var primaryVoiceBcp47: String {
        voiceBcp47(for: primaryLanguageCode)
    }

    /// Builds a backend `ReceptionistConfig` from current preferences + optional existing remote config.
    static func buildBackendConfig(base: ReceptionistAPI.ReceptionistConfig?, greetingStyle: String = "company") -> ReceptionistAPI.ReceptionistConfig {
        let current = base ?? ReceptionistAPI.ReceptionistConfig(
            businessName: "ServiceApp", receptionistName: "Sofia", greetingStyle: greetingStyle,
            greetingText: nil, ownerName: nil, servicesText: nil, pricingText: nil,
            hoursText: nil, factsText: nil, transferNumber: nil, bookingEnabled: true,
            voiceName: voiceName, voiceLanguage: primaryVoiceBcp47, speakingStyle: "warm_natural",
            mode: "auto", ringDelaySeconds: ringDelaySeconds, visitDurationMinutes: visitDurationMinutes,
            acceptedLanguages: selectedLanguageCodes.joined(separator: ","), smsConfirmation: smsConfirmationEnabled,
            whatsappSummaries: whatsappSummariesEnabled && whatsappConsentGiven,
            pushNotifications: pushNotificationsEnabled
        )
        var cfg = current
        if cfg.businessName.trimmingCharacters(in: .whitespaces).isEmpty {
            cfg.businessName = "ServiceApp"
        }
        let greet = greeting.trimmingCharacters(in: .whitespacesAndNewlines)
        cfg.greetingText = greet.isEmpty ? nil : greet
        cfg.greetingStyle = greetingStyle
        cfg.hoursText = workHours
        let transfer = forwardPhone.trimmingCharacters(in: .whitespaces)
        cfg.transferNumber = transfer.isEmpty ? nil : transfer
        let srvList = services
        cfg.servicesText = srvList.map { $0.name }.joined(separator: ", ")
        cfg.pricingText = srvList.map { "\($0.name): \(currencySymbol)\($0.price)" }.joined(separator: "; ")
        cfg.bookingEnabled = (mode == .calendar) && autoCalendarEnabled

        let langs = selectedLanguages.sorted().compactMap { idx in
            idx >= 0 && idx < languageCodes.count ? languageCodes[idx] : nil
        }.joined(separator: ",")
        let cleanFacts = stripPrefsFooter(from: cfg.factsText ?? "")
        let modeName: String = {
            switch mode {
            case .manual: return "manual"
            case .auto: return "auto"
            case .calendar: return "calendar"
            }
        }()

        // First-class structured Gemini 4 Live + behavior fields
        cfg.voiceName = voiceName
        cfg.voiceLanguage = primaryVoiceBcp47
        cfg.speakingStyle = "warm_natural"
        cfg.mode = modeName
        cfg.ringDelaySeconds = ringDelaySeconds
        cfg.visitDurationMinutes = visitDurationMinutes
        cfg.acceptedLanguages = langs
        cfg.smsConfirmation = smsConfirmationEnabled
        cfg.whatsappConsentGiven = whatsappConsentGiven
        cfg.whatsappSummaries = whatsappSummariesEnabled && whatsappConsentGiven
        cfg.pushNotifications = pushNotificationsEnabled

        let meta = "[Prefs mode=\(modeName) delay=\(ringDelaySeconds)s visit=\(visitDurationMinutes)m langs=\(langs) sms=\(smsConfirmationEnabled ? 1 : 0) wa=\(whatsappSummariesEnabled ? 1 : 0) push=\(pushNotificationsEnabled ? 1 : 0)]"
        let aiDirective = mode == .manual
            ? "Receptionist is currently PAUSED by owner (manual mode)."
            : "Accepted languages: \(langs). Default visit duration: \(visitDurationMinutes) min. Answer after \(ringDelaySeconds)s."
        cfg.factsText = [cleanFacts, aiDirective, meta].filter { !$0.isEmpty }.joined(separator: "\n")
        return cfg
    }

    static func stripPrefsFooter(from text: String) -> String {
        text.components(separatedBy: .newlines)
            .filter { line in
                !line.hasPrefix("[Prefs ") &&
                !line.hasPrefix("Accepted languages:") &&
                !line.hasPrefix("Receptionist is currently PAUSED")
            }
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func applyRemoteConfig(_ cfg: ReceptionistAPI.ReceptionistConfig) {
        greeting = cfg.greetingText ?? ""
        if let h = cfg.hoursText, !h.isEmpty { workHours = h }
        if let t = cfg.transferNumber { forwardPhone = t }
        if let v = cfg.voiceName, !v.isEmpty { voiceName = v }
        if let m = cfg.mode {
            if m == "manual" { mode = .manual }
            else if m == "auto" { mode = .auto }
            else if m == "calendar" { mode = .calendar }
        }
        if let d = cfg.ringDelaySeconds, ringDelays.contains(d) { ringDelaySeconds = d }
        if let vd = cfg.visitDurationMinutes, visitDurations.contains(vd) { visitDurationMinutes = vd }
        if let al = cfg.acceptedLanguages, !al.isEmpty {
            let idxs = al.split(separator: ",").compactMap { languageCodes.firstIndex(of: String($0)) }
            if !idxs.isEmpty { selectedLanguages = Set(idxs) }
        }
        if let sms = cfg.smsConfirmation { smsConfirmationEnabled = sms }
        if let consent = cfg.whatsappConsentGiven { whatsappConsentGiven = consent }
        if let wa = cfg.whatsappSummaries { whatsappSummariesEnabled = wa && whatsappConsentGiven }
        if !whatsappConsentGiven { whatsappSummariesEnabled = false }
        if let push = cfg.pushNotifications { pushNotificationsEnabled = push }
        if let pricing = cfg.pricingText, !pricing.isEmpty {
            let parsed = parseServices(pricingText: pricing, servicesText: cfg.servicesText)
            if !parsed.isEmpty { services = parsed }
        } else if let srvText = cfg.servicesText, !srvText.isEmpty {
            let parsed = parseServices(pricingText: nil, servicesText: srvText)
            if !parsed.isEmpty { services = parsed }
        }
        if let facts = cfg.factsText,
           let metaLine = facts.components(separatedBy: .newlines).first(where: { $0.hasPrefix("[Prefs ") }) {
            let inner = metaLine.replacingOccurrences(of: "[Prefs ", with: "").replacingOccurrences(of: "]", with: "")
            for token in inner.split(separator: " ") {
                let kv = token.split(separator: "=", maxSplits: 1).map(String.init)
                guard kv.count == 2 else { continue }
                switch kv[0] {
                case "mode":
                    if kv[1] == "manual" { mode = .manual }
                    else if kv[1] == "auto" { mode = .auto }
                    else if kv[1] == "calendar" { mode = .calendar }
                case "delay":
                    if let v = Int(kv[1].replacingOccurrences(of: "s", with: "")), ringDelays.contains(v) { ringDelaySeconds = v }
                case "visit":
                    if let v = Int(kv[1].replacingOccurrences(of: "m", with: "")), visitDurations.contains(v) { visitDurationMinutes = v }
                case "langs":
                    let idxs = kv[1].split(separator: ",").compactMap { languageCodes.firstIndex(of: String($0)) }
                    if !idxs.isEmpty { selectedLanguages = Set(idxs) }
                case "sms": smsConfirmationEnabled = (kv[1] == "1")
                case "wa": whatsappSummariesEnabled = (kv[1] == "1")
                case "push": pushNotificationsEnabled = (kv[1] == "1")
                default: break
                }
            }
        }
    }

    private static func parseServices(pricingText: String?, servicesText: String?) -> [ReceptionistService] {
        if let pricingText, !pricingText.isEmpty {
            let parts = pricingText.split(separator: ";").map { $0.trimmingCharacters(in: .whitespaces) }
            let items: [ReceptionistService] = parts.enumerated().compactMap { idx, item in
                let kv = item.split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
                guard kv.count == 2, !kv[0].isEmpty else { return nil }
                let digits = kv[1].filter { $0.isNumber }
                let price = Int(digits) ?? 0
                return ReceptionistService(id: "srv-remote-\(idx)", name: kv[0], price: price)
            }
            if !items.isEmpty { return items }
        }
        if let servicesText, !servicesText.isEmpty {
            let parts = servicesText.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
            return parts.enumerated().compactMap { idx, raw in
                guard !raw.isEmpty else { return nil }
                if let open = raw.lastIndex(of: "("), let close = raw.lastIndex(of: ")"), open < close {
                    let name = raw[..<open].trimmingCharacters(in: .whitespaces)
                    let digits = raw[raw.index(after: open)..<close].filter { $0.isNumber }
                    return ReceptionistService(id: "srv-remote-\(idx)", name: name, price: Int(digits) ?? 0)
                }
                return ReceptionistService(id: "srv-remote-\(idx)", name: raw, price: 150)
            }
        }
        return []
    }
}

struct ReceptionistScenario {
    let key: String
    let name: String
    let phone: String
    let service: String
    let term: String
    let address: String
    let highPriority: Bool
    /// Lines alternate AI / client, starting with the AI greeting.
    let script: [(text: String, confidence: Int)]

    var firstName: String { String(name.split(separator: " ").first ?? "") }
    var priority: String { highPriority ? DK.tr("Wysoki", "High") : DK.tr("Średni", "Medium") }
}

struct ReceptionistLiveMessage {
    let speaker: ReceptionistSpeaker
    let text: String
    let time: String
    let confidence: Int
}

/// State of the simulated live call; kept in the store so a minimised call can be reopened from home.
final class ReceptionistLiveSession {
    enum Status { case ringing, active, ended }

    let scenario: ReceptionistScenario
    var status = Status.ringing
    var speaker = ReceptionistSpeaker.silence
    var messages: [ReceptionistLiveMessage] = []
    var nextIndex = 0
    var playing = false
    var seconds = 0
    var paused = false
    var takenOver = false
    var detectedService: String?
    var detectedTerm: String?
    var detectedAddress: String?

    init(scenario: ReceptionistScenario) {
        self.scenario = scenario
    }
}

// MARK: - Store

final class ReceptionistDemoStore {

    private(set) static var shared = ReceptionistDemoStore()

    /// Logout: discard the in-memory store (real calls of the previous
    /// account included). Call AFTER clearing Receptionist prefs so the
    /// fresh store re-seeds plain demo data for the next account.
    static func resetForLogout() {
        shared = ReceptionistDemoStore()
    }

    static let aiName = DK.tr("AI", "AI")
    static var greeting: String { DK.tr("Dzień dobry, firma Jana, w czym mogę pomóc?", "Good morning, ServiceApp, how can I help?") }
    static var tapRepair: String { DK.tr("Naprawa kranu", "Tap repair") }
    static var nails: String { DK.tr("Paznokcie", "Nails") }
    static var consultation: String { DK.tr("Konsultacja", "Consultation") }
    static var visit: String { DK.tr("Wizyta", "Visit") }
    static var days: [String] { [DK.tr("Pon", "Mon"), DK.tr("Wt", "Tue"), DK.tr("Śr", "Wed"), DK.tr("Cz", "Thu"), DK.tr("Pt", "Fri"), DK.tr("Sb", "Sat"), DK.tr("Nd", "Sun")] }
    static var languages: [String] { ReceptionistPrefs.languageCodes.map { ReceptionistPrefs.nativeLanguageName($0) } }

    static let clock: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    var stats = ReceptionistPrefs.demoDataPurged ? (calls: 0, bookings: 0) : (calls: 6, bookings: 3)
    var settings: ReceptionistSettings {
        get { ReceptionistPrefs.loadSettingsStruct() }
        set { ReceptionistPrefs.saveSettingsStruct(newValue) }
    }
    var live: ReceptionistLiveSession?

    var calls: [ReceptionistCallRecord] = ReceptionistPrefs.demoDataPurged ? [] : [
        ReceptionistCallRecord(
            id: "call-1", name: "Pedro Silva", service: DK.tr("Naprawa kranu", "Tap repair"), time: "10:15",
            dateLabel: DK.tr("Jutro 9:00 • Zapisano", "Tomorrow 09:00 • Booked"), phone: "+55 11 98412-3456", duration: "00:34", status: .booked,
            summary: "Pedro Silva — burst pipe, water everywhere. Booked for tomorrow 09:00 at 12 Maple Street.",
            calendarNote: "Saved to calendar: Tomorrow 09:00 • 12 Maple Street",
            transcript: ReceptionistExampleAudio.lines(languageCode: "pt", scenarioIndex: 0) ?? [],
            originalLanguageCode: "pt",
            recordingUrl: "https://receptionist.serviceapp.mobi/audio/pt-0.mp3",
            exampleScenarioIndex: 0),
        ReceptionistCallRecord(
            id: "call-2", name: "Ana Costa", service: "AC Maintenance", time: "09:40",
            dateLabel: DK.tr("Jutro 11:00 • Zapisano", "Tomorrow 11:00 • Booked"), phone: "+55 11 99122-3344", duration: "00:32", status: .booked,
            summary: "Ana Costa — air conditioning stopped cooling. Booked for tomorrow 11:00 at 45 Pine Road.",
            calendarNote: "Saved to calendar: Tomorrow 11:00 • 45 Pine Road",
            transcript: ReceptionistExampleAudio.lines(languageCode: "pt", scenarioIndex: 2) ?? [],
            originalLanguageCode: "pt",
            recordingUrl: "https://receptionist.serviceapp.mobi/audio/pt-2.mp3",
            exampleScenarioIndex: 2),
        ReceptionistCallRecord(
            id: "call-3", name: "Mateo García", service: DK.tr("Konsultacja", "Electrical inspection"), time: "08:55",
            dateLabel: DK.tr("Dziś 16:30 • Zapisano", "Today 16:30 • Booked"), phone: "+34 612 111 999", duration: "00:30", status: .booked,
            summary: "Mateo García — half the kitchen has no power, lights flickering. Booked today 16:30 at 8 Oak Avenue.",
            calendarNote: "Saved to calendar: Today 16:30 • 8 Oak Avenue",
            transcript: ReceptionistExampleAudio.lines(languageCode: "es", scenarioIndex: 1) ?? [],
            originalLanguageCode: "es",
            recordingUrl: "https://receptionist.serviceapp.mobi/audio/es-1.mp3",
            exampleScenarioIndex: 1)
    ]

    let scenarios: [ReceptionistScenario] = [
        ReceptionistScenario(
            key: "pedro", name: "Pedro Silva", phone: "+55 11 98412-3456", service: DK.tr("Naprawa kranu", "Tap repair"),
            term: DK.tr("Czwartek 9:00", "Thursday 09:00 • Rua Augusta 120"), address: "Rua Augusta 120, São Paulo", highPriority: true,
            script: [
                ("Good morning, ServiceApp AI Receptionist. Could you please tell me your first and last name?", 99),
                ("Good morning, my name is Pedro Silva.", 98),
                ("Thank you, Pedro. What problem or issue would you like to discuss?", 99),
                ("My kitchen tap is leaking and needs repair.", 97),
                ("Would you like the specialist to call you back, or would you like to schedule an appointment — and for what date and time?", 99),
                ("I want to book an appointment for Thursday at 09:00.", 98),
                ("Thursday at 09:00 is free. What is the address where the specialist should arrive?", 99),
                ("Rua Augusta 120, São Paulo.", 98)
            ]),
        ReceptionistScenario(
            key: "ana", name: "Ana Costa", phone: "+55 11 99122-3344", service: "AC Maintenance",
            term: DK.tr("Piątek 14:00", "Friday 14:00 • Av. Paulista 900"), address: "Av. Paulista 900, São Paulo", highPriority: false,
            script: [
                ("Good morning, ServiceApp AI Receptionist. May I have your first and last name, please?", 99),
                ("Hi, I'm Ana Costa. I need AC maintenance — also, can you tell me which AC brand is best?", 97),
                ("I'm sorry, I only answer calls to save notes or book appointments — please discuss other questions directly with the specialist. Would you like a call back or to book a date and time?", 99),
                ("Let's book Friday at 14:00.", 98),
                ("Great. What is the street address where the specialist should arrive?", 99),
                ("Av. Paulista 900, São Paulo.", 98)
            ]),
        ReceptionistScenario(
            key: "mateo", name: "Mateo García", phone: "+34 612 111 999", service: "Electrical inspection",
            term: "Call back requested (No booking)", address: "—", highPriority: false,
            script: [
                ("Good morning, ServiceApp AI Receptionist. Could you please tell me your first and last name?", 99),
                ("Hello, my name is Mateo García.", 98),
                ("Thank you, Mateo. What issue would you like to discuss?", 99),
                ("I need to discuss an electrical panel inspection.", 97),
                ("Would you like the specialist to call you back, or would you like to book a date and time?", 99),
                ("Please ask them to call me back — don't book an appointment yet.", 98)
            ])
    ]

    private static func ai(_ pl: String, _ en: String) -> ReceptionistLine {
        ReceptionistLine(speaker: .ai, text: "\(aiName): " + DK.tr(pl, en))
    }

    private static func client(_ pl: String, _ en: String, female: Bool = false) -> ReceptionistLine {
        ReceptionistLine(speaker: .client, text: DK.tr((female ? "Klientka: " : "Klient: ") + pl, "Client: " + en))
    }

    func call(_ id: String) -> ReceptionistCallRecord? {
        calls.first { $0.id == id }
    }

    func scenario(_ key: String) -> ReceptionistScenario {
        scenarios.first { $0.key == key } ?? scenarios[0]
    }

    func scenarioKey(for name: String) -> String {
        scenarios.first { $0.firstName == name }?.key ?? scenarios[0].key
    }

    func cycleStatus(_ id: String) -> ReceptionistCallStatus? {
        guard let index = calls.firstIndex(where: { $0.id == id }) else { return nil }
        let order = ReceptionistCallStatus.allCases
        let next = order[((order.firstIndex(of: calls[index].status) ?? 0) + 1) % order.count]
        calls[index].status = next
        if calls[index].isRealBackendCall {
            let apiStatus: ReceptionistAPI.CallStatus = {
                switch next {
                case .booked: return .answered
                case .callback: return .callback
                case .missed: return .missed
                }
            }()
            Task { try? await ReceptionistAPI.shared.updateCallStatus(callId: id, status: apiStatus) }
        }
        return next
    }

    func simulateCall() -> ReceptionistCallRecord {
        let configuredServices = ReceptionistPrefs.services.map { $0.name }
        let servicePool = configuredServices.isEmpty ? [Self.visit, Self.consultation, Self.tapRepair, Self.nails] : configuredServices
        let callers = [
            ("Carlos Mendes", "+55 11 98877-6655", "Rua Oscar Freire 80, São Paulo", false),
            ("Camila Souza", "+55 11 97766-5544", "Rua Bela Cintra 45, São Paulo", true),
            ("Lucas Oliveira", "+55 21 99654-3210", "Av. Atlântica 500, Rio de Janeiro", false),
            ("Sofia Herrera", "+34 622 334 455", "Calle Serrano 24, Madrid", true)
        ]
        let (fullName, phone, visitAddress, wantsCallbackOnly) = callers.randomElement() ?? callers[0]
        let service = servicePool.randomElement() ?? Self.visit
        let topic = service.lowercased()
        let activeMode = ReceptionistPrefs.mode

        if activeMode == .manual {
            let call = ReceptionistCallRecord(
                id: "call-\(UUID().uuidString)", name: fullName, service: service, time: receptionistNow(),
                dateLabel: DK.tr("Tryb ręczny • Nie odebrano", "Manual mode • Missed"), phone: phone, duration: "00:00", status: .missed,
                summary: DK.trf("Połączenie od %1$@ — AI była wstrzymana (tryb „Odbieram sam”).",
                                "Call from %1$@ — AI was paused (“I answer” mode).", fullName),
                calendarNote: DK.tr("Brak automatycznej rezerwacji — oddzwoń ręcznie", "No automatic booking — call back manually"),
                transcript: [
                    ReceptionistLine(speaker: .ai, text: DK.tr("AI: Tryb „Odbieram sam” — połączenie skierowane bezpośrednio do Ciebie.",
                                                               "AI: “I answer” mode — call routed directly to you."))
                ])
            calls.insert(call, at: 0)
            stats.calls += 1
            return call
        }

        let slot = ReceptionistPrefs.nextAvailableSlot()
        let shouldBook = !wantsCallbackOnly && (activeMode == .calendar) && ReceptionistPrefs.autoCalendarEnabled
        let status: ReceptionistCallStatus = shouldBook ? .booked : .callback
        let dateLabel = shouldBook
            ? "\(slot.label) • \(DK.tr("Zapisano", "Booked"))"
            : (wantsCallbackOnly ? "Call back requested • No booking" : DK.tr("Dziś • Do potwierdzenia", "To be confirmed"))
        let smsNote = ReceptionistPrefs.smsConfirmationEnabled
            ? " • " + DK.tr("Wysłano SMS", "SMS sent")
            : ""
        let calendarNote = shouldBook
            ? "Saved to calendar: \(slot.label) • \(visitAddress)\(smsNote)"
            : "No calendar booking — caller requested a call back"

        let callId = "call-\(UUID().uuidString)"
        let transcriptLines: [ReceptionistLine] = wantsCallbackOnly
            ? [
                ReceptionistLine(speaker: .ai, text: "AI: Good morning, ServiceApp AI Receptionist. Could you please tell me your first and last name?"),
                ReceptionistLine(speaker: .client, text: "Client: Hello, my name is \(fullName)."),
                ReceptionistLine(speaker: .ai, text: "AI: Thank you. What problem or issue would you like to discuss?"),
                ReceptionistLine(speaker: .client, text: "Client: I want to discuss \(topic)."),
                ReceptionistLine(speaker: .ai, text: "AI: Would you like a call back, or would you like to schedule a date and time?"),
                ReceptionistLine(speaker: .client, text: "Client: Please ask them to call me back first — don't book an appointment yet."),
                ReceptionistLine(speaker: .ai, text: "AI: Understood, \(fullName). I saved your note and call-back request without booking a meeting.")
            ]
            : [
                ReceptionistLine(speaker: .ai, text: "AI: Good morning, ServiceApp AI Receptionist. Could you please tell me your first and last name?"),
                ReceptionistLine(speaker: .client, text: "Client: Good morning, my name is \(fullName)."),
                ReceptionistLine(speaker: .ai, text: "AI: Thank you. What problem or issue would you like to discuss?"),
                ReceptionistLine(speaker: .client, text: "Client: I need help with \(topic)."),
                ReceptionistLine(speaker: .ai, text: "AI: Would you like a call back, or would you like to book an appointment — and for what date and time?"),
                ReceptionistLine(speaker: .client, text: "Client: Let's book an appointment for \(slot.label)."),
                ReceptionistLine(speaker: .ai, text: "AI: What is the exact address where the specialist should arrive?"),
                ReceptionistLine(speaker: .client, text: "Client: \(visitAddress)."),
                ReceptionistLine(speaker: .ai, text: shouldBook
                    ? "AI: Confirmed for \(fullName): \(slot.label) at \(visitAddress). Thank you!"
                    : "AI: I recorded your request for \(slot.label) at \(visitAddress) for confirmation. Thank you!")
            ]

        let call = ReceptionistCallRecord(
            id: callId, name: fullName, service: service, time: receptionistNow(),
            dateLabel: dateLabel, phone: phone, duration: "01:24", status: status,
            summary: shouldBook
                ? "\(fullName) — \(topic). Booked \(slot.label) at \(visitAddress)."
                : "\(fullName) — \(topic). Call back requested.",
            calendarNote: calendarNote,
            transcript: transcriptLines)
        calls.insert(call, at: 0)
        stats.calls += 1
        if shouldBook {
            stats.bookings += 1
            ReceptionistCalendarSync.saveEventIfNeeded(
                id: callId,
                title: "ServiceApp: \(fullName) — \(service)",
                notes: "\(phone) • \(visitAddress) • \(call.summary)",
                startDate: slot.date,
                durationMinutes: ReceptionistPrefs.visitDurationMinutes
            )
        }
        return call
    }

    /// Registers or refreshes a backend call in the store so summary & recorded call screens work identically.
    @discardableResult
    func upsertRealCall(_ apiCall: ReceptionistAPI.Call) -> ReceptionistCallRecord {
        let mappedStatus: ReceptionistCallStatus = {
            switch apiCall.status {
            case .answered: return .booked
            case .callback: return .callback
            case .missed: return .missed
            }
        }()
        let lines: [ReceptionistLine]
        if let raw = apiCall.transcript, !raw.isEmpty {
            lines = raw.map { item in
                let tag = (item.speaker ?? item.role ?? "").lowercased()
                let speaker: ReceptionistSpeaker
                if tag.contains("ai") || tag.contains("assistant") || tag.contains("agent") || tag.contains("bot") {
                    speaker = .ai
                } else if tag.contains("owner") || tag.contains("you") || tag.contains("host") {
                    speaker = .you
                } else {
                    speaker = .client
                }
                let who = speaker == .ai ? Self.aiName : speaker == .you ? DK.tr("Ty", "You") : apiCall.name
                let clean = receptionistStripSpeakerPrefix(item.text)
                return ReceptionistLine(speaker: speaker, text: "\(who): \(clean)")
            }
        } else {
            let topic = apiCall.service.lowercased()
            lines = [
                Self.ai(Self.greeting, Self.greeting),
                Self.client("Dzień dobry, chodzi o \(topic).", "Good morning, I'm calling about \(topic)."),
                Self.ai("Rozumiem. Sprawdzam dostępny termin: \(apiCall.dateLabel).", "I understand. Checking availability: \(apiCall.dateLabel)."),
                Self.client("Świetnie, dziękuję za pomoc.", "Great, thank you for your help.")
            ]
        }
        let record = ReceptionistCallRecord(
            id: apiCall.id,
            name: apiCall.name,
            service: apiCall.service,
            time: apiCall.time,
            dateLabel: apiCall.dateLabel,
            phone: apiCall.phone ?? "—",
            duration: apiCall.duration ?? "01:15",
            status: mappedStatus,
            summary: apiCall.summary ?? DK.trf("Połączenie z %1$@ — %2$@", "Call with %1$@ — %2$@", apiCall.name, apiCall.service),
            calendarNote: apiCall.calendarNote ?? apiCall.dateLabel,
            transcript: lines,
            recordingUrl: apiCall.recordingUrl,
            isRealBackendCall: true
        )
        if let idx = calls.firstIndex(where: { $0.id == record.id }) {
            calls[idx] = record
        } else {
            calls.append(record)
        }
        return record
    }

    /// Permanently removes sample/demo calls and stats as soon as a paid
    /// subscription is active, before any real call is recorded.
    func purgeDemoData() {
        ReceptionistPrefs.demoDataPurged = true
        calls.removeAll { !$0.isRealBackendCall }
        stats = (calls: 0, bookings: 0)
    }

    /// Turns the finished live session into a booked call on top of the list.
    func finishLive(_ session: ReceptionistLiveSession) -> ReceptionistCallRecord {
        let scenario = session.scenario
        let term = session.detectedTerm ?? scenario.term
        let address = session.detectedAddress ?? scenario.address
        let topic = scenario.service.lowercased()
        let lines = session.messages.map { message -> ReceptionistLine in
            let who = message.speaker == .ai ? Self.aiName : message.speaker == .you ? DK.tr("Ty", "You") : scenario.firstName
            return ReceptionistLine(speaker: message.speaker, text: "\(who): \(message.text)")
        }
        let call = ReceptionistCallRecord(
            id: "call-live-\(UUID().uuidString)", name: scenario.firstName, service: scenario.service, time: receptionistNow(),
            dateLabel: term, phone: scenario.phone, duration: receptionistClock(session.seconds), status: .booked,
            summary: lines.isEmpty
                ? DK.trf("Połączenie z %1$@ — %2$@", "Call with %1$@ — %2$@", "\(scenario.name)", "\(scenario.service)")
                : DK.trf("Klient: %1$@ — %2$@, termin %3$@", "Client: %1$@ — %2$@, appointment %3$@", "\(scenario.name)", "\(topic)", "\(term)"),
            calendarNote: DK.trf("Zapisano w kalendarzu: %1$@, %2$@", "Saved to calendar: %1$@, %2$@", "\(term)", "\(address)"),
            transcript: lines.isEmpty ? [Self.ai(Self.greeting, Self.greeting)] : lines,
            fromLive: true)
        calls.insert(call, at: 0)
        stats.calls += 1
        stats.bookings += 1
        if ReceptionistPrefs.mode == .calendar {
            let slot = ReceptionistPrefs.nextAvailableSlot()
            ReceptionistCalendarSync.saveEventIfNeeded(
                id: call.id,
                title: "ServiceApp: \(scenario.name) — \(scenario.service)",
                notes: "\(scenario.phone) • \(address)",
                startDate: slot.date,
                durationMinutes: ReceptionistPrefs.visitDurationMinutes
            )
        }
        live = nil
        return call
    }
}

// MARK: - Helpers

private func receptionistClock(_ seconds: Int) -> String {
    String(format: "%02d:%02d", seconds / 60, seconds % 60)
}

private func receptionistParseDuration(_ text: String) -> Int? {
    let parts = text.split(separator: ":").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
    if parts.count == 2 { return parts[0] * 60 + parts[1] }
    if parts.count == 3 { return parts[0] * 3600 + parts[1] * 60 + parts[2] }
    return nil
}

/// Removes a leading speaker label (e.g. "AI: ", "Client: ", "Klient: ", "Piotr: ") from stored transcript lines.
private func receptionistStripSpeakerPrefix(_ text: String) -> String {
    guard let colon = text.firstIndex(of: ":") else { return text }
    let prefix = text[..<colon]
    guard prefix.count <= 24, !prefix.contains("."), !prefix.contains("/") else { return text }
    let rest = text[text.index(after: colon)...].trimmingCharacters(in: .whitespaces)
    return rest.isEmpty ? text : rest
}

private func receptionistNow() -> String {
    ReceptionistDemoStore.clock.string(from: Date())
}

private func receptionistWhite(_ alpha: CGFloat) -> UIColor {
    UIColor.white.withAlphaComponent(alpha)
}

/// Timer in `.common` mode so it keeps firing while the user scrolls.
private func receptionistTimer(_ interval: TimeInterval, repeats: Bool = false, _ block: @escaping () -> Void) -> Timer {
    let timer = Timer(timeInterval: interval, repeats: repeats) { _ in block() }
    RunLoop.main.add(timer, forMode: .common)
    return timer
}

/// Rounded padded container; with `gradient` the fill is a gradient clipped to the corners.
private func receptionistBox(_ content: UIView, inset: CGFloat = 12, horizontal: CGFloat? = nil, background: UIColor = DK.soft,
                             radius: CGFloat = 16, gradient: [UIColor]? = nil) -> UIView {
    let side = horizontal ?? inset
    let box = DK.padded(content, UIEdgeInsets(top: inset, left: side, bottom: inset, right: side))
    box.backgroundColor = background
    box.layer.cornerRadius = radius
    if let gradient = gradient {
        let fill = DKGradientView(colors: gradient)
        fill.frame = box.bounds
        fill.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        box.insertSubview(fill, at: 0)
        box.clipsToBounds = true
    }
    return box
}

private func receptionistIconButton(_ symbol: String, label: String, style: DKButton.Style = .soft(tint: DK.ink, background: DK.tile),
                                    size: CGFloat = 36, action: @escaping () -> Void) -> DKButton {
    let button = DKButton(title: "", symbol: symbol, style: style, height: size)
    button.widthAnchor.constraint(equalToConstant: size).isActive = true
    button.accessibilityLabel = label
    button.onTap = action
    return button
}

private func receptionistHeading(_ text: String, size: CGFloat = 16) -> UIView {
    DK.padded(DK.label(text, size: size, weight: .bold), UIEdgeInsets(top: 8, left: 0, bottom: 0, right: 0))
}

/// Chat bubble: AI (gradient) and "you" (violet) on the right, the client on the left.
private func receptionistBubble(_ speaker: ReceptionistSpeaker, title: String? = nil, text: String, meta: String? = nil) -> UIView {
    let mine = speaker != .client
    var labels: [UIView] = []
    if let title = title {
        labels.append(DK.label(title, size: 11, weight: .bold, color: mine ? receptionistWhite(0.85) : DK.blue, lines: 1))
    }
    labels.append(DK.label(text, size: title == nil ? 12 : 13, color: mine ? .white : DK.ink))
    if let meta = meta {
        labels.append(DK.label(meta, size: 10, color: mine ? receptionistWhite(0.75) : DK.faint, lines: 1, alignment: .right))
    }
    let bubble = receptionistBox(DK.vstack(labels, spacing: 2), inset: 8, horizontal: 12, background: speaker == .you ? DK.violet : DK.tile,
                                 gradient: speaker == .ai ? [DK.blue, DK.cyan] : nil)
    bubble.clipsToBounds = true
    bubble.layer.maskedCorners = mine
        ? [.layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMinXMaxYCorner]
        : [.layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMaxXMaxYCorner]
    bubble.translatesAutoresizingMaskIntoConstraints = false
    let row = UIView()
    row.addSubview(bubble)
    NSLayoutConstraint.activate([
        bubble.topAnchor.constraint(equalTo: row.topAnchor),
        bubble.bottomAnchor.constraint(equalTo: row.bottomAnchor),
        mine ? bubble.trailingAnchor.constraint(equalTo: row.trailingAnchor) : bubble.leadingAnchor.constraint(equalTo: row.leadingAnchor),
        bubble.widthAnchor.constraint(lessThanOrEqualTo: row.widthAnchor, multiplier: 0.86)
    ])
    return row
}

/// Row of rounded bars that scale vertically like a voice waveform.
final class ReceptionistWaveView: UIView {

    private let bars: [CAGradientLayer]
    private let barWidth: CGFloat
    private lazy var height = heightAnchor.constraint(equalToConstant: 92)
    private var large = true
    private var animating = false
    private var duration: CFTimeInterval = 0

    init(count: Int, barWidth: CGFloat = 5) {
        bars = (0..<count).map { _ in CAGradientLayer() }
        self.barWidth = barWidth
        super.init(frame: .zero)
        bars.forEach {
            $0.cornerRadius = barWidth / 2
            layer.addSublayer($0)
        }
        translatesAutoresizingMaskIntoConstraints = false
        height.isActive = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func apply(colors: [UIColor], duration: CFTimeInterval, animating: Bool, dimmed: Bool = false, large: Bool = true) {
        let restart = animating != self.animating || duration != self.duration
        self.large = large
        self.animating = animating
        self.duration = duration
        height.constant = large ? 92 : 48
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        bars.forEach {
            $0.colors = colors.map { $0.cgColor }
            $0.opacity = dimmed ? 0.35 : 1
        }
        CATransaction.commit()
        setNeedsLayout()
        if restart { animate() }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let step = barWidth + 3
        var x = (bounds.width - CGFloat(bars.count) * step + 3) / 2
        for (index, bar) in bars.enumerated() {
            let barHeight = large ? 28 + CGFloat((index * 37) % 58) : 16 + CGFloat((index * 23) % 26)
            // bounds + position (not frame): the bars carry a scale transform.
            bar.bounds = CGRect(x: 0, y: 0, width: barWidth, height: barHeight)
            bar.position = CGPoint(x: x + barWidth / 2, y: bounds.midY)
            x += step
        }
        CATransaction.commit()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil { animate() }
    }

    private func animate() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for (index, bar) in bars.enumerated() {
            bar.removeAnimation(forKey: "wave")
            bar.transform = CATransform3DMakeScale(1, animating ? 1 : 0.3, 1)
            guard animating else { continue }
            let wave = CAKeyframeAnimation(keyPath: "transform.scale.y")
            wave.values = [0.18, 0.85, 1, 0.45, 0.18]
            wave.duration = duration
            wave.timeOffset = Double(index % 8) * 0.07
            wave.repeatCount = .infinity
            wave.isRemovedOnCompletion = false
            bar.add(wave, forKey: "wave")
        }
        CATransaction.commit()
    }
}

// MARK: - Home

final class ReceptionistViewController: DKScreenViewController {

    private let store = ReceptionistDemoStore.shared
    private var realCalls: [ReceptionistAPI.Call] = []
    private var realBookings: [ReceptionistAPI.Booking] = []
    private var isLoading = true
    /// true = tenant bought a plan (backend status active), false = demo mode
    private var isLive = false
    /// Backend did not answer: show an error, never demo/zero as real data.
    private var loadFailed = false
    /// Real HTTP error (e.g. "HTTP 401: …") when the backend answered with
    /// an error; nil for a genuine network failure ("No connection").
    private var loadErrorMessage: String?

    init() {
        super.init(nibName: nil, bundle: nil)
        title = DK.tr("Moja Recepcjonistka", "My Receptionist")
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        let help = ServiceTheme.makeTopBarPillItem(
            image: DK.symbol("questionmark.circle", size: 15, weight: .bold),
            accessibilityLabel: DK.tr("Pomoc", "Help"),
            target: self,
            action: #selector(openHelp)
        )
        navigationItem.rightBarButtonItems = (navigationItem.rightBarButtonItems ?? []) + [help]
        NotificationCenter.default.addObserver(self, selector: #selector(onAppLanguageChanged), name: ServiceAppI18n.languageDidChangeNotification, object: nil)
        loadRealData()
    }

    @objc private func onAppLanguageChanged() {
        title = DK.tr("Moja Recepcjonistka", "My Receptionist")
        rebuild()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        title = DK.tr("Moja Recepcjonistka", "My Receptionist")
        loadRealData()
    }

    private func loadRealData() {
        Task { [weak self] in
            guard let self else { return }
            var provisionErrorMessage: String?
            if !ReceptionistAPI.shared.isLinked {
                do {
                    // No user_id from here: the API derives the LOGIN
                    // identity. The old "login"/"userEmail" defaults are
                    // never written, so this always sent the device UUID
                    // and created a tenant the login could never recover
                    // (HTTP 401 tenant_recovery_requires_login).
                    _ = try await ReceptionistAPI.shared.provisionTenantIfNeeded(userId: nil)
                } catch {
                    provisionErrorMessage = ReceptionistAPI.displayMessage(for: error)
                }
            }
            let provisionError = provisionErrorMessage
            guard ReceptionistAPI.shared.isLinked else {
                await MainActor.run {
                    self.isLoading = false
                    self.loadFailed = true
                    self.loadErrorMessage = provisionError
                    self.rebuild()
                }
                return
            }
            async let calls = try? ReceptionistAPI.shared.listCalls()
            async let bookings = try? ReceptionistAPI.shared.listBookings()
            async let usageResult = Self.fetchUsage()
            let (c, b, usageOutcome) = await (calls, bookings, usageResult)
            let u = usageOutcome.usage
            await MainActor.run {
                self.realCalls = c ?? []
                self.realBookings = b ?? []
                if ReceptionistPrefs.mode == .calendar {
                    ReceptionistCalendarSync.syncBookings(self.realBookings, defaultDurationMinutes: ReceptionistPrefs.visitDurationMinutes)
                }
                // Paid subscription (active/trialing or running PIX month):
                // demo/test data disappears immediately, even with no real
                // calls yet — only real calendar entries, recorded calls
                // and contacts show from now on (empty states until then).
                if u?.hasPaidPlan == true {
                    self.store.purgeDemoData()
                }
                self.isLive = ReceptionistPrefs.demoDataPurged
                    || u?.hasPaidPlan == true
                    || !self.realCalls.isEmpty
                    || !self.realBookings.isEmpty
                // Offline/5xx: usage is the source of truth for paid state.
                // Without it we cannot tell demo from real, so surface an
                // error instead of presenting demo calls/stats (or fake
                // zeros for a paying user) as real data.
                self.loadFailed = (u == nil)
                self.loadErrorMessage = usageOutcome.errorMessage
                self.isLoading = false
                self.rebuild()
            }
        }
    }

    /// Usage is the paid-state source of truth; keep its HTTP error so the
    /// screen can show the real status/message instead of "No connection".
    private static func fetchUsage() async -> (usage: ReceptionistAPI.Usage?, errorMessage: String?) {
        do {
            return (try await ReceptionistAPI.shared.usage(), nil)
        } catch {
            return (nil, ReceptionistAPI.displayMessage(for: error))
        }
    }

    private func syncActiveModeToBackend(_ mode: ReceptionistWorkMode) {
        guard ReceptionistAPI.shared.isLinked else { return }
        Task {
            let current = try? await ReceptionistAPI.shared.getConfig()
            let updated = ReceptionistPrefs.buildBackendConfig(base: current, greetingStyle: current?.greetingStyle ?? "company")
            try? await ReceptionistAPI.shared.saveConfig(updated)
        }
    }

    override func buildContent() -> [UIView] {
        let mode = ReceptionistPrefs.mode
        let statusTint: UIColor = mode == .manual ? DK.amber : DK.green
        let statusBg: UIColor = mode == .manual ? DK.amberSoft : DK.greenSoft
        let statusPill = DKBadge(mode.title, color: statusTint, background: statusBg)

        let header = DKCard([DK.hstack([
            DKIconTile(symbol: "headphones", size: 52, gradient: true),
            DK.vstack([
                DK.label("ServiceApp", size: 20, weight: .bold),
                DK.label(DK.tr("AI Recepcjonistka", "AI Receptionist"), size: 13, color: DK.muted)
            ], spacing: 0),
            DK.spacer(),
            statusPill
        ], spacing: 12)])

        let tabs = DKPillTabs(titles: ReceptionistWorkMode.allCases.map { $0.title }, selectedIndex: mode.rawValue)
        tabs.onChange = { [weak self] index in
            guard let self = self else { return }
            let chosen = ReceptionistWorkMode(rawValue: index) ?? .manual
            if chosen == .manual {
                ReceptionistPrefs.mode = .manual
                self.syncActiveModeToBackend(.manual)
                self.rebuild()
                self.toast("\(chosen.title) — \(chosen.detail)")
                return
            }
            // Paid gate: Auto / Auto Calendar require an active paid subscription.
            Task { [weak self] in
                guard let self else { return }
                let usage = try? await ReceptionistAPI.shared.usage()
                await MainActor.run {
                    if usage?.allowed == true && usage?.plan != nil && usage?.plan != "free" {
                        ReceptionistPrefs.mode = chosen
                        if chosen == .calendar {
                            ReceptionistPrefs.autoCalendarEnabled = true
                        }
                        self.syncActiveModeToBackend(chosen)
                        self.rebuild()
                        self.toast("\(chosen.title) — \(chosen.detail)")
                    } else {
                        self.rebuild()
                        self.toast(DK.tr("Wymagana płatna subskrypcja Recepcjonistki AI", "A paid AI Receptionist subscription is required"))
                        self.navigationController?.pushViewController(ReceptionistPlansViewController(), animated: true)
                    }
                }
            }
        }

        // Mode description box right below Answer / Auto / Auto - calendar tabs (per original graphic design)
        let modeDescriptionBox = receptionistBox(
            DK.hstack([
                DKIconTile(
                    symbol: mode.symbolName,
                    tint: mode == .manual ? DK.amber : DK.blue,
                    background: .white,
                    size: 36
                ),
                DK.vstack([
                    DK.label(mode.detail, size: 13, weight: .bold, color: DK.ink),
                    DK.label(mode.explanation, size: 12, color: DK.text)
                ], spacing: 2)
            ], spacing: 10, alignment: .top),
            inset: 12,
            background: mode == .manual ? DK.amberSoft : DK.blueSoft,
            radius: 16
        )

        // Niebieski pasek statystyk — kompaktowy, cieniowany jak przyciski menu
        let today = Calendar.current.isDateInToday
        let todayCalls = isLive ? realCalls.filter { today($0.startedAtDate) }.count : store.stats.calls
        let todayBookings = isLive ? realBookings.filter { today($0.startsAtDate) }.count : store.stats.bookings
        let statsText = loadFailed
            ? (loadErrorMessage ?? DK.tr("Brak połączenia", "No connection"))
            : String(format: DK.tr("%d odebranych, %d rezerwacje", "%d answered, %d bookings"), todayCalls, todayBookings)

        let statsCard = DKCard([
            DK.hstack([
                DKIconTile(symbol: "calendar.badge.checkmark", size: 36, gradient: true),
                DK.vstack([
                    DK.label(DK.tr("DZISIAJ", "TODAY"), size: 10, weight: .bold, color: .white.withAlphaComponent(0.7)),
                    DK.label(statsText,
                             size: 15, weight: .bold, color: .white)
                ], spacing: 2)
            ], spacing: 10)
        ], padding: 12)
        statsCard.backgroundColor = DK.blue
        statsCard.layer.shadowColor = UIColor.black.cgColor
        statsCard.layer.shadowOpacity = 0.15
        statsCard.layer.shadowRadius = 8
        statsCard.layer.shadowOffset = CGSize(width: 0, height: 4)

        var views: [UIView] = [header, tabs, modeDescriptionBox]

        // Required Call Forwarding Setup Card — proactively suggested whenever AI mode is active and forwarding isn't set yet
        if mode != .manual && !ReceptionistPrefs.forwardingConfigured {
            let setupBtn = DKButton(
                title: DK.tr("Skonfiguruj krok po kroku →", "Set up step by step →"),
                symbol: "phone.arrow.right",
                style: .primary,
                height: 44,
                fontSize: 13
            )
            setupBtn.onTap = { [weak self] in
                self?.navigationController?.pushViewController(ReceptionistForwardingViewController(), animated: true)
            }
            let reqBadge = DKBadge(DK.tr("WYMAGANE", "REQUIRED"), color: DK.amber, background: DK.amberSoft)
            let forwardingBanner = DKCard([
                DK.hstack([
                    DKIconTile(symbol: "exclamationmark.triangle.fill", tint: DK.amber, background: DK.amberSoft, size: 36),
                    DK.label(DK.tr("Przekieruj połączenia do AI", "Forward incoming calls to AI"), size: 15, weight: .bold),
                    DK.spacer(),
                    reqBadge
                ], spacing: 10),
                DK.label(
                    DK.tr("Aby Recepcjonistka AI odbierała telefony przychodzące na Twój numer, włącz przekierowanie połączeń w 2 prostych krokach.",
                          "Incoming calls must be forwarded to your AI Receptionist so Sofia can answer when you cannot pick up. Complete this in 2 quick steps."),
                    size: 12,
                    color: DK.text
                ),
                setupBtn
            ], padding: 14, spacing: 10)
            forwardingBanner.layer.borderColor = DK.amber.withAlphaComponent(0.35).cgColor
            views.append(forwardingBanner)
        }

        views.append(contentsOf: [statsCard, receptionistHeading(DK.tr("Ostatnie połączenia", "Recent calls"))])

        if isLoading {
            views.append(DKEmptyState(symbol: "arrow.clockwise", title: DK.tr("Ładowanie…", "Loading…")))
        } else if loadFailed {
            views.append(DKEmptyState(symbol: "wifi.slash", title: loadErrorMessage.map { "\($0). " + DK.tr("Dane Recepcjonistki są niedostępne.", "Receptionist data is unavailable.") } ?? DK.tr("Brak połączenia. Dane Recepcjonistki są niedostępne.", "No connection. Receptionist data is unavailable.")))
            let retry = DKButton(title: DK.tr("Spróbuj ponownie", "Try again"), symbol: "arrow.clockwise", style: .primary, height: 46, fontSize: 14)
            retry.onTap = { [weak self] in
                self?.isLoading = true
                self?.loadFailed = false
                self?.loadErrorMessage = nil
                self?.rebuild()
                self?.loadRealData()
            }
            views.append(retry)
        } else if !isLive {
            // Demo data is labelled as demo, never presented as real calls.
            views.append(receptionistBox(
                DK.label(DK.tr("DEMO — przykładowe połączenia. Po wykupieniu pakietu zobaczysz tu prawdziwe dane.", "DEMO — sample calls. After subscribing you will see your real data here."),
                         size: 11, color: DK.muted, alignment: .center),
                inset: 12, background: DK.soft
            ))
            // Demo mode — sample calls only for never-subscribed users
            if store.calls.isEmpty {
                views.append(DKEmptyState(symbol: "phone", title: DK.tr("Brak połączeń", "No calls yet")))
            }
            for call in store.calls {
                let row = DKRow(
                    leading: DKIconTile(symbol: call.status == .missed ? "phone.down" : "checkmark", tint: call.status.tint, background: call.status.background),
                    title: "\(call.time) \(call.name) - \(call.service)",
                    subtitle: call.dateLabel,
                    trailingView: DKBadge(call.status.title, color: call.status.tint, background: call.status.background)
                )
                row.onTap = { [weak self] in
                    self?.navigationController?.pushViewController(ReceptionistSummaryViewController(callId: call.id), animated: true)
                }
                views.append(DKCard([row], padding: 12))
            }
        } else if realCalls.isEmpty {
            views.append(DKEmptyState(symbol: "phone", title: DK.tr("Brak połączeń", "No calls yet")))
        } else {
            for call in realCalls.prefix(10) {
                let row = DKRow(
                    leading: DKIconTile(symbol: call.status == .missed ? "phone.down" : "checkmark", tint: call.status.tint, background: call.status.background),
                    title: "\(call.time) \(call.name) — \(call.service)",
                    subtitle: call.dateLabel,
                    trailingView: DKBadge(call.status.title, color: call.status.tint, background: call.status.background)
                )
                row.onTap = { [weak self] in
                    guard let self = self else { return }
                    let record = self.store.upsertRealCall(call)
                    self.navigationController?.pushViewController(ReceptionistSummaryViewController(callId: record.id), animated: true)
                }
                views.append(DKCard([row], padding: 12))
            }
        }

        let live = DKButton(title: DK.tr("Połączenie na żywo", "Live call"), symbol: "waveform")
        live.onTap = { [weak self] in
            guard let self = self else { return }
            var base = self.store.scenarios.randomElement() ?? self.store.scenarios[0]
            let customGreet = ReceptionistPrefs.greeting.trimmingCharacters(in: .whitespacesAndNewlines)
            if !customGreet.isEmpty, !base.script.isEmpty {
                var customScript = base.script
                customScript[0] = (customGreet, 99)
                base = ReceptionistScenario(
                    key: base.key, name: base.name, phone: base.phone,
                    service: ReceptionistPrefs.services.first?.name ?? base.service,
                    term: base.term, address: base.address, highPriority: base.highPriority, script: customScript
                )
            }
            self.navigationController?.pushViewController(ReceptionistLiveCallViewController(scenario: base), animated: true)
        }
        let simulate = DKButton(title: DK.tr("Symuluj połączenie", "Simulate a call"), symbol: "phone.arrow.down.left", style: .soft(tint: DK.blue, background: DK.blueSoft))
        simulate.onTap = { [weak self] in
            guard let self = self else { return }
            let call = self.store.simulateCall()
            if self.isLive {
                // Ensure newly simulated call is immediately accessible for testing even when subscribed
                self.navigationController?.pushViewController(ReceptionistSummaryViewController(callId: call.id), animated: true)
            } else {
                self.rebuild()
            }
            self.toast(String(format: DK.tr("Nowe połączenie: %@", "New call: %@"), call.name))
        }
        let settings = DKButton(title: DK.tr("Ustawienia AI Recepcjonistki", "AI Receptionist settings"), symbol: "slider.horizontal.3", style: .outline)
        settings.onTap = { [weak self] in
            self?.navigationController?.pushViewController(ReceptionistSettingsViewController(), animated: true)
        }
        let plan = DKButton(title: DK.tr("Pakiet i płatność", "Plan & billing"), symbol: "creditcard", style: .soft(tint: DK.blue, background: DK.blueSoft))
        plan.onTap = { [weak self] in
            self?.navigationController?.pushViewController(ReceptionistPlansViewController(), animated: true)
        }
        if isLive || loadFailed {
            // Paid/live (or offline): no demo simulation buttons.
            views.append(contentsOf: [DK.spacer(height: 4), plan, settings])
        } else {
            views.append(contentsOf: [DK.spacer(height: 4), plan, live, simulate, settings])
        }
        return views
    }

    @objc private func openHelp() {
        navigationController?.pushViewController(ReceptionistHelpViewController(), animated: true)
    }
}

// MARK: - Settings

final class ReceptionistSettingsViewController: DKScreenViewController {

    private let store = ReceptionistDemoStore.shared
    private let greetingView = DKTextView(text: ReceptionistPrefs.greeting, height: 96)
    private let forwardField = DKTextField(placeholder: "+55 11 99999-0000", text: ReceptionistPrefs.forwardPhone, keyboard: .phonePad)
    private let businessPhoneField = DKTextField(placeholder: "+55 11 3000-0000", text: "", keyboard: .phonePad)
    private var daySchedule: [ReceptionistDaySchedule] = ReceptionistPrefs.daySchedule
    private lazy var hoursButton: DKButton = {
        let btn = DKButton(title: workingHoursSummary(), symbol: "clock", style: .soft(tint: DK.ink, background: DK.soft), height: 48, fontSize: 13)
        btn.onTap = { [weak self] in self?.showWorkingHoursPicker() }
        return btn
    }()
    private var remoteConfig: ReceptionistAPI.ReceptionistConfig?
    private var activeUsage: ReceptionistAPI.Usage?
    private var greetingStyle = "company"
    private var voicePreviewPlayer: AVAudioPlayer?
    private var isLoadingVoicePreview = false

    private func playGeminiVoicePreview() {
        guard !isLoadingVoicePreview else { return }
        isLoadingVoicePreview = true
        rebuild()
        let selectedVoice = ReceptionistPrefs.voiceName
        let lang = ReceptionistPrefs.primaryVoiceBcp47
        let text = greetingView.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? ReceptionistPrefs.standardGreeting
            : greetingView.text.trimmingCharacters(in: .whitespacesAndNewlines)

        Task { [weak self] in
            defer {
                Task { @MainActor [weak self] in
                    self?.isLoadingVoicePreview = false
                    self?.rebuild()
                }
            }
            guard let self else { return }
            do {
                let wavData = try await ReceptionistAPI.shared.fetchVoicePreview(
                    voiceName: selectedVoice,
                    language: lang,
                    text: text
                )
                await MainActor.run {
                    let session = AVAudioSession.sharedInstance()
                    try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
                    try? session.setActive(true)
                    self.voicePreviewPlayer?.stop()
                    self.voicePreviewPlayer = try? AVAudioPlayer(data: wavData)
                    self.voicePreviewPlayer?.play()
                }
            } catch {
                await MainActor.run {
                    self.showNotice(
                        DK.tr("Podgląd głosu Gemini", "Gemini voice preview"),
                        DK.tr("Nie udało się pobrać próbki głosu z backendu. Sprawdź połączenie lub wdrożenie backendu.",
                              "Could not fetch Gemini voice preview from backend. Check your connection or backend deployment.")
                    )
                }
            }
        }
    }
    private var workHoursSummary: String {
        ReceptionistPrefs.formatScheduleSummary(daySchedule)
    }
    private func workingHoursSummary() -> String {
        workHoursSummary
    }

    private func showWorkingHoursPicker() {
        let vc = ReceptionistWorkingHoursViewController(schedule: daySchedule)
        vc.onSave = { [weak self] updatedSchedule in
            guard let self else { return }
            self.daySchedule = updatedSchedule
            ReceptionistPrefs.daySchedule = updatedSchedule
            self.hoursButton.set(title: self.workingHoursSummary(), symbol: "clock")
        }
        vc.modalPresentationStyle = .overFullScreen
        vc.modalTransitionStyle = .crossDissolve
        present(vc, animated: true)
    }
    private var ringDelay = ReceptionistPrefs.ringDelaySeconds
    private var visitDuration = ReceptionistPrefs.visitDurationMinutes
    private var autoCalendar = ReceptionistPrefs.autoCalendarEnabled
    private var smsConfirmation = ReceptionistPrefs.smsConfirmationEnabled
    private var draft = ReceptionistPrefs.loadSettingsStruct()
    private lazy var forwardingButton: UIView = {
        let btn = DKButton(title: DK.tr("Włącz przekierowanie", "Enable forwarding"), symbol: "phone.arrow.right", style: .primary)
        btn.onTap = { [weak self] in self?.enableForwarding() }
        return btn
    }()

    init() {
        super.init(nibName: nil, bundle: nil)
        title = DK.tr("Ustawienia Recepcjonistki", "Receptionist settings")
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        let save = DKButton(title: DK.tr("Zapisz ustawienia", "Save settings"), symbol: "checkmark")
        save.onTap = { [weak self] in self?.save() }
        setPinnedBottom(save)
        NotificationCenter.default.addObserver(self, selector: #selector(handleExternalCallback(_:)), name: Notification.Name("ReceptionistExternalCallback"), object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleLanguageChanged), name: ServiceAppI18n.languageDidChangeNotification, object: nil)
        loadFromBackend()
    }

    @objc private func handleLanguageChanged() {
        title = DK.tr("Ustawienia Recepcjonistki", "Receptionist settings")
        hoursButton.set(title: workingHoursSummary(), symbol: "clock")
        rebuild()
    }

    @objc private func handleExternalCallback(_ note: Notification) {
        if let url = note.object as? URL, url.host?.lowercased() == "calendar-connected" {
            draft.google = true
            ReceptionistPrefs.googleCalendarEnabled = true
            rebuild()
            toast("Google Calendar ✅")
        } else {
            loadFromBackend()
        }
    }

    override func buildContent() -> [UIView] {
        let delays = ReceptionistPrefs.ringDelays
        let delayTabs = DKPillTabs(titles: delays.map { $0 == 1 ? DK.tr("od razu", "at once") : "\($0) s" }, selectedIndex: delays.firstIndex(of: ringDelay) ?? 1)
        delayTabs.onChange = { [weak self] in
            guard let self else { return }
            self.ringDelay = delays[$0]
            self.rebuild()
        }
        let durations = ReceptionistPrefs.visitDurations
        let durationTabs = DKPillTabs(titles: durations.map { "\($0) min" }, selectedIndex: durations.firstIndex(of: visitDuration) ?? 2)
        durationTabs.onChange = { [weak self] in self?.visitDuration = durations[$0] }

        func toggle(_ title: String, _ subtitle: String?, _ isOn: Bool, _ onChange: @escaping (Bool) -> Void) -> UIView {
            let row = DKSwitchRow(title: title, subtitle: subtitle, isOn: isOn)
            row.onChange = onChange
            return row
        }

        let isFwdDone = ReceptionistPrefs.forwardingConfigured
        let isFwdPending = ReceptionistPrefs.forwardingAcknowledged && !isFwdDone
        let fwdStatusBadge = DKBadge(
            isFwdDone ? DK.tr("Aktywne ✓", "Active ✓") : (isFwdPending ? DK.tr("TEST POŁĄCZENIA", "TEST CALL") : DK.tr("WYMAGANE", "REQUIRED")),
            color: isFwdDone ? DK.green : DK.amber,
            background: isFwdDone ? DK.greenSoft : DK.amberSoft
        )
        let answering = DKCard([
            DK.label(DK.tr("Odbieranie połączeń", "Answering calls"), size: 16, weight: .bold),
            DK.field(DK.tr("Powitanie", "Greeting"), greetingView),
            DK.label(DK.tr("Wpisz, jak recepcjonistka ma witać dzwoniących, np. „Dzień dobry, dziękuję za telefon do [nazwa Twojej firmy]. W czym mogę pomóc?”. Zostaw puste, aby użyć standardowego powitania bez nazwy firmy.",
                           "Write how the receptionist should greet callers, e.g. “Hello, thank you for calling [your company]. How can I help you?”. Leave empty for a standard greeting with no company name."),
                     size: 12, color: DK.muted),
            DK.field(DK.tr("Numer firmowy, z którego przekierowujesz połączenia", "Your existing business phone number (the number customers call)"), businessPhoneField),
            DK.label(DK.tr("To Twój obecny numer telefonu w formacie międzynarodowym z numerem kraju. Nie zmieniamy go ani nie przypisujemy nowego numeru. Operator przekierowuje połączenie do wspólnego numeru AI.", "Enter your existing public business number in international format, including country code. It stays yours; your carrier forwards calls to the shared AI Agent number."), size: 12, color: DK.muted),
            DK.field(DK.tr("Numer do przekierowania", "Forwarding number (Required)"), forwardField),
            DK.field(DK.tr("AI odbiera po", "AI answers after"), delayTabs)
        ], spacing: 12)

        let calendar = DKCard([
            DK.label(DK.tr("Godziny i kalendarz", "Hours and calendar"), size: 16, weight: .bold),
            DK.field(DK.tr("Godziny pracy", "Working hours"), hoursButton),
            DK.field(DK.tr("Czas trwania wizyty", "Visit duration"), durationTabs),
            toggle(DK.tr("Automatyczna rezerwacja w kalendarzu", "Automatic calendar booking"), nil, autoCalendar) { [weak self] isOn in
                guard let self else { return }
                if !isOn {
                    self.autoCalendar = false
                    ReceptionistPrefs.autoCalendarEnabled = false
                    if ReceptionistPrefs.mode == .calendar {
                        ReceptionistPrefs.mode = .auto
                    }
                    return
                }
                // Paid gate: Auto Calendar requires an active paid subscription.
                Task { [weak self] in
                    guard let self else { return }
                    let usage = try? await ReceptionistAPI.shared.usage()
                    await MainActor.run {
                        if usage?.allowed == true && usage?.plan != nil && usage?.plan != "free" {
                            self.autoCalendar = true
                            ReceptionistPrefs.autoCalendarEnabled = true
                            ReceptionistPrefs.mode = .calendar
                        } else {
                            self.autoCalendar = false
                            ReceptionistPrefs.autoCalendarEnabled = false
                            self.rebuild()
                            self.toast(DK.tr("Wymagana płatna subskrypcja Recepcjonistki AI", "A paid AI Receptionist subscription is required"))
                            self.navigationController?.pushViewController(ReceptionistPlansViewController(), animated: true)
                        }
                    }
                }
            },
            toggle("Google Calendar", DK.tr("Połącz konto Google", "Connect Google account"), draft.google) { [weak self] isOn in
                guard let self else { return }
                self.draft.google = isOn
                ReceptionistPrefs.googleCalendarEnabled = isOn
                if isOn { self.connectGoogleCalendar() }
            },
            toggle("Outlook", DK.tr("Synchronizuj z kalendarzem iPhone / Outlook", "Sync with iPhone / Outlook Calendar"), draft.outlook) { [weak self] isOn in
                self?.toggleOutlookCalendar(isOn)
            }
        ], spacing: 12)

        let forwardingSubtitle = ringDelay == 1
            ? DK.tr("Wymagane: wszystkie połączenia przychodzące muszą trafiać do Recepcjonistki AI.",
                    "Required: incoming calls must be forwarded to your AI Receptionist.")
            : String(format: DK.tr("Wymagane: nieodebrane połączenia po %d s trafią do Recepcjonistki AI.",
                                   "Required: unanswered calls after %d s are forwarded to your AI Receptionist."), ringDelay)
        let fwdBtnTitle = isFwdDone
            ? DK.tr("Zmień przekierowanie połączeń", "Reconfigure call forwarding")
            : DK.tr("Skonfiguruj krok po kroku →", "Set up step by step →")
        let fwdBtn = DKButton(title: fwdBtnTitle, symbol: "phone.arrow.right", style: .primary)
        fwdBtn.onTap = { [weak self] in self?.enableForwarding() }
        let forwarding = DKCard([
            DK.hstack([
                DK.label(DK.tr("Przekierowanie połączeń", "Call forwarding"), size: 16, weight: .bold),
                DK.spacer(),
                fwdStatusBadge
            ], spacing: 8),
            DK.label(forwardingSubtitle, size: 12, color: DK.muted),
            fwdBtn
        ], spacing: 12)
        if !isFwdDone {
            forwarding.layer.borderColor = DK.amber.withAlphaComponent(0.45).cgColor
        }

        // Subscription management (shows Cancel only when active, otherwise Choose a plan)
        let hasActiveSub = (activeUsage?.allowed == true) && (activeUsage?.plan != nil) && (activeUsage?.plan != "free")
        let subActionButton: DKButton
        if hasActiveSub, activeUsage?.cancel_at_period_end != true {
            subActionButton = DKButton(title: DK.tr("Anuluj subskrypcję", "Cancel subscription"), symbol: "xmark.circle", style: .danger, height: 44, fontSize: 13)
            subActionButton.onTap = { [weak self] in self?.confirmCancelSubscription() }
        } else {
            subActionButton = DKButton(title: DK.tr("Pakiet i płatność", "Choose a plan"), symbol: "creditcard", style: .soft(tint: DK.blue, background: DK.blueSoft), height: 44, fontSize: 13)
            subActionButton.onTap = { [weak self] in
                self?.navigationController?.pushViewController(ReceptionistPlansViewController(), animated: true)
            }
        }
        let subInfoText: String = {
            if let plan = activeUsage?.plan, hasActiveSub {
                let left = activeUsage?.minutes_left ?? 0
                if activeUsage?.cancel_at_period_end == true {
                    return DK.trf("Pakiet %1$@ (%2$@ min pozostało) jest anulowany — działa do końca opłaconego okresu.",
                                  "Plan %1$@ (%2$@ min remaining) is cancelled — active until the end of the paid period.",
                                  plan.capitalized, "\(left)")
                }
                return DK.trf("Aktywny pakiet: %1$@ (%2$@ min pozostało). Anulowanie zatrzymuje kolejne płatności.",
                              "Active plan: %1$@ (%2$@ min remaining). Cancelling stops future renewals.",
                              plan.capitalized, "\(left)")
            }
            return DK.tr("Abonament odnawia się co miesiąc. Wybierz pakiet, aby aktywować numer Recepcjonistki.",
                         "The subscription renews monthly. Choose a plan to activate your Receptionist line.")
        }()
        let subscription = DKCard([
            DK.label(DK.tr("Subskrypcja", "Subscription"), size: 16, weight: .bold),
            DK.label(subInfoText, size: 12, color: DK.muted),
            subActionButton
        ], spacing: 12)

        // Eight Receptionist languages in two rows of four, same chip style
        // as before. Switching a language on also makes it the primary
        // (voice + demo playback) language.
        func languageChipRow(_ range: Range<Int>) -> UIView {
            DK.hstack(range.map { index -> UIView in
                let name = ReceptionistDemoStore.languages[index]
                let isOn = draft.languages.contains(index)
                let chip = DKButton(title: name, style: isOn ? .primary : .outline, height: 36, fontSize: 11)
                chip.onTap = { [weak self] in
                    guard let self = self else { return }
                    if isOn, self.draft.languages.count > 1 {
                        self.draft.languages.remove(index)
                    } else {
                        self.draft.languages.insert(index)
                        ReceptionistPrefs.explicitPrimaryLanguageCode = ReceptionistPrefs.languageCodes[index]
                    }
                    ReceptionistPrefs.selectedLanguages = self.draft.languages
                    self.rebuild()
                }
                return chip
            }, spacing: 6, distribution: .fillEqually)
        }
        let languageChips = DK.vstack([
            languageChipRow(0..<4),
            languageChipRow(4..<ReceptionistDemoStore.languages.count)
        ], spacing: 6)

        let notifLangRow = DKRow(
            leading: DKIconTile(symbol: "globe", tint: DK.blue, background: DK.blueSoft, size: 36),
            title: ServiceAppI18n.tr("notif_lang_section"),
            subtitle: ServiceAppI18n.currentLanguage.nativeName,
            trailingView: DK.icon("chevron.right", size: 13, color: DK.chevron)
        )
        notifLangRow.onTap = { [weak self] in
            let vc = AppLanguageSettingsViewController()
            self?.navigationController?.pushViewController(vc, animated: true)
        }

        let notifications = DKCard([
            DK.label(DK.tr("Języki i powiadomienia", "Languages and notifications"), size: 16, weight: .bold),
            languageChips,
            DK.separator(),
            notifLangRow,
            DK.separator(),
            toggle(DK.tr("Potwierdzenie SMS dla klienta", "SMS confirmation for the client"), nil, smsConfirmation) { [weak self] isOn in
                self?.smsConfirmation = isOn
                ReceptionistPrefs.smsConfirmationEnabled = isOn
            },
            toggle(DK.tr("Aktywuj obsługę WhatsApp", "Enable WhatsApp for your business"),
                   DK.tr("To ustawienie nie zastępuje indywidualnej zgody klienta. Wiadomości można wysyłać wyłącznie do odbiorców, którzy osobno wyrazili zgodę.",
                         "This setting does not replace each customer's own opt-in. Messages may only be sent to recipients who separately consented."),
                   draft.whatsappConsentGiven) { [weak self] isOn in
                guard let self else { return }
                self.draft.whatsappConsentGiven = isOn
                ReceptionistPrefs.whatsappConsentGiven = isOn
                if !isOn {
                    self.draft.whatsapp = false
                    ReceptionistPrefs.whatsappSummariesEnabled = false
                }
                self.rebuild()
            },
            toggle("WhatsApp", DK.tr("Podsumowania połączeń", "Call summaries"), draft.whatsapp && draft.whatsappConsentGiven) { [weak self] isOn in
                guard let self else { return }
                guard !isOn || self.draft.whatsappConsentGiven else {
                    self.showNotice(DK.tr("Wymagana zgoda", "Consent required"),
                                    DK.tr("Najpierw wyraź zgodę na wiadomości WhatsApp.", "Please provide WhatsApp message consent first."))
                    self.rebuild()
                    return
                }
                self.draft.whatsapp = isOn
                ReceptionistPrefs.whatsappSummariesEnabled = isOn
            },
            toggle(DK.tr("Powiadomienia push", "Push notifications"), nil, draft.push) { [weak self] isOn in
                self?.togglePushNotifications(isOn)
            }
        ], spacing: 12)

        let currency = ReceptionistPrefs.currencySymbol
        var serviceViews: [UIView] = [DK.label(DK.tr("Usługi i ceny", "Services and prices"), size: 16, weight: .bold)]
        for service in draft.services {
            let remove = receptionistIconButton("trash", label: DK.tr("Usuń usługę", "Remove service"), style: .danger, size: 34) { [weak self] in
                guard let self else { return }
                self.draft.services.removeAll { $0.id == service.id }
                ReceptionistPrefs.services = self.draft.services
                self.rebuild()
            }
            let row = DKRow(title: service.name, trailing: "\(currency) \(service.price)", trailingView: remove, minHeight: 44)
            row.onTap = { [weak self] in self?.editService(service) }
            serviceViews.append(row)
        }
        let add = DKButton(title: DK.tr("Dodaj usługę", "Add service"), symbol: "plus", style: .soft(tint: DK.blue, background: DK.blueSoft), height: 42, fontSize: 12)
        add.onTap = { [weak self] in self?.editService(nil) }
        serviceViews.append(add)

        let voiceRow1 = DK.hstack(ReceptionistPrefs.curatedVoices.prefix(4).map { voice -> UIView in
            let isSelected = ReceptionistPrefs.voiceName == voice.id
            let chip = DKButton(title: voice.label, style: isSelected ? .primary : .outline, height: 36, fontSize: 11)
            chip.onTap = { [weak self] in
                ReceptionistPrefs.voiceName = voice.id
                self?.syncConfigToBackend()
                self?.rebuild()
            }
            return chip
        }, spacing: 6, distribution: .fillEqually)

        let voiceRow2 = DK.hstack(ReceptionistPrefs.curatedVoices.dropFirst(4).map { voice -> UIView in
            let isSelected = ReceptionistPrefs.voiceName == voice.id
            let chip = DKButton(title: voice.label, style: isSelected ? .primary : .outline, height: 36, fontSize: 11)
            chip.onTap = { [weak self] in
                ReceptionistPrefs.voiceName = voice.id
                self?.syncConfigToBackend()
                self?.rebuild()
            }
            return chip
        }, spacing: 6, distribution: .fillEqually)

        let previewVoiceBtn = DKButton(
            title: isLoadingVoicePreview
                ? DK.tr("Generowanie głosu Gemini...", "Generating Gemini voice...")
                : DK.tr("Odsłuchaj naturalny głos Gemini", "Preview natural Gemini voice"),
            symbol: isLoadingVoicePreview ? "hourglass" : "speaker.wave.2.fill",
            style: .soft(tint: DK.blue, background: DK.blueSoft),
            height: 44,
            fontSize: 12
        )
        previewVoiceBtn.onTap = { [weak self] in self?.playGeminiVoicePreview() }

        let geminiVoiceCard = DKCard([
            DK.label(DK.tr("Naturalny głos (Gemini 4 Live)", "Natural voice (Gemini 4 Live)"), size: 16, weight: .bold),
            DK.label(DK.tr("Wybierz ludzki głos Recepcjonistki używany w połączeniach Twilio i testach na żywo.",
                           "Choose the human-like Receptionist voice used for Twilio calls and live tests."), size: 12, color: DK.muted),
            voiceRow1,
            voiceRow2,
            previewVoiceBtn
        ], spacing: 10)

        return [answering, geminiVoiceCard, calendar, forwarding, subscription, notifications, DKCard(serviceViews, spacing: 8)]
    }

    private func toggleOutlookCalendar(_ enable: Bool) {
        guard enable else {
            draft.outlook = false
            ReceptionistPrefs.outlookCalendarEnabled = false
            return
        }
        Task { [weak self] in
            let granted = await ReceptionistCalendarSync.requestAccess()
            await MainActor.run {
                guard let self else { return }
                self.draft.outlook = granted
                ReceptionistPrefs.outlookCalendarEnabled = granted
                self.rebuild()
                if granted {
                    self.toast("Outlook / iOS Calendar ✅")
                    Task {
                        if let bookings = try? await ReceptionistAPI.shared.listBookings() {
                            ReceptionistCalendarSync.syncBookings(bookings, defaultDurationMinutes: self.visitDuration)
                        }
                    }
                } else {
                    self.promptOpenSystemSettings(
                        title: DK.tr("Brak dostępu do Kalendarza", "Calendar access disabled"),
                        message: DK.tr("Włącz dostęp do Kalendarza w Ustawieniach iPhone'a, aby synchronizować wizyty z Outlook / iCloud.",
                                       "Enable Calendar access in iPhone Settings to sync appointments with Outlook / iCloud.")
                    )
                }
            }
        }
    }

    private func togglePushNotifications(_ enable: Bool) {
        guard enable else {
            draft.push = false
            ReceptionistPrefs.pushNotificationsEnabled = false
            return
        }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { [weak self] granted, _ in
            DispatchQueue.main.async {
                guard let self else { return }
                self.draft.push = granted
                ReceptionistPrefs.pushNotificationsEnabled = granted
                self.rebuild()
                if granted {
                    UIApplication.shared.registerForRemoteNotifications()
                    ServiceAppNotificationManager.shared.syncPushTokenWithBackendIfLoggedIn()
                    self.toast(DK.tr("Powiadomienia włączone ✅", "Notifications enabled ✅"))
                } else {
                    self.promptOpenSystemSettings(
                        title: DK.tr("Powiadomienia wyłączone", "Notifications disabled"),
                        message: DK.tr("Włącz powiadomienia w Ustawieniach iPhone'a, aby otrzymywać alerty po rozmowach.",
                                       "Enable notifications in iPhone Settings to receive call summary alerts.")
                    )
                }
            }
        }
    }

    private func promptOpenSystemSettings(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: ServiceAppI18n.tr("app_settings_title"), style: .default) { _ in
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        })
        alert.addAction(UIAlertAction(title: DK.tr("Anuluj", "Cancel"), style: .cancel))
        present(alert, animated: true)
    }

    private func editService(_ service: ReceptionistService?) {
        let currency = ReceptionistPrefs.currencySymbol
        let alert = UIAlertController(title: service == nil ? DK.tr("Nowa usługa", "New service") : DK.tr("Edytuj usługę", "Edit service"), message: nil, preferredStyle: .alert)
        alert.addTextField { $0.placeholder = DK.tr("Nazwa", "Name"); $0.text = service?.name }
        alert.addTextField { $0.placeholder = "\(DK.tr("Cena", "Price")) (\(currency))"; $0.keyboardType = .numberPad; $0.text = service.map { "\($0.price)" } }
        alert.addAction(UIAlertAction(title: DK.tr("Anuluj", "Cancel"), style: .cancel))
        alert.addAction(UIAlertAction(title: DK.tr("Zapisz", "Save"), style: .default) { [weak self, weak alert] _ in
            guard let self = self else { return }
            let name = (alert?.textFields?.first?.text ?? "").trimmingCharacters(in: .whitespaces)
            guard !name.isEmpty, let price = Int(alert?.textFields?.last?.text ?? ""), price >= 0 else {
                self.toast(DK.tr("Podaj nazwę i cenę", "Enter a name and a price"))
                return
            }
            if let service = service, let index = self.draft.services.firstIndex(where: { $0.id == service.id }) {
                self.draft.services[index].name = name
                self.draft.services[index].price = price
            } else {
                self.draft.services.append(ReceptionistService(id: "srv-\(UUID().uuidString)", name: name, price: price))
            }
            ReceptionistPrefs.services = self.draft.services
            self.rebuild()
        })
        present(alert, animated: true)
    }

    private func save() {
        let greeting = greetingView.text.trimmingCharacters(in: .whitespacesAndNewlines)
        ReceptionistPrefs.daySchedule = daySchedule
        let hours = workHoursSummary
        ReceptionistPrefs.greeting = greeting
        if !hours.isEmpty { ReceptionistPrefs.workHours = hours }
        ReceptionistPrefs.forwardPhone = (forwardField.text ?? "").trimmingCharacters(in: .whitespaces)
        ReceptionistPrefs.ringDelaySeconds = ringDelay
        ReceptionistPrefs.visitDurationMinutes = visitDuration
        ReceptionistPrefs.autoCalendarEnabled = autoCalendar
        ReceptionistPrefs.smsConfirmationEnabled = smsConfirmation
        store.settings = draft

        // Always persist & push config to backend so user edits are never lost
        syncToBackend()

        // Required check: if AI mode is enabled and call forwarding has not been configured yet, guide the user step by step
        if ReceptionistPrefs.mode != .manual && !ReceptionistPrefs.forwardingConfigured {
            let alert = UIAlertController(
                title: "⚠️ " + DK.tr("Wymagane przekierowanie połączeń", "Call forwarding required"),
                message: DK.tr("Ustawienia zapisane. Aby rozmowy przychodzące trafiały do Recepcjonistki AI, skonfiguruj teraz przekierowanie połączeń krok po kroku.",
                               "Settings saved. Incoming calls must be forwarded to your AI Receptionist — let's complete this now in 2 quick steps."),
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: DK.tr("Skonfiguruj krok po kroku →", "Set up step by step →"), style: .default) { [weak self] _ in
                self?.enableForwarding()
            })
            alert.addAction(UIAlertAction(title: DK.tr("Później", "Later"), style: .cancel) { [weak self] _ in
                self?.navigationController?.popViewController(animated: true)
            })
            present(alert, animated: true)
            return
        }

        Task { [weak self] in
            guard let self else { return }
            let usage = try? await ReceptionistAPI.shared.usage()
            await MainActor.run {
                if usage?.allowed == true {
                    self.navigationController?.popViewController(animated: true)
                    if let host = self.navigationController?.topViewController {
                        DKToast.show(DK.tr("Ustawienia zapisane", "Settings saved"), in: host)
                    }
                } else {
                    self.showSavedWithOptionalPlanPrompt()
                }
            }
        }
    }

    private func showSavedWithOptionalPlanPrompt() {
        let alert = UIAlertController(
            title: "✅ " + DK.tr("Ustawienia zapisane", "Settings saved"),
            message: DK.tr("Twoje ustawienia zostały zapisane. Wykup pakiet miesięczny, gdy zechcesz aktywować odbieranie połączeń na żywo.",
                           "Your settings have been saved. Activate a monthly plan whenever you're ready for Sofia to answer live calls."),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: DK.tr("Pakiet i płatność", "View plans"), style: .default) { [weak self] _ in
            self?.navigationController?.pushViewController(ReceptionistPlansViewController(), animated: true)
        })
        alert.addAction(UIAlertAction(title: "OK", style: .cancel) { [weak self] _ in
            self?.navigationController?.popViewController(animated: true)
        })
        present(alert, animated: true)
    }

    private func confirmCancelSubscription() {
        let alert = UIAlertController(
            title: DK.tr("Anulować subskrypcję?", "Cancel subscription?"),
            message: DK.tr("Recepcjonistka przestanie odbierać połączenia po zakończeniu opłaconego okresu.",
                           "The Receptionist will stop answering calls after the paid period ends."),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: DK.tr("Tak, anuluj", "Yes, cancel"), style: .destructive) { [weak self] _ in
            Task { [weak self] in
                let ok = (try? await ReceptionistAPI.shared.cancelSubscription()) ?? false
                await MainActor.run {
                    self?.toast(ok ? DK.tr("Subskrypcja anulowana (koniec okresu)", "Subscription cancelled (end of period)")
                                   : DK.tr("Nie udało się anulować", "Could not cancel"))
                    if ok { self?.loadFromBackend() }
                }
            }
        })
        alert.addAction(UIAlertAction(title: DK.tr("Nie", "No"), style: .cancel))
        present(alert, animated: true)
    }

    /// Shows a simple notice alert (e.g. voice preview errors).
    private func showNotice(_ title: String, _ message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    /// Syncs the current config (including selected voice) to the backend.
    private func syncConfigToBackend() {
        syncToBackend()
    }

    /// Pushes all Receptionist settings to the backend when the tenant is linked.
    private func syncToBackend() {
        guard ReceptionistAPI.shared.isLinked else { return }
        var cfg = ReceptionistPrefs.buildBackendConfig(base: remoteConfig, greetingStyle: greetingStyle)
        let businessPhone = (businessPhoneField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        cfg.businessPhoneNumber = businessPhone.isEmpty ? nil : businessPhone
        Task {
            try? await ReceptionistAPI.shared.saveConfig(cfg)
        }
    }

    /// Loads the receptionist config & subscription status from the backend and pre-fills the form.
    private func loadFromBackend() {
        guard ReceptionistAPI.shared.isLinked else { return }
        Task { [weak self] in
            guard let self else { return }
            async let cfgTask = try? ReceptionistAPI.shared.getConfig()
            async let usageTask = try? ReceptionistAPI.shared.usage()
            let (cfg, usage) = await (cfgTask, usageTask)
            await MainActor.run {
                self.activeUsage = usage
                if let cfg {
                    self.remoteConfig = cfg
                    self.greetingStyle = cfg.greetingStyle
                    ReceptionistPrefs.applyRemoteConfig(cfg)
                    self.greetingView.text = ReceptionistPrefs.greeting
                    self.forwardField.text = ReceptionistPrefs.forwardPhone
                    self.businessPhoneField.text = cfg.businessPhoneNumber ?? ""
                    self.ringDelay = ReceptionistPrefs.ringDelaySeconds
                    self.visitDuration = ReceptionistPrefs.visitDurationMinutes
                    self.autoCalendar = ReceptionistPrefs.autoCalendarEnabled
                    self.smsConfirmation = ReceptionistPrefs.smsConfirmationEnabled
                    self.draft = ReceptionistPrefs.loadSettingsStruct()
                    self.hoursButton.set(title: ReceptionistPrefs.workHours, symbol: "clock")
                }
                self.rebuild()
            }
        }
    }

    private func connectGoogleCalendar() {
        guard ReceptionistAPI.shared.isLinked else {
            draft.google = false
            ReceptionistPrefs.googleCalendarEnabled = false
            rebuild()
            toast(DK.tr("Najpierw połącz konto z usługą Recepcjonistki", "Link your Receptionist account first"))
            return
        }
        Task { [weak self] in
            guard let self else { return }
            do {
                let authURL = try await ReceptionistAPI.shared.googleCalendarAuthURL()
                await MainActor.run { UIApplication.shared.open(authURL) }
            } catch {
                await MainActor.run {
                    self.draft.google = false
                    ReceptionistPrefs.googleCalendarEnabled = false
                    self.rebuild()
                    self.toast(DK.tr("Nie udało się połączyć z Google Calendar — sprawdź konfigurację serwera",
                                     "Could not open Google Calendar OAuth — check server credentials"))
                }
            }
        }
    }

    private func enableForwarding() {
        let enteredNumber = (forwardField.text ?? "").trimmingCharacters(in: .whitespaces)
        if !enteredNumber.isEmpty {
            ReceptionistPrefs.forwardPhone = enteredNumber
        }
        Task { [weak self] in
            guard let self else { return }
            if let payload = try? await ReceptionistAPI.shared.forwardingInfo() {
                let info = self.buildForwardingInfo(number: payload.forwarding_number)
                await MainActor.run { self.showForwardingWizard(info: info) }
                return
            }
            await MainActor.run {
                let alert = UIAlertController(
                    title: DK.tr("Brak numeru recepcjonistki", "Receptionist number unavailable"),
                    message: DK.tr("Serwer nie zwrócił numeru AI Recepcjonistki. Sprawdź połączenie i spróbuj ponownie. Nie używamy numeru telefonu firmy jako numeru docelowego.",
                                   "The server did not provide the AI Receptionist number. Check your connection and try again. Your business phone will not be substituted as the destination."),
                    preferredStyle: .alert
                )
                alert.addAction(UIAlertAction(title: "OK", style: .default))
                self.present(alert, animated: true)
            }
        }
    }

    private func buildForwardingInfo(number: String) -> ForwardingInfo {
        let clean = number.filter { $0.isNumber || $0 == "+" }
        let codeNoAnswer = clean.isEmpty ? "" : (ringDelay == 1 ? "*21*\(clean)#" : "*61*\(clean)**\(ringDelay)#")
        let disable = ringDelay == 1 ? "##21#" : "##61#"
        return ForwardingInfo(number: clean, code: codeNoAnswer, codeAlways: clean.isEmpty ? "" : "*21*\(clean)#", disableCode: disable)
    }

    struct ForwardingInfo {
        let number: String
        let code: String
        let codeAlways: String
        let disableCode: String
    }

    private func showForwardingWizard(info: ForwardingInfo) {
        let vc = ReceptionistForwardingViewController(info: info)
        navigationController?.pushViewController(vc, animated: true)
    }
}

// MARK: - Ultra-Simple Step-by-Step Call Forwarding Wizard

/// Guided step-by-step call forwarding setup with inline number fallback, 1-tap copy & dial, and auto-verification.
final class ReceptionistForwardingViewController: DKScreenViewController {

    private static let defaultReceptionistNumber = ""

    private var targetNumber: String
    private var forwardAllImmediately: Bool
    private lazy var numberField: DKTextField = {
        let tf = DKTextField(placeholder: "+55 11 4210-8900", text: targetNumber, keyboard: .phonePad)
        // The destination is assigned by the backend. Do not let this field
        // overwrite the customer's own business phone (Config.TransferNumber).
        tf.isEnabled = false
        return tf
    }()
    private let codeDisplayLabel = DK.label("", size: 17, weight: .bold, color: DK.blue, lines: 1, alignment: .center)
    private var verifyTimer: Timer?
    private var verifySince = Date()
    private var verified = ReceptionistPrefs.forwardingConfigured

    convenience init() {
        let rawSaved = ReceptionistAPI.shared.forwardingNumber ?? ""
        let savedClean = rawSaved.filter { $0.isNumber || $0 == "+" }
        let clean = savedClean.count >= 6 ? savedClean : ""
        let delay = ReceptionistPrefs.ringDelaySeconds
        let info = ReceptionistSettingsViewController.ForwardingInfo(
            number: clean,
            code: delay == 1 ? "*21*\(clean)#" : "*61*\(clean)**\(delay)#",
            codeAlways: "*21*\(clean)#",
            disableCode: delay == 1 ? "##21#" : "##61#"
        )
        self.init(info: info)
    }

    init(info: ReceptionistSettingsViewController.ForwardingInfo) {
        let clean = info.number.filter { $0.isNumber || $0 == "+" }
        self.targetNumber = clean.count >= 6 ? clean : ""
        self.forwardAllImmediately = (ReceptionistPrefs.ringDelaySeconds == 1)
        super.init(nibName: nil, bundle: nil)
        title = DK.tr("Włącz przekierowanie", "Call forwarding setup")
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        NotificationCenter.default.addObserver(self, selector: #selector(onReturnFromPhoneApp), name: UIApplication.willEnterForegroundNotification, object: nil)
        fetchServerForwardingNumberIfAvailable()
        if !activeDialCode.isEmpty {
            UIPasteboard.general.string = activeDialCode
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        verifyTimer?.invalidate()
    }

    @objc private func onReturnFromPhoneApp() {
        pollVerification(manual: false)
    }

    private func fetchServerForwardingNumberIfAvailable() {
        Task { [weak self] in
            guard let self, let payload = try? await ReceptionistAPI.shared.forwardingInfo() else { return }
            await MainActor.run {
                let clean = payload.forwarding_number.filter { $0.isNumber || $0 == "+" }
                if clean.count >= 6 {
                    self.targetNumber = clean
                    self.numberField.text = clean
                    UIPasteboard.general.string = self.activeDialCode
                    self.rebuild()
                }
            }
        }
    }

    private var activeDialCode: String {
        let rawField = (numberField.text ?? "").filter { $0.isNumber || $0 == "+" }
        let clean = rawField.count >= 6 ? rawField : (targetNumber.count >= 6 ? targetNumber : "")
        guard clean.count >= 6 else { return "" }
        if forwardAllImmediately {
            return "*21*\(clean)#"
        }
        let secs = ReceptionistPrefs.ringDelaySeconds == 1 ? 15 : ReceptionistPrefs.ringDelaySeconds
        return "*61*\(clean)**\(secs)#"
    }

    private var activeCleanNumber: String {
        let rawField = (numberField.text ?? "").filter { $0.isNumber || $0 == "+" }
        return rawField.count >= 6 ? rawField : (targetNumber.count >= 6 ? targetNumber : "")
    }

    private var disableDialCode: String {
        forwardAllImmediately ? "##21#" : "##61#"
    }

    /// Copies `text` to UIPasteboard with haptic feedback, then opens the iOS Phone app (`mobilephone://`).
    /// Note: Apple blocks empty `tel://` and `*`/`#` USSD strings in `tel:`, whereas `mobilephone://` opens Phone.app directly.
    private func copyAndOpenPhoneApp(textToCopy: String, labelForUser: String) {
        view.endEditing(true)
        UIPasteboard.general.string = textToCopy
        let feedback = UINotificationFeedbackGenerator()
        feedback.notificationOccurred(.success)
        startVerification()

        let schemes = ["mobilephone://", "mobilephone://keypad"]
        func tryScheme(_ index: Int) {
            guard index < schemes.count else {
                self.showManualPasteFallbackAlert(copiedValue: textToCopy, titleText: labelForUser)
                return
            }
            guard let url = URL(string: schemes[index]) else {
                tryScheme(index + 1)
                return
            }
            UIApplication.shared.open(url, options: [:]) { [weak self] opened in
                if !opened {
                    tryScheme(index + 1)
                } else {
                    self?.toast(DK.tr("Skopiowano do schowka ✅", "Copied to clipboard ✅"))
                }
            }
        }
        tryScheme(0)
    }

    private func showManualPasteFallbackAlert(copiedValue: String, titleText: String) {
        let alert = UIAlertController(
            title: "✅ " + titleText,
            message: "\(copiedValue)\n\n" + DK.tr(
                "Kod został skopiowany do schowka. Otwórz zieloną ikonę Telefon na iPhonie → Klawiatura (Keypad) → Wklej (Paste) → Zadzwoń.",
                "Copied to clipboard! Open the green Phone app on your iPhone → Keypad → Paste → tap the green Call button."
            ),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    override func buildContent() -> [UIView] {
        var views: [UIView] = []
        let isConfigured = ReceptionistPrefs.forwardingConfigured
        let isPending = ReceptionistPrefs.forwardingAcknowledged && !isConfigured

        // Status Hero Card
        let statusBadge = DKBadge(
            isConfigured ? DK.tr("AKTYWNE ✓", "ACTIVE ✓") : (isPending ? DK.tr("TEST POŁĄCZENIA", "TEST CALL") : DK.tr("WYMAGANE", "REQUIRED")),
            color: isConfigured ? DK.green : DK.amber,
            background: isConfigured ? DK.greenSoft : DK.amberSoft
        )
        views.append(DKCard([
            DK.vstack([
                DK.hstack([DK.spacer(), statusBadge, DK.spacer()]),
                DKIconTile(symbol: "phone.arrow.right", size: 54, gradient: true),
                DK.label(DK.tr("Przekieruj rozmowy do Recepcjonistki AI", "Forward Incoming Calls to AI Receptionist"), size: 17, weight: .bold, alignment: .center),
                DK.label(
                    DK.tr("Wykonaj 2 proste kroki poniżej — zajmie to mniej niż 30 sekund.",
                          "Follow the 2 quick steps below — it takes less than 30 seconds."),
                    size: 13, color: DK.muted, alignment: .center
                )
            ], spacing: 8, alignment: .center)
        ], padding: 18))

        let copyNumberOnlyBtn = DKButton(
            title: DK.tr("Kopiuj sam numer", "Copy number only") + " (\(activeCleanNumber))",
            symbol: "doc.on.doc",
            style: .soft(tint: DK.blue, background: DK.blueSoft),
            height: 40,
            fontSize: 12
        )
        copyNumberOnlyBtn.onTap = { [weak self] in
            guard let self else { return }
            let num = self.activeCleanNumber
            UIPasteboard.general.string = num
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            self.toast(DK.tr("Skopiowano numer ✅", "Phone number copied ✅") + ": \(num)")
        }

        let modeTabs = DKPillTabs(
            titles: [
                DK.tr("Gdy nie odbieram", "When unanswered"),
                DK.tr("Od razu wszystkie", "All calls")
            ],
            selectedIndex: forwardAllImmediately ? 1 : 0
        )
        modeTabs.onChange = { [weak self] idx in
            guard let self else { return }
            self.forwardAllImmediately = (idx == 1)
            UIPasteboard.general.string = self.activeDialCode
            self.rebuild()
        }

        views.append(DKCard([
            DK.field(DK.tr("Numer Recepcjonistki AI (cel przekierowania)", "AI Receptionist number (forwarding target)"), numberField),
            copyNumberOnlyBtn,
            DK.field(DK.tr("Kiedy przekierować", "When to forward"), modeTabs)
        ], spacing: 10))

        // Step 1: One-tap Copy Code & Open Phone Keypad
        codeDisplayLabel.text = activeDialCode
        let codeBox = receptionistBox(codeDisplayLabel, inset: 12, background: DK.blueSoft)

        let copyAndOpenBtn = DKButton(
            title: DK.tr("1. Skopiuj kod i otwórz Telefon", "1. Copy Code & Open Phone"),
            symbol: "phone.fill",
            style: .primary,
            height: 48,
            fontSize: 14
        )
        copyAndOpenBtn.onTap = { [weak self] in
            guard let self else { return }
            let clean = self.activeCleanNumber
            self.targetNumber = clean
            UserDefaults.standard.set(clean, forKey: "serviceapp_receptionist_forwarding_number")
            self.copyAndOpenPhoneApp(
                textToCopy: self.activeDialCode,
                labelForUser: DK.tr("Kod skopiowany do schowka", "Forwarding code copied")
            )
        }

        let copyNumberAndOpenBtn = DKButton(
            title: DK.tr("Kopiuj numer i otwórz Telefon", "Copy Number & Open Phone"),
            symbol: "doc.on.doc.fill",
            style: .outline,
            height: 42,
            fontSize: 12
        )
        copyNumberAndOpenBtn.onTap = { [weak self] in
            guard let self else { return }
            let clean = self.activeCleanNumber
            self.targetNumber = clean
            UserDefaults.standard.set(clean, forKey: "serviceapp_receptionist_forwarding_number")
            self.copyAndOpenPhoneApp(
                textToCopy: clean,
                labelForUser: DK.tr("Numer skopiowany do schowka", "Receptionist number copied")
            )
        }

        views.append(DKCard([
            DK.hstack([
                DKIconTile(initials: "1", size: 30),
                DK.label(DK.tr("Skopiuj kod i otwórz Telefon", "Copy code & open Phone"), size: 15, weight: .bold)
            ], spacing: 10),
            DK.label(
                DK.tr("Kliknij przycisk poniżej — kod operatora skopiuje się automatycznie i otworzy się aplikacja Telefon. Przejdź na Klawiaturę, przytrzymaj pole numeru → Wklej → Zadzwoń.",
                      "Tap below — we automatically copy the forwarding code and open the Phone app. Tap Keypad, long-press the number area → Paste → Call."),
                size: 13, color: DK.text
            ),
            codeBox,
            copyAndOpenBtn,
            copyNumberAndOpenBtn
        ], spacing: 10))

        // Step 2: Confirm / Auto-Verify
        let confirmBtn = DKButton(
            title: DK.tr("2. Operator potwierdził — sprawdź połączenie", "2. Carrier accepted — verify test call"),
            symbol: "checkmark.seal.fill",
            style: .primary,
            height: 46,
            fontSize: 13
        )
        confirmBtn.onTap = { [weak self] in
            self?.markForwardingPending()
        }

        let verifyTestBtn = DKButton(
            title: DK.tr("Sprawdź połączenie testowe", "Verify with test call"),
            symbol: "checkmark.shield",
            style: .soft(tint: DK.blue, background: DK.blueSoft),
            height: 42,
            fontSize: 12
        )
        verifyTestBtn.onTap = { [weak self] in
            self?.pollVerification(manual: true)
        }

        views.append(DKCard([
            DK.hstack([
                DKIconTile(initials: "2", size: 30),
                DK.label(DK.tr("Potwierdzenie operatora", "Carrier confirmation"), size: 15, weight: .bold)
            ], spacing: 10),
            DK.label(
                DK.tr("Po potwierdzeniu przez operatora wykonaj połączenie testowe na swój numer firmowy z innego telefonu. Status zmieni się na aktywny dopiero po wykryciu przekierowanej rozmowy.",
                      "After your carrier confirms the code, call your business number from another phone. The status changes to active only after the backend detects the forwarded call."),
                size: 13, color: DK.text
            ),
            confirmBtn,
            verifyTestBtn
        ], spacing: 10))

        // Disable forwarding helper at bottom
        let disableBtn = DKButton(
            title: DK.tr("Wyłącz przekierowanie", "Turn off forwarding") + " (\(disableDialCode))",
            symbol: "phone.down",
            style: .outline,
            height: 40,
            fontSize: 12
        )
        disableBtn.onTap = { [weak self] in
            guard let self else { return }
            ReceptionistPrefs.forwardingConfigured = false
            ReceptionistPrefs.forwardingAcknowledged = false
            self.verified = false
            self.rebuild()
            self.copyAndOpenPhoneApp(
                textToCopy: self.disableDialCode,
                labelForUser: DK.tr("Kod wyłączenia skopiowany", "Disable code copied")
            )
        }
        views.append(disableBtn)
        return views
    }

    private func markForwardingPending() {
        ReceptionistPrefs.forwardingAcknowledged = true
        ReceptionistPrefs.forwardingConfigured = false
        verified = false
        rebuild()
        let alert = UIAlertController(
            title: DK.tr("Potwierdzenie operatora zapisane", "Carrier confirmation recorded"),
            message: DK.tr("Teraz zadzwoń na swój numer firmowy z innego telefonu. Recepcjonistka zostanie oznaczona jako aktywna dopiero wtedy, gdy serwer wykryje przekierowaną rozmowę.",
                           "Now call your business number from another phone. The Receptionist will be marked active only after the server detects the forwarded call."),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    private func markForwardingActive() {
        verified = true
        verifyTimer?.invalidate()
        ReceptionistPrefs.forwardingConfigured = true
        ReceptionistPrefs.forwardingAcknowledged = false
        rebuild()
        let alert = UIAlertController(
            title: "✅ " + DK.tr("Recepcjonistka aktywna", "Receptionist active"),
            message: DK.tr("Przekierowanie zostało skonfigurowane. Rozmowy przychodzące będą odbierane przez Recepcjonistkę AI.",
                           "Call forwarding is configured. Incoming calls will now be answered by your AI Receptionist."),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
            self?.navigationController?.popViewController(animated: true)
        })
        present(alert, animated: true)
    }

    private func stepCard(_ number: Int, _ title: String, _ subtitle: String,
                          code: String? = nil,
                          action: (String, String, () -> Void)? = nil,
                          secondaryStyle: Bool = false) -> UIView {
        var items: [UIView] = [
            DK.hstack([
                DKIconTile(initials: "\(number)", size: 30),
                DK.label(title, size: 15, weight: .bold)
            ], spacing: 10),
            DK.label(subtitle, size: 13, color: DK.text)
        ]
        if let code {
            items.append(receptionistBox(DK.label(code, size: 15, weight: .bold, color: DK.blue, alignment: .center), inset: 12, background: DK.blueSoft))
        }
        if let action {
            let btn = DKButton(
                title: action.0,
                symbol: action.1,
                style: secondaryStyle ? .soft(tint: DK.blue, background: DK.blueSoft) : .primary,
                height: 46,
                fontSize: 13
            )
            btn.onTap = action.2
            items.append(btn)
        }
        return DKCard(items, spacing: 10)
    }

    private func startVerification() {
        verifySince = Date().addingTimeInterval(-60)
        verifyTimer?.invalidate()
        verifyTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            self?.pollVerification(manual: false)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 180) { [weak self] in
            self?.verifyTimer?.invalidate()
        }
    }

    private func pollVerification(manual: Bool) {
        guard !verified else { return }
        Task { [weak self] in
            guard let self else { return }
            let ok = (try? await ReceptionistAPI.shared.verifyForwarding(since: self.verifySince)) ?? false
            await MainActor.run {
                if ok {
                    self.markForwardingActive()
                } else if manual {
                    self.toast(DK.tr("Nie wykryto jeszcze przekierowanej rozmowy. Zadzwoń na swój numer firmowy z innego telefonu i spróbuj ponownie.",
                                     "No forwarded call detected yet. Call your business number from another phone and try again."))
                }
            }
        }
    }
}

// MARK: - Call summary

final class ReceptionistSummaryViewController: DKScreenViewController {

    private let store = ReceptionistDemoStore.shared
    private let callId: String

    init(callId: String) {
        self.callId = callId
        super.init(nibName: nil, bundle: nil)
        title = DK.tr("Podsumowanie połączenia", "Call summary")
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func buildContent() -> [UIView] {
        guard let call = store.call(callId) else {
            return [DKEmptyState(symbol: "phone", title: DK.tr("Nie znaleziono połączenia", "Call not found"))]
        }
        let status = DKBadge(call.status.title, color: call.status.tint, background: call.status.background)
        let header = DKCard([
            DK.hstack([DKIconTile(initials: DK.initials(call.name)),
                       DK.vstack([DK.label(call.name, size: 17, weight: .bold), DK.label(call.phone, size: 12, color: DK.muted)], spacing: 0),
                       status], spacing: 12),
            DK.separator(),
            DK.keyValue(DK.tr("Usługa", "Service"), call.service),
            DK.keyValue(DK.tr("Termin", "Appointment"), call.dateLabel),
            DK.keyValue(DK.tr("Godzina", "Time"), call.time),
            DK.keyValue(DK.tr("Czas trwania", "Duration"), call.duration)
        ], spacing: 8)

        let summary = DKCard([
            DK.caption(DK.tr("Podsumowanie AI", "AI summary")),
            DK.label(call.summary, size: 14, weight: .semibold),
            receptionistBox(DK.hstack([DK.icon("calendar", size: 14, color: DK.green), DK.label(call.calendarNote, size: 12, weight: .bold, color: DK.green)], spacing: 8),
                            background: DK.greenSoft)
        ], spacing: 8)

        var transcript: [UIView] = [DK.caption(DK.tr("Transkrypcja", "Transcript"))]
        transcript.append(contentsOf: call.transcript.map { receptionistBubble($0.speaker, text: $0.text) })

        let callBack = DKButton(title: DK.tr("Oddzwoń", "Call back"), symbol: "phone")
        callBack.onTap = { [weak self] in
            let digits = call.phone.filter { $0.isNumber || $0 == "+" }
            guard digits.count >= 5, let url = URL(string: "tel:\(digits)") else {
                self?.toast(DK.tr("Brak numeru telefonu", "Phone number unavailable"))
                return
            }
            UIApplication.shared.open(url)
        }
        let recordedCall = DKButton(title: DK.tr("Nagranie rozmowy", "Recorded Call"), symbol: "waveform", style: .outline)
        recordedCall.onTap = { [weak self] in
            guard let self = self else { return }
            self.navigationController?.pushViewController(ReceptionistLiveCallViewController(recordedCall: call), animated: true)
        }

        var items: [UIView] = [header, summary, DKCard(transcript, spacing: 8), DK.hstack([callBack, recordedCall], spacing: 8, distribution: .fillEqually)]
        if ReceptionistPrefs.whatsappSummariesEnabled {
            let waShare = DKButton(
                title: "WhatsApp — " + DK.tr("Podsumowania połączeń", "Send summary"),
                symbol: "paperplane.fill",
                style: .soft(tint: DK.green, background: DK.greenSoft),
                height: 44,
                fontSize: 13
            )
            waShare.onTap = { [weak self] in self?.shareSummaryViaWhatsApp(call) }
            items.append(waShare)
        }
        return items
    }

    private func shareSummaryViaWhatsApp(_ call: ReceptionistCallRecord) {
        let text = "ServiceApp AI • \(call.name) (\(call.phone))\n\(call.service) — \(call.dateLabel)\n\(call.summary)"
        let encoded = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        if let waURL = URL(string: "whatsapp://send?text=\(encoded)"), UIApplication.shared.canOpenURL(waURL) {
            UIApplication.shared.open(waURL)
        } else {
            let share = UIActivityViewController(activityItems: [text], applicationActivities: nil)
            present(share, animated: true)
        }
    }
}

// MARK: - Live call & Recorded call playback (Original vs App Language)

enum ReceptionistCallTranslator {
    private static var cache: [String: String] = [:]

    static func translateLine(_ line: ReceptionistLine, targetLang: String) async -> String {
        if let key = line.i18nKey {
            return ServiceAppI18n.tr(key, in: targetLang)
        }
        let clean = receptionistStripSpeakerPrefix(line.text)
        let cacheKey = "\(targetLang)::\(clean)"
        if let hit = cache[cacheKey] { return hit }

        let apiTarget: String = {
            if targetLang == "zh-Hans" { return "zh-CN" }
            if targetLang == "zh-Hant" { return "zh-TW" }
            return targetLang
        }()
        guard let encoded = clean.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=\(apiTarget)&dt=t&q=\(encoded)") else {
            return clean
        }
        var req = URLRequest(url: url)
        req.timeoutInterval = 5
        guard let (data, resp) = try? await URLSession.shared.data(for: req),
              (resp as? HTTPURLResponse)?.statusCode == 200,
              let root = try? JSONSerialization.jsonObject(with: data) as? [Any],
              let sentences = root.first as? [Any] else {
            return clean
        }
        let joined = sentences.compactMap { ($0 as? [Any])?.first as? String }.joined()
        let finalText = joined.trimmingCharacters(in: .whitespacesAndNewlines)
        if !finalText.isEmpty {
            cache[cacheKey] = finalText
            return finalText
        }
        return clean
    }
}

final class ReceptionistLiveCallViewController: DKScreenViewController, AVSpeechSynthesizerDelegate {

    private enum PlaybackLanguageMode {
        case original
        case appLanguage
    }

    private let store = ReceptionistDemoStore.shared
    private let session: ReceptionistLiveSession
    private let recordedCall: ReceptionistCallRecord?
    private let originalLines: [(speaker: ReceptionistSpeaker, text: String)]
    private var translatedLines: [(speaker: ReceptionistSpeaker, text: String)]?
    private var activeLines: [(speaker: ReceptionistSpeaker, text: String)] {
        if playbackLanguageMode == .appLanguage, let translatedLines {
            return translatedLines
        }
        return originalLines
    }
    private var playbackLanguageMode: PlaybackLanguageMode = .original
    private var isTranslating = false
    private let recordedTotalSeconds: Int
    private let wave = ReceptionistWaveView(count: 24)
    private let timerLabel = DK.label("00:00", size: 30, weight: .bold, color: .white, lines: 1, alignment: .center)
    private let progressBar: UIProgressView = {
        let bar = UIProgressView(progressViewStyle: .bar)
        bar.trackTintColor = receptionistWhite(0.22)
        bar.progressTintColor = .white
        bar.layer.cornerRadius = 2
        bar.clipsToBounds = true
        bar.translatesAutoresizingMaskIntoConstraints = false
        bar.heightAnchor.constraint(equalToConstant: 4).isActive = true
        return bar
    }()
    private let statusLabel = DK.label("", size: 12, weight: .bold, color: receptionistWhite(0.85), alignment: .center)
    private let transcript = DK.vstack([], spacing: 8)
    private var clock: Timer?
    private var script: Timer?
    private let synthesizer = AVSpeechSynthesizer()
    private var audioPlayer: AVPlayer?
    private var audioEndObserver: NSObjectProtocol?
    private let geminiLive = GeminiLiveVoiceClient()
    private var usingGeminiLive = false
    private var isMuted = false

    private var isRecordedMode: Bool { recordedCall != nil }

    fileprivate init(scenario: ReceptionistScenario) {
        self.recordedCall = nil
        self.originalLines = []
        self.recordedTotalSeconds = 0
        self.session = ReceptionistLiveSession(scenario: scenario)
        super.init(nibName: nil, bundle: nil)
        title = DK.tr("Połączenie na żywo", "Live call")
    }

    fileprivate init(recordedCall: ReceptionistCallRecord) {
        self.recordedCall = recordedCall
        let parsedLines: [(speaker: ReceptionistSpeaker, text: String)] = {
            let clean = recordedCall.transcript.map { ($0.speaker, receptionistStripSpeakerPrefix($0.text)) }
            return clean.isEmpty ? [(.ai, ReceptionistDemoStore.greeting)] : clean
        }()
        self.originalLines = parsedLines
        self.recordedTotalSeconds = max(
            receptionistParseDuration(recordedCall.duration) ?? (parsedLines.count * 4),
            max(4, parsedLines.count * 3)
        )
        let scenario = ReceptionistScenario(
            key: "recorded-\(recordedCall.id)",
            name: recordedCall.name,
            phone: recordedCall.phone,
            service: recordedCall.service,
            term: recordedCall.dateLabel,
            address: "",
            highPriority: recordedCall.status == .callback,
            script: parsedLines.map { ($0.text, 98) }
        )
        self.session = ReceptionistLiveSession(scenario: scenario)
        super.init(nibName: nil, bundle: nil)
        synthesizer.delegate = self
        title = DK.tr("Połączenie na żywo", "Live call")
        updateTimerDisplay()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        stopPlayback()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard session.status == .ringing else { return }
        session.status = .active
        if isRecordedMode {
            configureAudioSession()
            setupRemoteAudioIfNeeded()
            startTimers()
            playNextLine()
        } else {
            startGeminiLiveCallIfAvailable()
        }
    }

    private func startGeminiLiveCallIfAvailable() {
        guard ReceptionistAPI.shared.isLinked else {
            startTimers()
            refresh()
            return
        }
        statusLabel.text = DK.tr("Łączenie z Gemini 4 Live...", "Connecting to Gemini 4 Live...")
        refresh()

        geminiLive.onStateChanged = { [weak self] state in
            guard let self else { return }
            switch state {
            case .connected:
                self.usingGeminiLive = true
                self.statusLabel.text = DK.tr("Gemini 4 Live • Mów teraz", "Gemini 4 Live • Speak now")
                self.startTimers()
                self.refresh()
            case .error:
                if !self.usingGeminiLive {
                    // Backend/Gemini unreachable -> fall back smoothly to local preview script
                    self.startTimers()
                    self.refresh()
                }
            default:
                break
            }
        }
        geminiLive.onSpeakingChanged = { [weak self] isAI in
            guard let self else { return }
            self.session.speaker = isAI ? .ai : .client
            self.refresh()
        }
        geminiLive.onTranscript = { [weak self] isAI, text in
            guard let self else { return }
            let speaker: ReceptionistSpeaker = isAI ? .ai : .client
            if let last = self.session.messages.last, last.speaker == speaker {
                self.session.messages[self.session.messages.count - 1] = ReceptionistLiveMessage(
                    speaker: speaker,
                    text: (last.text + " " + text).trimmingCharacters(in: .whitespaces),
                    time: last.time,
                    confidence: 99
                )
            } else {
                self.session.messages.append(ReceptionistLiveMessage(
                    speaker: speaker,
                    text: text,
                    time: receptionistClock(self.session.seconds),
                    confidence: 99
                ))
            }
            self.refresh()
        }

        Task { [weak self] in
            guard let self else { return }
            do {
                let token = try await ReceptionistAPI.shared.requestLiveToken()
                await MainActor.run {
                    self.geminiLive.start(with: token)
                }
            } catch {
                await MainActor.run {
                    self.usingGeminiLive = false
                    self.startTimers()
                    self.refresh()
                }
            }
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        stopPlayback()
    }

    private func configureAudioSession() {
        let audio = AVAudioSession.sharedInstance()
        try? audio.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? audio.setActive(true, options: .notifyOthersOnDeactivation)
    }

    private func setupRemoteAudioIfNeeded() {
        // Demo example calls: natural website recording in the selected language.
        // Original mode uses the call's original language; app-language mode uses
        // the same scenario in the primary Receptionist language (all eight). Real backend calls
        // keep using their recording_url in Original mode only.
        let url: URL? = {
            guard let call = recordedCall else { return nil }
            if let scenarioIndex = call.exampleScenarioIndex {
                let languageCode = playbackLanguageMode == .appLanguage
                    ? ReceptionistPrefs.primaryLanguageCode
                    : call.originalLanguageCode
                return ReceptionistExampleAudio.url(languageCode: languageCode, scenarioIndex: scenarioIndex)
            }
            guard playbackLanguageMode == .original,
                  let raw = call.recordingUrl, !raw.isEmpty else { return nil }
            return URL(string: raw)
        }()
        guard let url else {
            audioPlayer = nil
            return
        }
        let item = AVPlayerItem(url: url)
        let player = AVPlayer(playerItem: item)
        player.isMuted = isMuted
        audioEndObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            self?.revealRemainingAndEnd()
        }
        audioPlayer = player
        player.play()
    }

    private func switchPlaybackLanguageMode(_ targetMode: PlaybackLanguageMode) {
        guard let call = recordedCall else { return }
        if targetMode == .original {
            playbackLanguageMode = .original
            isTranslating = false
            replayRecording()
            return
        }
        playbackLanguageMode = .appLanguage
        // Demo example in a website language: play the natural recording and show
        // the matching website transcript instead of robotic TTS.
        if let scenarioIndex = call.exampleScenarioIndex,
           let exampleLines = ReceptionistExampleAudio.lines(
               languageCode: ReceptionistPrefs.primaryLanguageCode,
               scenarioIndex: scenarioIndex) {
            translatedLines = exampleLines.map { ($0.speaker, $0.text) }
            isTranslating = false
            replayRecording()
            return
        }
        stopPlayback()
        isTranslating = true
        refresh()

        let appLang = ReceptionistPrefs.primaryLanguageCode
        Task { [weak self] in
            guard let self else { return }
            var built: [(speaker: ReceptionistSpeaker, text: String)] = []
            for rawLine in call.transcript {
                let translated = await ReceptionistCallTranslator.translateLine(rawLine, targetLang: appLang)
                built.append((rawLine.speaker, translated))
            }
            if built.isEmpty {
                built = [(.ai, ServiceAppI18n.tr("rec_c1_1", in: appLang))]
            }
            await MainActor.run {
                guard self.playbackLanguageMode == .appLanguage else { return }
                self.translatedLines = built
                self.isTranslating = false
                self.replayRecording()
            }
        }
    }

    private func updateTimerDisplay() {
        if isRecordedMode {
            let lines = activeLines
            let clamped = min(session.seconds, recordedTotalSeconds)
            timerLabel.text = "\(receptionistClock(clamped)) / \(receptionistClock(recordedTotalSeconds))"
            let lineProgress = lines.isEmpty ? 0 : Float(session.nextIndex) / Float(lines.count)
            let timeProgress = recordedTotalSeconds > 0 ? Float(clamped) / Float(recordedTotalSeconds) : 0
            progressBar.progress = session.status == .ended ? 1.0 : max(timeProgress, lineProgress * 0.85)
        } else {
            timerLabel.text = receptionistClock(session.seconds)
        }
    }

    private func startTimers() {
        stopTimers()
        clock = receptionistTimer(1, repeats: true) { [weak self] in
            guard let self = self, !self.session.paused, self.session.status == .active, !self.isTranslating else { return }
            self.session.seconds += 1
            self.updateTimerDisplay()
        }
        if !isRecordedMode && !usingGeminiLive {
            script = receptionistTimer(2.4, repeats: true) { [weak self] in self?.playNextLine() }
        } else if audioPlayer != nil {
            let step = max(2.2, Double(recordedTotalSeconds) / Double(max(1, activeLines.count)))
            script = receptionistTimer(step, repeats: true) { [weak self] in self?.playNextLine() }
        }
    }

    private func stopTimers() {
        clock?.invalidate()
        script?.invalidate()
        clock = nil
        script = nil
    }

    private func stopPlayback() {
        stopTimers()
        if usingGeminiLive {
            geminiLive.stop()
            usingGeminiLive = false
        }
        if synthesizer.isSpeaking || synthesizer.isPaused {
            synthesizer.stopSpeaking(at: .immediate)
        }
        audioPlayer?.pause()
        audioPlayer = nil
        if let obs = audioEndObserver {
            NotificationCenter.default.removeObserver(obs)
            audioEndObserver = nil
        }
    }

    private func scheduleNextRecordedLine(after delay: TimeInterval) {
        script?.invalidate()
        script = receptionistTimer(delay, repeats: false) { [weak self] in
            self?.playNextLine()
        }
    }

    private func speakRecordedLine(_ text: String, speaker: ReceptionistSpeaker) {
        guard isRecordedMode, audioPlayer == nil else { return }
        if isMuted {
            scheduleNextRecordedLine(after: 2.3)
            return
        }
        let voiceBCP47: String = {
            if playbackLanguageMode == .appLanguage {
                return ReceptionistPrefs.voiceBcp47(for: ReceptionistPrefs.primaryLanguageCode)
            }
            return ReceptionistPrefs.voiceBcp47(for: recordedCall?.originalLanguageCode ?? "pt")
        }()
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: voiceBCP47) ?? AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = speaker == .ai ? 0.51 : 0.49
        utterance.pitchMultiplier = speaker == .ai ? 1.08 : (speaker == .you ? 1.0 : 0.92)
        utterance.postUtteranceDelay = 0.15

        let fallbackDelay = max(3.2, min(9.5, Double(text.count) * 0.085 + 1.6))
        scheduleNextRecordedLine(after: fallbackDelay)
        synthesizer.speak(utterance)
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, self.isRecordedMode, self.session.status == .active, !self.session.paused, !self.isTranslating else { return }
            self.scheduleNextRecordedLine(after: 0.45)
        }
    }

    private func playNextLine() {
        guard session.status == .active, !session.paused, !session.takenOver, !isTranslating else { return }
        if isRecordedMode {
            let lines = activeLines
            guard session.nextIndex < lines.count else {
                if audioPlayer == nil { endCall() }
                return
            }
            let entry = lines[session.nextIndex]
            let lineTime: String = {
                if session.nextIndex == 0 { return "00:00" }
                let interpolated = Int((Double(session.nextIndex) / Double(max(1, lines.count))) * Double(recordedTotalSeconds))
                return receptionistClock(max(session.seconds, interpolated))
            }()
            session.messages.append(ReceptionistLiveMessage(speaker: entry.speaker, text: entry.text, time: lineTime, confidence: 98))
            session.speaker = entry.speaker
            session.nextIndex += 1
            if session.nextIndex >= min(2, lines.count) {
                session.detectedService = session.scenario.service
            }
            if session.nextIndex >= max(1, lines.count - 1) {
                session.detectedTerm = session.scenario.term
            }
            updateTimerDisplay()
            refresh()
            speakRecordedLine(entry.text, speaker: entry.speaker)
            return
        }

        let lines = session.scenario.script
        guard session.nextIndex < lines.count else {
            endCall()
            return
        }
        let line = lines[session.nextIndex]
        let speaker: ReceptionistSpeaker = session.nextIndex % 2 == 0 ? .ai : .client
        session.messages.append(ReceptionistLiveMessage(speaker: speaker, text: line.text, time: receptionistClock(session.seconds), confidence: line.confidence))
        session.speaker = speaker
        session.nextIndex += 1
        if session.nextIndex >= 2 { session.detectedService = session.scenario.service }
        if session.nextIndex >= lines.count - 1 { session.detectedTerm = session.scenario.term }
        refresh()
    }

    private func revealRemainingAndEnd() {
        guard isRecordedMode else { endCall(); return }
        let lines = activeLines
        while session.nextIndex < lines.count {
            let entry = lines[session.nextIndex]
            let interpolated = Int((Double(session.nextIndex) / Double(max(1, lines.count))) * Double(recordedTotalSeconds))
            session.messages.append(ReceptionistLiveMessage(
                speaker: entry.speaker,
                text: entry.text,
                time: receptionistClock(interpolated),
                confidence: 98
            ))
            session.nextIndex += 1
        }
        session.detectedService = session.scenario.service
        session.detectedTerm = session.scenario.term
        session.seconds = recordedTotalSeconds
        endCall()
    }

    private func replayRecording() {
        guard isRecordedMode else { return }
        stopPlayback()
        session.messages.removeAll()
        session.nextIndex = 0
        session.seconds = 0
        session.paused = false
        session.speaker = .silence
        session.detectedService = nil
        session.detectedTerm = nil
        session.status = .active
        updateTimerDisplay()
        configureAudioSession()
        setupRemoteAudioIfNeeded()
        startTimers()
        playNextLine()
    }

    private func togglePause() {
        session.paused.toggle()
        if isRecordedMode {
            if session.paused {
                script?.invalidate()
                if synthesizer.isSpeaking { synthesizer.pauseSpeaking(at: .word) }
                audioPlayer?.pause()
            } else {
                audioPlayer?.play()
                if synthesizer.isPaused {
                    synthesizer.continueSpeaking()
                    scheduleNextRecordedLine(after: 4.0)
                } else {
                    scheduleNextRecordedLine(after: 0.4)
                }
            }
        }
        refresh()
    }

    private func toggleMute() {
        isMuted.toggle()
        audioPlayer?.isMuted = isMuted
        if isMuted, synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
            if !session.paused && session.status == .active {
                scheduleNextRecordedLine(after: 1.5)
            }
        }
        refresh()
    }

    private func endCall() {
        guard session.status != .ended else { return }
        session.status = .ended
        session.speaker = .silence
        if isRecordedMode {
            session.seconds = recordedTotalSeconds
            updateTimerDisplay()
        }
        stopPlayback()
        refresh()
    }

    private var pendingRefreshWorkItem: DispatchWorkItem?
    private var lastRefreshTime: CFAbsoluteTime = 0

    private func refresh() {
        let now = CFAbsoluteTimeGetCurrent()
        let elapsed = now - lastRefreshTime
        if elapsed >= 0.25 {
            pendingRefreshWorkItem?.cancel()
            pendingRefreshWorkItem = nil
            lastRefreshTime = now
            performRefreshNow()
            return
        }
        if pendingRefreshWorkItem == nil {
            let item = DispatchWorkItem { [weak self] in
                guard let self else { return }
                self.pendingRefreshWorkItem = nil
                self.lastRefreshTime = CFAbsoluteTimeGetCurrent()
                self.performRefreshNow()
            }
            pendingRefreshWorkItem = item
            DispatchQueue.main.asyncAfter(deadline: .now() + (0.25 - elapsed), execute: item)
        }
    }

    private func performRefreshNow() {
        rebuild()
        scrollView.layoutIfNeeded()
        let bottom = max(-scrollView.adjustedContentInset.top, scrollView.contentSize.height - scrollView.bounds.height + scrollView.adjustedContentInset.bottom)
        scrollView.setContentOffset(CGPoint(x: 0, y: bottom), animated: true)
    }

    override func buildContent() -> [UIView] {
        let scenario = session.scenario
        let speaking = session.status == .active && !session.paused && !isTranslating
        let waveColors: [UIColor] = {
            switch session.speaker {
            case .client: return [DK.amberSoft, .white]
            case .you: return [DK.violetSoft, .white]
            default: return [.white, DK.blueGlow]
            }
        }()
        wave.apply(colors: waveColors,
                   duration: 0.55, animating: speaking && session.speaker != .silence, dimmed: !speaking)
        statusLabel.text = {
            if isRecordedMode {
                if isTranslating {
                    return ServiceAppI18n.tr("rec_translating")
                }
                switch session.status {
                case .ringing: return DK.tr("Ładowanie nagrania…", "Loading recording…")
                case .ended: return DK.tr("Koniec nagrania", "Recording ended")
                case .active:
                    if session.paused { return DK.tr("Nagranie wstrzymane", "Recording paused") }
                    let speakerText: String = {
                        switch session.speaker {
                        case .client: return DK.tr("Mówi klient", "Client is speaking")
                        case .you: return DK.tr("Rozmawiasz Ty", "You are talking")
                        default: return DK.tr("Mówi AI", "AI is speaking")
                        }
                    }()
                    let langBadge = playbackLanguageMode == .appLanguage
                        ? ReceptionistPrefs.nativeLanguageName(ReceptionistPrefs.primaryLanguageCode)
                        : (recordedCall?.originalLanguageCode.uppercased() ?? "")
                    return "\(DK.tr("Odtwarzanie nagrania", "Playing recording")) (\(langBadge)) • \(speakerText)"
                }
            }
            switch session.status {
            case .ringing: return DK.tr("Łączenie…", "Connecting…")
            case .ended: return DK.tr("Połączenie zakończone", "Call ended")
            case .active:
                if session.paused { return DK.tr("Wstrzymano", "Paused") }
                if session.takenOver { return DK.tr("Rozmawiasz Ty", "You are talking") }
                return session.speaker == .client ? DK.tr("Mówi klient", "Client is speaking") : DK.tr("Mówi AI", "AI is speaking")
            }
        }()

        var heroItems: [UIView] = []
        if isRecordedMode {
            let badgeLabel = DK.label("●  " + DK.tr("NAGRANIE ROZMOWY", "RECORDED CALL"), size: 10, weight: .bold, color: .white, lines: 1, alignment: .center)
            let pill = receptionistBox(badgeLabel, inset: 5, horizontal: 12, background: receptionistWhite(0.18), radius: 12)
            let pillRow = DK.hstack([DK.spacer(), pill, DK.spacer()])
            heroItems.append(pillRow)
        }
        heroItems.append(contentsOf: [
            DK.label(scenario.name, size: 20, weight: .bold, color: .white, alignment: .center),
            DK.label(scenario.phone, size: 12, color: receptionistWhite(0.85), alignment: .center),
            timerLabel
        ])
        if isRecordedMode {
            heroItems.append(progressBar)
        }
        heroItems.append(contentsOf: [wave, statusLabel])

        let heroStack = DK.vstack(heroItems, spacing: 6)
        let hero = DKGradientView(cornerRadius: 24)
        heroStack.translatesAutoresizingMaskIntoConstraints = false
        hero.addSubview(heroStack)
        NSLayoutConstraint.activate([
            heroStack.topAnchor.constraint(equalTo: hero.topAnchor, constant: 20),
            heroStack.bottomAnchor.constraint(equalTo: hero.bottomAnchor, constant: -20),
            heroStack.leadingAnchor.constraint(equalTo: hero.leadingAnchor, constant: 20),
            heroStack.trailingAnchor.constraint(equalTo: hero.trailingAnchor, constant: -20)
        ])

        var topSection: [UIView] = [hero]

        // Recorded call language buttons directly below the Recording hero card:
        // [Play original call]  [Play in my language]
        if isRecordedMode {
            let playOriginalBtn = DKButton(
                title: ServiceAppI18n.tr("rec_play_original"),
                symbol: "waveform.circle",
                style: playbackLanguageMode == .original ? .primary : .outline,
                height: 44,
                fontSize: 12
            )
            playOriginalBtn.onTap = { [weak self] in
                self?.switchPlaybackLanguageMode(.original)
            }

            let playMyLangBtn = DKButton(
                title: ServiceAppI18n.tr("rec_play_my_lang"),
                symbol: "globe",
                style: playbackLanguageMode == .appLanguage ? .primary : .outline,
                height: 44,
                fontSize: 12
            )
            playMyLangBtn.onTap = { [weak self] in
                self?.switchPlaybackLanguageMode(.appLanguage)
            }

            topSection.append(DK.hstack([playOriginalBtn, playMyLangBtn], spacing: 8, distribution: .fillEqually))
        }

        let thirdRowLabel = isRecordedMode ? DK.tr("Status", "Status") : DK.tr("Priorytet", "Priority")
        let thirdRowValue = isRecordedMode
            ? (session.detectedService == nil ? "…" : (recordedCall?.status.title ?? scenario.priority))
            : (session.detectedService == nil ? "…" : scenario.priority)

        let detected = DKCard([
            DK.caption(DK.tr("Rozpoznane przez AI", "Detected by AI")),
            DK.keyValue(DK.tr("Usługa", "Service"), session.detectedService ?? "…"),
            DK.keyValue(DK.tr("Termin", "Appointment"), session.detectedTerm ?? "…"),
            DK.keyValue(thirdRowLabel, thirdRowValue)
        ], spacing: 6)

        transcript.arrangedSubviews.forEach { $0.removeFromSuperview() }
        if session.messages.isEmpty {
            let placeholder = isTranslating
                ? ServiceAppI18n.tr("rec_translating")
                : DK.tr("Rozmowa pojawi się tutaj…", "The conversation will appear here…")
            transcript.addArrangedSubview(DK.label(placeholder, size: 12, color: DK.faint, alignment: .center))
        }
        for message in session.messages {
            let who = message.speaker == .ai ? ReceptionistDemoStore.aiName : message.speaker == .you ? DK.tr("Ty", "You") : scenario.firstName
            transcript.addArrangedSubview(receptionistBubble(message.speaker, title: who, text: message.text, meta: message.time))
        }

        var controls: [UIView] = []
        if isRecordedMode {
            if session.status == .ended {
                let replay = DKButton(title: DK.tr("Odtwórz ponownie", "Replay recording"), symbol: "arrow.counterclockwise")
                replay.onTap = { [weak self] in self?.replayRecording() }
                let back = DKButton(title: DK.tr("Wróć do podsumowania", "Back to summary"), symbol: "doc.text", style: .outline)
                back.onTap = { [weak self] in self?.navigationController?.popViewController(animated: true) }
                controls.append(contentsOf: [replay, back])
            } else {
                let pause = DKButton(
                    title: session.paused ? DK.tr("Wznów", "Resume") : DK.tr("Pauza", "Pause"),
                    symbol: session.paused ? "play.fill" : "pause.fill",
                    style: .soft(tint: DK.ink, background: DK.tile)
                )
                pause.onTap = { [weak self] in self?.togglePause() }
                let sound = DKButton(
                    title: isMuted ? DK.tr("Włącz dźwięk", "Unmute") : DK.tr("Dźwięk", "Audio"),
                    symbol: isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill",
                    style: .soft(tint: DK.blue, background: DK.blueSoft)
                )
                sound.onTap = { [weak self] in self?.toggleMute() }
                let showAll = DKButton(
                    title: DK.tr("Pokaż całą rozmowę", "Show full conversation"),
                    symbol: "text.bubble",
                    style: .outline
                )
                showAll.onTap = { [weak self] in self?.revealRemainingAndEnd() }
                controls.append(DK.hstack([pause, sound], spacing: 8, distribution: .fillEqually))
                controls.append(showAll)
            }
        } else if session.status == .ended {
            let summary = DKButton(title: DK.tr("Zobacz podsumowanie", "View summary"), symbol: "doc.text")
            summary.onTap = { [weak self] in self?.openSummary() }
            controls.append(summary)
        } else {
            let pause = DKButton(title: session.paused ? DK.tr("Wznów", "Resume") : DK.tr("Pauza", "Pause"),
                                 symbol: session.paused ? "play.fill" : "pause.fill", style: .soft(tint: DK.ink, background: DK.tile))
            pause.onTap = { [weak self] in
                guard let self = self else { return }
                self.session.paused.toggle()
                self.refresh()
            }
            let takeOver = DKButton(title: DK.tr("Przejmij rozmowę", "Take over"), symbol: "person.wave.2", style: .soft(tint: DK.violet, background: DK.violetSoft))
            takeOver.isEnabled = !session.takenOver
            takeOver.onTap = { [weak self] in
                guard let self = self else { return }
                self.session.takenOver = true
                self.session.speaker = .you
                self.session.messages.append(ReceptionistLiveMessage(
                    speaker: .you, text: DK.tr("Dzień dobry, przejmuję rozmowę.", "Hello, I'm taking over the call."),
                    time: receptionistClock(self.session.seconds), confidence: 100))
                self.refresh()
                self.toast(DK.tr("Rozmawiasz Ty", "Call transferred — you are talking"))
            }
            let end = DKButton(title: DK.tr("Zakończ połączenie", "End call"), symbol: "phone.down.fill", style: .danger)
            end.onTap = { [weak self] in self?.endCall() }
            controls.append(DK.hstack([pause, takeOver], spacing: 8, distribution: .fillEqually))
            controls.append(end)
        }
        return topSection + [detected, DKCard([DK.caption(DK.tr("Rozmowa", "Conversation")), transcript], spacing: 8)] + controls
    }

    private func openSummary() {
        let call = store.finishLive(session)
        guard let navigation = navigationController else { return }
        var stack = navigation.viewControllers.filter { $0 !== self }
        stack.append(ReceptionistSummaryViewController(callId: call.id))
        navigation.setViewControllers(stack, animated: true)
    }
}

// MARK: - Help

final class ReceptionistHelpViewController: DKScreenViewController {

    init() {
        super.init(nibName: nil, bundle: nil)
        title = DK.tr("Pomoc", "Help")
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func buildContent() -> [UIView] {
        func mode(_ number: Int, _ mode: ReceptionistWorkMode, _ text: String) -> UIView {
            DKCard([DK.hstack([DKIconTile(initials: "\(number)", size: 34), DK.label(mode.title, size: 15, weight: .bold)], spacing: 10),
                    DK.label(text, size: 13, color: DK.text)], spacing: 8)
        }
        return [
            DK.label(DK.tr("ServiceApp AI Recepcjonistka odbiera telefony od klientów, gdy pracujesz lub nie możesz rozmawiać.",
                           "ServiceApp AI Receptionist answers your clients' calls while you work or cannot talk."), size: 14, weight: .semibold),
            mode(1, .manual, DK.tr("AI Recepcjonistka jest wstrzymana — wszystkie połączenia trafiają bezpośrednio do Ciebie.",
                                   "The AI Receptionist is paused — every call goes straight to you.")),
            mode(2, .auto, DK.tr("AI odbiera połączenie po ustawionym czasie dzwonienia, wita klienta Twoją wiadomością, zbiera opis usługi i preferowany termin, a następnie zapisuje podsumowanie na liście „Ostatnie połączenia”.",
                                 "AI answers after the configured ring time, greets the client with your message, collects the service description and preferred date, then saves a summary in “Recent calls”.")),
            mode(3, .calendar, DK.tr("AI dodatkowo sprawdza Twoje godziny pracy i automatycznie rezerwuje wizytę w kalendarzu (z opcjonalnym potwierdzeniem SMS dla klienta).",
                                     "AI also checks your working hours and books the visit in your calendar automatically (with an optional SMS confirmation for the client).")),
            receptionistBox(DK.label(DK.tr("Wskazówka: w „Ustawieniach AI Recepcjonistki” możesz zmienić tekst powitania, godziny dostępności i czas trwania wizyt.",
                                           "Tip: in “AI Receptionist settings” you can change the greeting, availability hours and visit duration."), size: 12, color: DK.text),
                            background: DK.blueSoft)
        ]
    }
}

// MARK: - Plans & billing

/// Plan picker + "limit reached" screen for the receptionist subscription.
final class ReceptionistPlansViewController: DKScreenViewController {

    private var plans: [ReceptionistAPI.Plan] = []
    private var usage: ReceptionistAPI.Usage?
    private var selectedPlanId: String?
    private var plansLoadFailed = false
    private var plansAreCached = false
    /// Real HTTP error when the backend answered with an error; nil for a
    /// genuine network failure ("No connection").
    private var plansErrorMessage: String?

    init() {
        super.init(nibName: nil, bundle: nil)
        title = DK.tr("Pakiet Recepcjonistki", "Receptionist Plan")
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        loadPlans()
    }

    private static func fetchPlans() async -> (plans: [ReceptionistAPI.Plan]?, errorMessage: String?) {
        do {
            return (try await ReceptionistAPI.shared.listPlans(), nil)
        } catch {
            return (nil, ReceptionistAPI.displayMessage(for: error))
        }
    }

    private func loadPlans() {
        Task { [weak self] in
            guard let self else { return }
            async let p = Self.fetchPlans()
            async let u = try? ReceptionistAPI.shared.usage()
            let (plansOutcome, usage) = await (p, u)
            let plans = plansOutcome.plans
            await MainActor.run {
                // Price/currency/minutes come from the backend by device
                // country. Offline fallback: only the cached plans for
                // THIS country — never another country's prices (the old
                // hardcoded BR catalogue showed R$ prices worldwide while
                // Stripe charged the local price). No cache = error state,
                // no prices and no payment buttons.
                if let plans, !plans.isEmpty {
                    self.plans = plans
                    self.plansLoadFailed = false
                    self.plansAreCached = false
                } else if let cached = ReceptionistAPI.cachedPlansForDeviceCountry() {
                    self.plans = cached
                    self.plansLoadFailed = false
                    self.plansAreCached = true
                } else {
                    self.plans = []
                    self.plansLoadFailed = true
                    self.plansAreCached = false
                }
                self.plansErrorMessage = plansOutcome.errorMessage
                self.usage = usage
                if let current = self.usage?.plan, current != "free",
                   let match = self.plans.first(where: { Self.samePlan($0.id, current) }) {
                    self.selectedPlanId = match.id
                } else if let first = self.plans.first {
                    self.selectedPlanId = first.id
                }
                self.rebuild()
            }
        }
    }

    override func buildContent() -> [UIView] {
        var views: [UIView] = []

        // Limit reached banner (jeśli dotyczy)
        if let usage, usage.allowed == false, usage.reason == "limit_reached" {
            views.append(limitReachedCard(usage))
        }

        // Header
        views.append(DKCard([
            DK.hstack([
                DKIconTile(symbol: "creditcard.circle.fill", size: 44, gradient: true),
                DK.vstack([
                    DK.label(DK.tr("Pakiet Recepcjonistki", "Receptionist Plan"), size: 18, weight: .bold),
                    DK.label(DK.tr("Abonament miesięczny — odnawia się automatycznie", "Monthly subscription — renews automatically"), size: 12, color: DK.muted)
                ], spacing: 2)
            ], spacing: 12)
        ], padding: 16))

        if plans.isEmpty {
            if plansLoadFailed {
                views.append(DKEmptyState(symbol: "wifi.slash", title: plansErrorMessage.map { "\($0). " + DK.tr("Nie udało się pobrać cen dla Twojego kraju.", "Could not load prices for your country.") } ?? DK.tr("Brak połączenia. Nie udało się pobrać cen dla Twojego kraju.", "No connection. Could not load prices for your country.")))
                let retry = DKButton(title: DK.tr("Spróbuj ponownie", "Try again"), symbol: "arrow.clockwise", style: .primary, height: 46, fontSize: 14)
                retry.onTap = { [weak self] in
                    self?.plansLoadFailed = false
                    self?.plansErrorMessage = nil
                    self?.rebuild()
                    self?.loadPlans()
                }
                views.append(retry)
            } else {
                views.append(DKEmptyState(symbol: "creditcard", title: DK.tr("Ładowanie planów…", "Loading plans…")))
            }
            return views
        }
        if plansAreCached {
            views.append(receptionistBox(
                DK.label(plansErrorMessage.map { "\($0) — " + DK.tr("pokazujemy ostatnie pobrane ceny dla Twojego kraju.", "showing the last prices loaded for your country.") } ?? DK.tr("Brak połączenia — pokazujemy ostatnie pobrane ceny dla Twojego kraju.", "Offline — showing the last prices loaded for your country."),
                         size: 11, color: DK.muted, alignment: .center),
                inset: 12, background: DK.soft
            ))
        }

        // Lista planów — wybór jednej opcji
        views.append(DK.label(DK.tr("Wybierz pakiet:", "Choose a plan:"), size: 15, weight: .bold))
        for plan in plans {
            views.append(planOptionCard(plan))
        }

        let priceSuffix = selectedPlanPriceText().map { " — \($0)" } ?? ""

        // 1. Stripe Card Subscription Button
        let payCardButton = DKButton(
            title: ServiceAppI18n.tr("pay_with_card") + priceSuffix,
            symbol: "creditcard.fill",
            style: .primary,
            height: 50,
            fontSize: 15
        )
        payCardButton.onTap = { [weak self] in self?.startCardCheckout() }

        views.append(DK.spacer(height: 6))
        views.append(payCardButton)
        // AI Receptionist is always a recurring monthly Stripe subscription; PIX is not offered.

        // Cancel option for an active subscription (same action as in Settings).
        let hasActiveSub = (usage?.allowed == true) && (usage?.plan != nil) && (usage?.plan != "free")
        if hasActiveSub, usage?.cancel_at_period_end == true {
            views.append(receptionistBox(
                DK.label(DK.tr("Subskrypcja jest anulowana — Recepcjonistka działa do końca opłaconego okresu.",
                               "Subscription cancelled — the Receptionist stays active until the end of the paid period."),
                         size: 11, color: DK.muted, alignment: .center),
                inset: 12, background: DK.soft
            ))
        } else if hasActiveSub {
            let cancelButton = DKButton(
                title: DK.tr("Anuluj subskrypcję", "Cancel subscription"),
                symbol: "xmark.circle", style: .danger, height: 44, fontSize: 13
            )
            cancelButton.onTap = { [weak self] in self?.confirmCancelSubscription() }
            views.append(cancelButton)
        }

        // Info
        views.append(receptionistBox(
            DK.label(DK.tr("Subskrypcja miesięczna kartą przez Stripe odnawia się automatycznie; możesz anulować w każdej chwili.",
                            "Monthly recurring subscription via Stripe card payment; cancel anytime."),
                     size: 11, color: DK.muted, alignment: .center),
            inset: 12, background: DK.soft
        ))
        return views
    }

    private func confirmCancelSubscription() {
        let alert = UIAlertController(
            title: DK.tr("Anulować subskrypcję?", "Cancel subscription?"),
            message: DK.tr("Recepcjonistka przestanie odbierać połączenia po zakończeniu opłaconego okresu.",
                           "The Receptionist will stop answering calls after the paid period ends."),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: DK.tr("Tak, anuluj", "Yes, cancel"), style: .destructive) { [weak self] _ in
            Task { [weak self] in
                let ok = (try? await ReceptionistAPI.shared.cancelSubscription()) ?? false
                await MainActor.run {
                    self?.toast(ok ? DK.tr("Subskrypcja anulowana (koniec okresu)", "Subscription cancelled (end of period)")
                                   : DK.tr("Nie udało się anulować", "Could not cancel"))
                    if ok { self?.loadPlans() }
                }
            }
        })
        alert.addAction(UIAlertAction(title: DK.tr("Nie", "No"), style: .cancel))
        present(alert, animated: true)
    }

    /// "scale" (catalogue) and "business" (legacy app/backend id) are one tier.
    private static func samePlan(_ a: String, _ b: String) -> Bool {
        func norm(_ id: String) -> String { id.lowercased() == "business" ? "scale" : id.lowercased() }
        return norm(a) == norm(b)
    }

    private func planOptionCard(_ plan: ReceptionistAPI.Plan) -> UIView {
        let isSelected = selectedPlanId == plan.id
        let isCurrent = usage?.plan.map { Self.samePlan(plan.id, $0) } ?? false

        let card = DKCard([
            DK.hstack([
                // Radio button
                DKIconTile(
                    symbol: isSelected ? "checkmark.circle.fill" : "circle",
                    tint: isSelected ? DK.blue : DK.muted,
                    background: isSelected ? DK.blueSoft : DK.soft,
                    size: 28
                ),
                DK.vstack([
                    DK.hstack([
                        DK.label(plan.name, size: 17, weight: .bold),
                        isCurrent ? DKBadge(DK.tr("Aktywny", "Current"), color: DK.green, background: DK.green.withAlphaComponent(0.12)) : UIView()
                    ], spacing: 6),
                    DK.label("\(plan.minutes) " + DK.tr("min rozmów / mies.", "call min / mo."), size: 13, color: DK.muted),
                    DK.label(plan.formattedPrice + "/" + DK.tr("mies.", "mo."), size: 15, weight: .bold, color: DK.blue)
                ], spacing: 4),
                UIView()
            ], spacing: 12)
        ], padding: 14)

        card.layer.borderWidth = isSelected ? 2 : 0
        card.layer.borderColor = isSelected ? DK.blue.cgColor : UIColor.clear.cgColor

        // Wrap in a tappable container
        let tap = UITapGestureRecognizer(target: self, action: #selector(planCardTapped(_:)))
        card.addGestureRecognizer(tap)
        card.isUserInteractionEnabled = true
        card.tag = plans.firstIndex(where: { $0.id == plan.id }) ?? 0
        return card
    }

    private func selectedPlanPriceText() -> String? {
        guard let id = selectedPlanId, let plan = plans.first(where: { $0.id == id }) else { return nil }
        return plan.formattedPrice + "/" + DK.tr("mies.", "mo.")
    }

    @objc private func planCardTapped(_ gesture: UITapGestureRecognizer) {
        guard let view = gesture.view, view.tag < plans.count else { return }
        selectedPlanId = plans[view.tag].id
        rebuild()
    }

    private func limitReachedCard(_ usage: ReceptionistAPI.Usage) -> UIView {
        DKCard([
            DK.label("⚠️ " + DK.tr("Limit minut wyczerpany", "Minute limit reached"), size: 17, weight: .bold),
            DK.label(DK.tr("Wykorzystałeś wszystkie minuty. Wykup wyższy pakiet lub poczekaj na nowy okres.",
                           "You have used all minutes. Buy a higher plan or wait for the new period."),
                     size: 13, color: DK.text)
        ], spacing: 12)
    }

    private func currentUserNameAndEmail() -> (name: String, email: String) {
        if let data = Helper.getUserData(),
           let user = (try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(data)) as? User {
            let full = [user.name, user.lastname].map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }.joined(separator: " ")
            return (full.isEmpty ? user.companyName : full, user.email)
        }
        return ("", "")
    }

    private func handleSubscriptionActivated() {
        // Payment done: demo/test data disappears right away; from now on
        // only real calls, bookings and contacts are shown.
        ReceptionistDemoStore.shared.purgeDemoData()
        toast(DK.tr("Subskrypcja aktywna ✅", "Subscription active ✅"))
        loadPlans()
        if !ReceptionistPrefs.forwardingConfigured {
            let alert = UIAlertController(
                title: "✅ " + DK.tr("Pakiet aktywny — ostatni krok", "Plan active — final step"),
                message: DK.tr("Skonfiguruj teraz wymagane przekierowanie połączeń krok po kroku, aby rozmowy przychodzące trafiały do Recepcjonistki AI.",
                               "Now complete the required call forwarding setup in 2 quick steps so incoming calls reach your AI Receptionist."),
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: DK.tr("Skonfiguruj krok po kroku →", "Set up step by step →"), style: .default) { [weak self] _ in
                self?.navigationController?.pushViewController(ReceptionistForwardingViewController(), animated: true)
            })
            alert.addAction(UIAlertAction(title: DK.tr("Później", "Later"), style: .cancel))
            present(alert, animated: true)
        }
    }

    private func startCardCheckout() {
        guard let planId = selectedPlanId else {
            toast(DK.tr("Wybierz pakiet", "Select a plan"))
            return
        }
        let (_, email) = currentUserNameAndEmail()
        LoadingView.cover()
        Task { [weak self] in
            guard let self else { return }
            do {
                guard let selectedPlan = self.plans.first(where: { $0.id == planId }),
                      let country = selectedPlan.country, !country.isEmpty else {
                    await MainActor.run {
                        LoadingView.hide()
                        self.toast(DK.tr("Nie można ustalić kraju i waluty wybranego pakietu. Odśwież cennik.",
                                         "Could not determine the selected plan's country and currency. Reload the prices."))
                    }
                    return
                }
                let paid = try await ReceptionistAPI.shared.subscribeNative(
                    plan: planId,
                    country: country,
                    expectedCurrency: selectedPlan.currencyCode,
                    email: email.isEmpty ? nil : email,
                    from: self
                )
                await MainActor.run {
                    LoadingView.hide()
                    if paid {
                        self.handleSubscriptionActivated()
                    } else {
                        self.toast(DK.tr("Płatność anulowana lub oczekuje na potwierdzenie",
                                         "Payment cancelled or awaiting confirmation"))
                    }
                }
            } catch {
                let nsError = error as NSError
                let detail = nsError.domain == "ReceptionistBilling"
                    ? nsError.localizedDescription : nil
                await MainActor.run {
                    LoadingView.hide()
                    self.toast(detail ?? DK.tr(
                        "Nie udało się uruchomić bezpiecznej płatności w aplikacji. Spróbuj ponownie.",
                        "Could not start secure in-app payment. Please try again."
                    ))
                }
            }
        }
    }

}

// MARK: - Centered Working Hours Popup (10% margin on every side + ServiceApp DesignKit palette & shadows)

final class ReceptionistWorkingHoursViewController: UIViewController {

    var onSave: (([ReceptionistDaySchedule]) -> Void)?

    private var schedule: [ReceptionistDaySchedule]

    private let backdrop = UIControl()
    private let popupCard = UIView()
    private var topMarginConstraint: NSLayoutConstraint?
    private var bottomMarginConstraint: NSLayoutConstraint?
    private var summaryBadgeLabel: UILabel?
    private var rowControls: [Int: (rowCard: UIView, dayLabel: UILabel, toggle: UISwitch, startBtn: UIButton, endBtn: UIButton, hoursStack: UIStackView, closedPill: UIView)] = [:]

    private var dayMeta: [(weekday: Int, name: String)] {
        [
            (2, DK.tr("Poniedziałek", "Monday")),
            (3, DK.tr("Wtorek", "Tuesday")),
            (4, DK.tr("Środa", "Wednesday")),
            (5, DK.tr("Czwartek", "Thursday")),
            (6, DK.tr("Piątek", "Friday")),
            (7, DK.tr("Sobota", "Saturday")),
            (1, DK.tr("Niedziela", "Sunday"))
        ]
    }

    init(schedule: [ReceptionistDaySchedule]) {
        self.schedule = schedule
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        buildPopupUI()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let vMargin = max(view.bounds.height * 0.10, view.safeAreaInsets.top + 12)
        topMarginConstraint?.constant = vMargin
        bottomMarginConstraint?.constant = -max(view.bounds.height * 0.10, view.safeAreaInsets.bottom + 12)
    }

    private func makeHourPill(_ hour: Int, tag: Int) -> UIButton {
        let btn = UIButton(type: .system)
        btn.setTitle(String(format: "%02d:00", hour), for: .normal)
        btn.setTitleColor(DK.blue, for: .normal)
        btn.titleLabel?.font = DK.font(11.5, .bold)
        btn.backgroundColor = DK.blueSoft
        btn.layer.cornerRadius = 13
        btn.layer.borderWidth = 1
        btn.layer.borderColor = DK.blueGlow.cgColor
        btn.layer.shadowColor = DK.blue.cgColor
        btn.layer.shadowOpacity = 0.14
        btn.layer.shadowRadius = 4
        btn.layer.shadowOffset = CGSize(width: 0, height: 2)
        btn.contentEdgeInsets = UIEdgeInsets(top: 4, left: 9, bottom: 4, right: 9)
        btn.tag = tag
        btn.addTarget(self, action: #selector(hourTapped(_:)), for: .touchUpInside)
        btn.translatesAutoresizingMaskIntoConstraints = false
        btn.heightAnchor.constraint(equalToConstant: 26).isActive = true
        return btn
    }

    private func buildPopupUI() {
        // Dimmed backdrop (tap outside to close)
        backdrop.backgroundColor = DK.ink.withAlphaComponent(0.45)
        backdrop.translatesAutoresizingMaskIntoConstraints = false
        backdrop.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        view.addSubview(backdrop)
        NSLayoutConstraint.activate([
            backdrop.topAnchor.constraint(equalTo: view.topAnchor),
            backdrop.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            backdrop.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            backdrop.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        // App-matching white DKCard popup with soft dark shadow & 10% margins on every side
        popupCard.backgroundColor = .white
        popupCard.layer.cornerRadius = 22
        popupCard.layer.borderWidth = 1
        popupCard.layer.borderColor = DK.tile.cgColor
        popupCard.layer.shadowColor = DK.rgb(0x101828).cgColor
        popupCard.layer.shadowOpacity = 0.16
        popupCard.layer.shadowRadius = 20
        popupCard.layer.shadowOffset = CGSize(width: 0, height: 10)
        popupCard.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(popupCard)

        let vMargin = UIScreen.main.bounds.height * 0.10
        let topC = popupCard.topAnchor.constraint(greaterThanOrEqualTo: view.topAnchor, constant: vMargin)
        let botC = popupCard.bottomAnchor.constraint(lessThanOrEqualTo: view.bottomAnchor, constant: -vMargin)
        self.topMarginConstraint = topC
        self.bottomMarginConstraint = botC

        NSLayoutConstraint.activate([
            // 10% margin on left + 10% margin on right -> 80% card width
            popupCard.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.80),
            popupCard.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            popupCard.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            topC,
            botC
        ])

        let container = UIStackView()
        container.axis = .vertical
        container.spacing = 8
        container.translatesAutoresizingMaskIntoConstraints = false
        popupCard.addSubview(container)
        NSLayoutConstraint.activate([
            container.topAnchor.constraint(equalTo: popupCard.topAnchor, constant: 16),
            container.leadingAnchor.constraint(equalTo: popupCard.leadingAnchor, constant: 14),
            container.trailingAnchor.constraint(equalTo: popupCard.trailingAnchor, constant: -14),
            container.bottomAnchor.constraint(equalTo: popupCard.bottomAnchor, constant: -16)
        ])

        // Header Row matching DesignKit cards
        let iconTile = DKIconTile(symbol: "clock.fill", size: 36, gradient: true)
        let titleLbl = DK.label(DK.tr("Godziny pracy", "Working hours"), size: 16, weight: .bold, color: DK.ink, lines: 1)

        let sumLbl = DK.label(ReceptionistPrefs.formatScheduleSummary(schedule), size: 11, weight: .semibold, color: DK.blue, lines: 1)
        sumLbl.adjustsFontSizeToFitWidth = true
        sumLbl.minimumScaleFactor = 0.8
        self.summaryBadgeLabel = sumLbl
        let sumPill = receptionistBox(sumLbl, inset: 3, horizontal: 8, background: DK.blueSoft, radius: 8)

        let titleCol = DK.vstack([titleLbl, sumPill], spacing: 3, alignment: .leading)

        let closeBtn = UIButton(type: .system)
        closeBtn.setImage(DK.symbol("xmark", size: 12, weight: .bold), for: .normal)
        closeBtn.tintColor = DK.muted
        closeBtn.backgroundColor = DK.tile
        closeBtn.layer.cornerRadius = 15
        closeBtn.layer.shadowColor = DK.rgb(0x101828).cgColor
        closeBtn.layer.shadowOpacity = 0.06
        closeBtn.layer.shadowRadius = 4
        closeBtn.layer.shadowOffset = CGSize(width: 0, height: 2)
        closeBtn.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            closeBtn.widthAnchor.constraint(equalToConstant: 30),
            closeBtn.heightAnchor.constraint(equalToConstant: 30)
        ])
        closeBtn.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)

        let headerRow = DK.hstack([iconTile, titleCol, DK.spacer(), closeBtn], spacing: 10, alignment: .center)
        container.addArrangedSubview(headerRow)
        container.addArrangedSubview(DK.separator())

        // 7 Compact Day Rows (DK.soft / DK.tile text backgrounds)
        let daysStack = UIStackView()
        daysStack.axis = .vertical
        daysStack.spacing = 5
        for meta in dayMeta {
            daysStack.addArrangedSubview(buildCompactDayRow(weekday: meta.weekday, name: meta.name))
        }
        container.addArrangedSubview(daysStack)
        container.setCustomSpacing(10, after: daysStack)

        // Bottom Buttons using DKButton with app button colors & shadows
        let cancelBtn = DKButton(title: DK.tr("Anuluj", "Cancel"), style: .outline, height: 42, fontSize: 13)
        cancelBtn.layer.shadowColor = DK.rgb(0x101828).cgColor
        cancelBtn.layer.shadowOpacity = 0.08
        cancelBtn.layer.shadowRadius = 6
        cancelBtn.layer.shadowOffset = CGSize(width: 0, height: 3)
        cancelBtn.onTap = { [weak self] in self?.closeTapped() }

        let saveBtn = DKButton(title: DK.tr("Zapisz", "Save"), symbol: "checkmark", style: .primary, height: 42, fontSize: 13)
        saveBtn.layer.shadowColor = DK.blue.cgColor
        saveBtn.layer.shadowOpacity = 0.28
        saveBtn.layer.shadowRadius = 8
        saveBtn.layer.shadowOffset = CGSize(width: 0, height: 4)
        saveBtn.onTap = { [weak self] in self?.saveTapped() }

        let actionRow = DK.hstack([cancelBtn, saveBtn], spacing: 10, distribution: .fillEqually)
        container.addArrangedSubview(actionRow)
    }

    private func buildCompactDayRow(weekday: Int, name: String) -> UIView {
        let entry = schedule.first(where: { $0.weekday == weekday })
            ?? ReceptionistDaySchedule(weekday: weekday, isOpen: false, startHour: 9, endHour: 18)

        let rowCard = UIView()
        rowCard.backgroundColor = entry.isOpen ? DK.soft : DK.tile.withAlphaComponent(0.65)
        rowCard.layer.cornerRadius = 12
        rowCard.layer.borderWidth = 1
        rowCard.layer.borderColor = (entry.isOpen ? DK.line : DK.tile).cgColor
        rowCard.translatesAutoresizingMaskIntoConstraints = false
        rowCard.heightAnchor.constraint(equalToConstant: 38).isActive = true

        let dayLbl = DK.label(name, size: 12.5, weight: .semibold, color: entry.isOpen ? DK.ink : DK.muted, lines: 1)
        dayLbl.adjustsFontSizeToFitWidth = true
        dayLbl.minimumScaleFactor = 0.78
        dayLbl.translatesAutoresizingMaskIntoConstraints = false
        dayLbl.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let startBtn = makeHourPill(entry.startHour, tag: weekday * 100 + 0)
        let dashLbl = DK.label("–", size: 11, weight: .bold, color: DK.muted, lines: 1)
        let endBtn = makeHourPill(entry.endHour, tag: weekday * 100 + 1)

        let hoursStack = DK.hstack([startBtn, dashLbl, endBtn], spacing: 4, alignment: .center)
        hoursStack.translatesAutoresizingMaskIntoConstraints = false
        hoursStack.isHidden = !entry.isOpen

        let closedText = DK.label(DK.tr("Zamknięte", "Closed"), size: 11, weight: .semibold, color: DK.muted, lines: 1)
        let closedPill = receptionistBox(closedText, inset: 3, horizontal: 8, background: .white, radius: 8)
        closedPill.translatesAutoresizingMaskIntoConstraints = false
        closedPill.isHidden = entry.isOpen

        let toggle = UISwitch()
        toggle.isOn = entry.isOpen
        toggle.onTintColor = DK.blue
        toggle.transform = CGAffineTransform(scaleX: 0.74, y: 0.74)
        toggle.tag = weekday
        toggle.addTarget(self, action: #selector(dayToggled(_:)), for: .valueChanged)
        toggle.translatesAutoresizingMaskIntoConstraints = false

        [dayLbl, hoursStack, closedPill, toggle].forEach { rowCard.addSubview($0) }
        NSLayoutConstraint.activate([
            dayLbl.leadingAnchor.constraint(equalTo: rowCard.leadingAnchor, constant: 10),
            dayLbl.centerYAnchor.constraint(equalTo: rowCard.centerYAnchor),
            dayLbl.trailingAnchor.constraint(lessThanOrEqualTo: hoursStack.leadingAnchor, constant: -4),

            toggle.trailingAnchor.constraint(equalTo: rowCard.trailingAnchor, constant: -6),
            toggle.centerYAnchor.constraint(equalTo: rowCard.centerYAnchor),

            hoursStack.trailingAnchor.constraint(equalTo: toggle.leadingAnchor, constant: -4),
            hoursStack.centerYAnchor.constraint(equalTo: rowCard.centerYAnchor),

            closedPill.trailingAnchor.constraint(equalTo: toggle.leadingAnchor, constant: -6),
            closedPill.centerYAnchor.constraint(equalTo: rowCard.centerYAnchor)
        ])

        rowControls[weekday] = (rowCard, dayLbl, toggle, startBtn, endBtn, hoursStack, closedPill)
        return rowCard
    }

    @objc private func dayToggled(_ sender: UISwitch) {
        let wd = sender.tag
        if let idx = schedule.firstIndex(where: { $0.weekday == wd }) {
            schedule[idx].isOpen = sender.isOn
        }
        if let ctrl = rowControls[wd] {
            ctrl.hoursStack.isHidden = !sender.isOn
            ctrl.closedPill.isHidden = sender.isOn
            ctrl.rowCard.backgroundColor = sender.isOn ? DK.soft : DK.tile.withAlphaComponent(0.65)
            ctrl.rowCard.layer.borderColor = (sender.isOn ? DK.line : DK.tile).cgColor
            ctrl.dayLabel.textColor = sender.isOn ? DK.ink : DK.muted
        }
        summaryBadgeLabel?.text = ReceptionistPrefs.formatScheduleSummary(schedule)
    }

    @objc private func hourTapped(_ sender: UIButton) {
        let wd = sender.tag / 100
        let isStart = (sender.tag % 100) == 0
        let title = isStart ? DK.tr("Godzina rozpoczęcia", "Start time") : DK.tr("Godzina zakończenia", "End time")
        let alert = UIAlertController(title: title, message: nil, preferredStyle: .actionSheet)
        for h in 0...23 {
            alert.addAction(UIAlertAction(title: String(format: "%02d:00", h), style: .default) { [weak self] _ in
                guard let self else { return }
                if let idx = self.schedule.firstIndex(where: { $0.weekday == wd }) {
                    if isStart {
                        self.schedule[idx].startHour = h
                        if self.schedule[idx].endHour <= h {
                            self.schedule[idx].endHour = min(23, h + 1)
                        }
                    } else {
                        self.schedule[idx].endHour = h
                    }
                    let updated = self.schedule[idx]
                    if let ctrl = self.rowControls[wd] {
                        ctrl.startBtn.setTitle(String(format: "%02d:00", updated.startHour), for: .normal)
                        ctrl.endBtn.setTitle(String(format: "%02d:00", updated.endHour), for: .normal)
                    }
                }
                self.summaryBadgeLabel?.text = ReceptionistPrefs.formatScheduleSummary(self.schedule)
            })
        }
        alert.addAction(UIAlertAction(title: DK.tr("Anuluj", "Cancel"), style: .cancel))
        if let pop = alert.popoverPresentationController {
            pop.sourceView = sender
            pop.sourceRect = sender.bounds
        }
        present(alert, animated: true)
    }

    @objc private func saveTapped() {
        onSave?(schedule)
        dismiss(animated: true)
    }

    @objc private func closeTapped() {
        dismiss(animated: true)
    }
}

// MARK: - Application Settings: Notification & Information Language

final class AppLanguageSettingsViewController: DKScreenViewController {

    var onLanguageSelected: ((String) -> Void)?

    init() {
        super.init(nibName: nil, bundle: nil)
        title = ServiceAppI18n.tr("app_settings_title")
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func buildContent() -> [UIView] {
        title = ServiceAppI18n.tr("app_settings_title")
        let selectedCode = ServiceAppI18n.currentLanguageCode

        let header = DKCard([
            DK.hstack([
                DKIconTile(symbol: "globe", size: 46, gradient: true),
                DK.vstack([
                    DK.label(ServiceAppI18n.tr("notif_lang_section"), size: 16, weight: .bold),
                    DK.label(ServiceAppI18n.tr("notif_lang_desc"), size: 12, color: DK.muted)
                ], spacing: 3)
            ], spacing: 12, alignment: .top)
        ], padding: 16)

        var rows: [UIView] = []
        for (idx, lang) in ServiceAppI18n.supportedLanguages.enumerated() {
            let isSelected = (lang.code == selectedCode)
            let row = DKRow(
                leading: DKIconTile(
                    symbol: isSelected ? "checkmark.circle.fill" : "circle",
                    tint: isSelected ? DK.blue : DK.muted,
                    background: isSelected ? DK.blueSoft : DK.soft,
                    size: 32
                ),
                title: lang.nativeName,
                subtitle: lang.englishName,
                trailingView: isSelected
                    ? DKBadge("✓", color: DK.blue, background: DK.blueSoft)
                    : UIView()
            )
            row.onTap = { [weak self] in
                self?.selectLanguage(lang.code)
            }
            rows.append(row)
            if idx < ServiceAppI18n.supportedLanguages.count - 1 {
                rows.append(DK.separator())
            }
        }

        return [header, DKCard(rows, spacing: 6)]
    }

    private func selectLanguage(_ code: String) {
        ServiceAppI18n.preferredNotificationLanguageCode = code
        // Sync preferred notification/info language to Receptionist backend if linked
        if ReceptionistAPI.shared.isLinked {
            Task {
                let current = try? await ReceptionistAPI.shared.getConfig()
                var cfg = ReceptionistPrefs.buildBackendConfig(base: current, greetingStyle: current?.greetingStyle ?? "company")
                cfg.factsText = (cfg.factsText ?? "") + "\nNotification & summary language: \(code)."
                try? await ReceptionistAPI.shared.saveConfig(cfg)
            }
        }
        rebuild()
        toast("\(ServiceAppI18n.tr("notif_lang_saved")) — \(ServiceAppI18n.currentLanguage.nativeName)")
        onLanguageSelected?(code)
    }
}
