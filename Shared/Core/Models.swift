import Foundation

// MARK: - Content (read-only, from slovo.sqlite)

struct Word: Identifiable, Hashable, Sendable {
    let id: Int
    let lang: TargetLanguage
    let lemma: String          // Russian: stressed (U+0301)
    let bare: String
    let pos: PartOfSpeech
    let level: CEFRLevel
    let freqRank: Int
    let topics: [Topic]
    let tr: String
    let en: String
    let translit: String
    let ipa: String?           // shown on the word screen
    let speakIPA: String?      // sent to the voice; nil = the voice reads the plain word (most words)
    let gender: String?
    let aspect: String?
    let partners: [String]
    let formsJSON: String?
    let essential: Bool
    let emoji: String?

    func translation(_ lang: TranslationLanguage) -> String { lang == .tr ? tr : en }
}

struct Example: Identifiable, Hashable, Sendable {
    let id: Int
    let wordID: Int
    let order: Int
    let text: String           // sentence in the target language (Russian: stressed)
    let translit: String
    let tr: String
    let en: String
    let ipa: [IPASpan]

    func translation(_ lang: TranslationLanguage) -> String { lang == .tr ? tr : en }
}

/// IPA for a word inside an accent-free sentence: [start, length] in UTF-16 units.
struct IPASpan: Hashable, Sendable {
    let start: Int
    let length: Int
    let ipa: String
}

enum PartOfSpeech: String, Sendable {
    case verb, noun, adj, other

    var title: String { title(.tr) }

    func title(_ lang: TranslationLanguage) -> String {
        switch self {
        case .verb: lang.text("fiil", "verb")
        case .noun: lang.text("isim", "noun")
        case .adj: lang.text("sıfat", "adjective")
        case .other: lang.text("zarf / diğer", "adverb / other")
        }
    }
}

enum CEFRLevel: String, CaseIterable, Codable, Sendable, Comparable {
    case a1 = "A1", a2 = "A2", b1 = "B1", b2 = "B2", c1 = "C1", c2 = "C2"

    var rank: Int { Self.allCases.firstIndex(of: self)! }
    static func < (l: Self, r: Self) -> Bool { l.rank < r.rank }

    var title: String {
        switch self {
        case .a1: "Başlangıç"
        case .a2: "Temel"
        case .b1: "Orta"
        case .b2: "Orta üstü"
        case .c1: "İleri"
        case .c2: "Ustalık"
        }
    }

    var detail: String {
        switch self {
        case .a1: "Temel ifadeler ve sık kelimeler"
        case .a2: "Basit sohbetler ve günlük konular"
        case .b1: "İş, seyahat ve gündelik iletişim"
        case .b2: "Karmaşık tartışmalar, nüanslı ifadeler"
        case .c1: "Gelişmiş kelime dağarcığı, ince anlamlar"
        case .c2: "Ana dile yakın akıcılık"
        }
    }
}

enum Topic: String, CaseIterable, Codable, Sendable {
    case daily, food, travel, work, home, family, emotions, nature, city, health, time, study
    case shopping, sports, music, tech, body, clothes, weather, communication, culture, people, animals, numbers

    var title: String {
        switch self {
        case .daily: "Günlük hayat"
        case .food: "Yemek & içecek"
        case .travel: "Seyahat"
        case .work: "İş"
        case .home: "Ev"
        case .family: "Aile"
        case .emotions: "Duygular"
        case .nature: "Doğa"
        case .city: "Şehir"
        case .health: "Sağlık"
        case .time: "Zaman"
        case .study: "Eğitim"
        case .shopping: "Alışveriş"
        case .sports: "Spor"
        case .music: "Müzik"
        case .tech: "Teknoloji"
        case .body: "Vücut"
        case .clothes: "Giyim"
        case .weather: "Hava durumu"
        case .communication: "İletişim"
        case .culture: "Kültür & sanat"
        case .people: "İnsanlar"
        case .animals: "Hayvanlar"
        case .numbers: "Sayılar"
        }
    }

    var emoji: String {
        switch self {
        case .daily: "☀️"
        case .food: "🍲"
        case .travel: "✈️"
        case .work: "💼"
        case .home: "🏠"
        case .family: "👨‍👩‍👧"
        case .emotions: "💛"
        case .nature: "🌿"
        case .city: "🏙️"
        case .health: "🩺"
        case .time: "⏰"
        case .study: "🎓"
        case .shopping: "🛍️"
        case .sports: "⚽️"
        case .music: "🎵"
        case .tech: "💻"
        case .body: "🫀"
        case .clothes: "🧥"
        case .weather: "🌦️"
        case .communication: "💬"
        case .culture: "🎭"
        case .people: "🧑"
        case .animals: "🐾"
        case .numbers: "🔢"
        }
    }
}

enum Goal: String, CaseIterable, Codable, Sendable {
    case travel, work, study, personal, abroad, culture, growth

    var title: String {
        switch self {
        case .travel: "Seyahat"
        case .work: "İş"
        case .study: "Eğitim"
        case .personal: "Kişisel"
        case .abroad: "Yurt dışında yaşam"
        case .culture: "Kültür"
        case .growth: "Kişisel gelişim"
        }
    }

    var subtitle: String {
        switch self {
        case .travel: "Turizm ve keşif"
        case .work: "Kariyer ve iş hayatı"
        case .study: "Okul ve araştırma"
        case .personal: "Aile, arkadaşlar, ilişkiler"
        case .abroad: "Göç ve taşınma"
        case .culture: "Film, kitap, müzik"
        case .growth: "Zihni çalıştırmak"
        }
    }

    var emoji: String {
        switch self {
        case .travel: "✈️"
        case .work: "💼"
        case .study: "🎓"
        case .personal: "❤️"
        case .abroad: "🏡"
        case .culture: "🎬"
        case .growth: "🧠"
        }
    }

    /// Topics a goal pulls forward in the word queue.
    var topics: [Topic] {
        switch self {
        case .travel: [.travel, .city, .food]
        case .work: [.work, .communication, .tech]
        case .study: [.study, .time, .numbers]
        case .personal: [.family, .emotions, .people]
        case .abroad: [.home, .shopping, .health, .city]
        case .culture: [.culture, .music]
        case .growth: [.study, .emotions, .health]
        }
    }
}

/// The language being learned.
enum TargetLanguage: String, CaseIterable, Codable, Sendable {
    case ru, en, de, fr, es, it

    var nativeName: String {
        switch self {
        case .ru: "Русский"
        case .en: "English"
        case .de: "Deutsch"
        case .fr: "Français"
        case .es: "Español"
        case .it: "Italiano"
        }
    }

    func name(in lang: TranslationLanguage) -> String {
        guard lang == .en else { return turkishName }
        switch self {
        case .ru: return "Russian"
        case .en: return "English"
        case .de: return "German"
        case .fr: return "French"
        case .es: return "Spanish"
        case .it: return "Italian"
        }
    }

    var turkishName: String {
        switch self {
        case .ru: "Rusça"
        case .en: "İngilizce"
        case .de: "Almanca"
        case .fr: "Fransızca"
        case .es: "İspanyolca"
        case .it: "İtalyanca"
        }
    }

    var flag: String {
        switch self {
        case .ru: "🇷🇺"
        case .en: "🇬🇧"
        case .de: "🇩🇪"
        case .fr: "🇫🇷"
        case .es: "🇪🇸"
        case .it: "🇮🇹"
        }
    }

    var code: String { rawValue.uppercased() }

    /// BCP-47 prefix used to pick speech voices.
    var voiceLanguage: String {
        switch self {
        case .ru: "ru"
        case .en: "en"
        case .de: "de"
        case .fr: "fr"
        case .es: "es"
        case .it: "it"
        }
    }

    var defaultVoiceLocale: String {
        switch self {
        case .ru: "ru-RU"
        case .en: "en-GB"
        case .de: "de-DE"
        case .fr: "fr-FR"
        case .es: "es-ES"
        case .it: "it-IT"
        }
    }

    /// Non-Latin script: show a Latin transliteration.
    var hasTranslit: Bool { self == .ru }
    /// Stress marks and IPA-based stress correction exist only for Russian.
    var hasStress: Bool { self == .ru }
}

enum TranslationLanguage: String, CaseIterable, Codable, Sendable {
    case tr, en

    var title: String { self == .tr ? "Türkçe" : "English" }
    var flag: String { self == .tr ? "🇹🇷" : "🇬🇧" }
    var code: String { rawValue.uppercased() }

    /// Widgets speak the chosen translation language: every label on them goes through this.
    func text(_ tr: String, _ en: String) -> String { self == .tr ? tr : en }
}

// MARK: - Learning state

enum WordStatus: String, Codable, Sendable, CaseIterable {
    case learning, almost, known

    var title: String { title(.tr) }

    func title(_ lang: TranslationLanguage) -> String {
        switch self {
        case .learning: lang.text("Öğreniyorum", "Learning")
        case .almost: lang.text("Neredeyse", "Almost")
        case .known: lang.text("Öğrendim", "Learned")
        }
    }

    var symbol: String {
        switch self {
        case .learning: "arrow.counterclockwise"
        case .almost: "circle.dotted"
        case .known: "checkmark.circle"
        }
    }

    /// Days until the word comes back for review the first time it gets this status
    /// (`Engine.nextInterval` grows "Neredeyse" from there).
    var reviewDays: Double? {
        switch self {
        case .learning: 1
        case .almost: 3
        case .known: nil
        }
    }
}

/// Short text for a review interval in days: "yarın", "3 gün", "2 hafta", "2 ay" (or "tomorrow", "3 days"…).
func intervalText(_ days: Double, _ lang: TranslationLanguage = .tr) -> String {
    func unit(_ n: Int, _ tr: String, _ en: String) -> String { lang.text("\(n) \(tr)", "\(n) \(en)\(n == 1 ? "" : "s")") }
    switch days {
    case ..<0.95: return unit(max(Int((days * 24).rounded()), 1), "saat", "hour")
    case ..<1.5: return lang.text("yarın", "tomorrow")
    case ..<14: return unit(Int(days.rounded()), "gün", "day")
    case ..<60: return unit(Int((days / 7).rounded()), "hafta", "week")
    default: return unit(Int((days / 30).rounded()), "ay", "month")
    }
}

/// A short moment on the widget after a status tap: "Öğrendin!" for a learned word, otherwise a note of when
/// the word comes back.
struct Celebration: Codable, Sendable, Hashable {
    enum Kind: String, Codable, Sendable { case known, almost, learning, later }

    var wordID: Int
    var until: Date
    var total: Int          // learned words in that language, including this one
    var kind: Kind? = nil   // nil: saved before kinds existed = known
    var gapDays: Double? = nil

    var isKnown: Bool { (kind ?? .known) == .known }

    /// Round numbers that get their own message.
    static let milestones = [5, 10, 25, 50, 75, 100, 150, 200, 250, 300, 400, 500, 750, 1000, 1500, 2000, 3000]
    var isMilestone: Bool { Self.milestones.contains(total) }
}

struct WordProgress: Codable, Sendable, Hashable {
    var status: WordStatus
    var updated: Date
    var nextReview: Date?
    /// Days between the last two reviews; "Neredeyse" multiplies it (3 → 7 → 16 → 37 → 85 days).
    var interval: Double? = nil
}

/// One question on the quiz widget.
struct QuizRound: Codable, Sendable, Hashable {
    enum Mode: Sendable { case meaning, recall, listen }

    var wordID: Int
    var recall: Bool            // false: target word → meaning; true: meaning → target word
    var options: [Int]          // word IDs, the answer included
    var listen: Bool? = nil     // hear the word (speaker button) → meaning

    init(wordID: Int, mode: Mode, options: [Int]) {
        self.wordID = wordID
        self.recall = mode == .recall
        self.listen = mode == .listen ? true : nil
        self.options = options
    }

    var mode: Mode { listen == true ? .listen : (recall ? .recall : .meaning) }
}

/// The quiz widget's state: the question, the answer once tapped, and the question after it.
struct WidgetQuiz: Codable, Sendable, Hashable {
    var round: QuizRound
    var picked: Int? = nil
    var feedbackUntil: Date? = nil
    var demoted = false         // the answer was wrong and a learned word went back to review
    var upcoming: QuizRound? = nil
}

struct HistoryItem: Codable, Sendable, Hashable, Identifiable {
    var wordID: Int
    var date: Date
    var id: String { "\(wordID)-\(date.timeIntervalSince1970)" }
}

/// A user word list ("My Lists"). Lists can feed a widget instead of the daily picks.
struct WordList: Codable, Sendable, Hashable, Identifiable {
    var id: String = UUID().uuidString
    var name: String
    var icon: String                         // emoji
    var lang: TargetLanguage
    var wordIDs: [Int]
    var created: Date = .now
}

/// Where a list-driven widget is in its list.
struct ListCursor: Codable, Sendable, Hashable {
    var index: Int
    var since: Date
}

/// Everything the app and the widget share, stored as one JSON file in the App Group.
struct LearningState: Codable, Sendable {
    var progress: [Int: WordProgress] = [:]
    var history: [HistoryItem] = []          // newest first, capped
    var currentWordID: Int?
    var currentSince: Date = .distantPast
    var revealed = false                     // quiz mode: translation shown for the current word
    var revealedWord: Int?                   // quiz mode: last word revealed from any widget
    var reminderWords: [Int] = []            // "Set reminder" pool, newest first
    var reminderDates: [Int: Date] = [:]     // when each reminder was set
    var lastSpoken: String?                  // for "slower on second tap"
    var lastSpokenAt: Date?
    var lists: [WordList] = []
    var listCursors: [String: ListCursor] = [:]
    var quizAnswered = 0
    var quizCorrect = 0
    var seenTips: [String: Bool] = [:]       // one-time hints (e.g. history swipe)
    var later: [Int: Date] = [:]             // "Show later" from the widget: word comes back after this date
    var celebration: Celebration?            // widget shows "Öğrendin!" until this ends
    var pickCount = 0                        // words picked so far (reviews come on every third)
    var widgetQuiz: WidgetQuiz?
    var quizStreak = 0                       // correct answers in a row on the quiz widget
    var quizBest = 0
    var quizSeen: [Int: Date] = [:]          // last time each word was asked on the quiz widget
    var quizRetry: [Int: Int] = [:]          // missed word → ask again once quizAnswered reaches this
    var quizDay: String?                     // the day quizToday counts ("2026-11-30")
    var checkedAt: [Int: Date] = [:]         // last time a learned word came back on the widget as a check
    var engaged: [Int: Date] = [:]           // last time the user tapped something on a word (status, speak, reveal…)
    var quizToday = 0
    var quizKey: String?                     // language + level the quiz was made for; a change resets it

    var knownIDs: Set<Int> { Set(progress.filter { $0.value.status == .known }.map(\.key)) }

    init() {}

    // Tolerant decoding: fields added in later versions get defaults instead of wiping progress.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func v<T: Decodable>(_ key: CodingKeys, _ fallback: T) -> T { (try? c.decodeIfPresent(T.self, forKey: key)) ?? fallback }
        progress = v(.progress, [:])
        history = v(.history, [])
        currentWordID = try? c.decodeIfPresent(Int.self, forKey: .currentWordID)
        currentSince = v(.currentSince, .distantPast)
        revealed = v(.revealed, false)
        revealedWord = try? c.decodeIfPresent(Int.self, forKey: .revealedWord)
        reminderWords = v(.reminderWords, [])
        reminderDates = v(.reminderDates, [:])
        lastSpoken = try? c.decodeIfPresent(String.self, forKey: .lastSpoken)
        lastSpokenAt = try? c.decodeIfPresent(Date.self, forKey: .lastSpokenAt)
        lists = v(.lists, [])
        listCursors = v(.listCursors, [:])
        quizAnswered = v(.quizAnswered, 0)
        quizCorrect = v(.quizCorrect, 0)
        seenTips = v(.seenTips, [:])
        later = v(.later, [:])
        celebration = try? c.decodeIfPresent(Celebration.self, forKey: .celebration)
        pickCount = v(.pickCount, 0)
        widgetQuiz = try? c.decodeIfPresent(WidgetQuiz.self, forKey: .widgetQuiz)
        quizStreak = v(.quizStreak, 0)
        quizBest = v(.quizBest, 0)
        quizSeen = v(.quizSeen, [:])
        quizRetry = v(.quizRetry, [:])
        quizDay = try? c.decodeIfPresent(String.self, forKey: .quizDay)
        quizToday = v(.quizToday, 0)
        quizKey = try? c.decodeIfPresent(String.self, forKey: .quizKey)
        checkedAt = v(.checkedAt, [:])
        engaged = v(.engaged, [:])
    }
}
