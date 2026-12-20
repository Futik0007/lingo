import Foundation

enum AppearanceMode: String, CaseIterable, Codable, Sendable {
    case system, light, dark

    var title: String {
        switch self {
        case .system: "Sistem"
        case .light: "Açık"
        case .dark: "Koyu"
        }
    }
}

enum WidgetStyle: String, CaseIterable, Codable, Sendable {
    case cool, minimal

    var title: String { self == .cool ? "Canlı" : "Sade" }
}

enum LanguageSymbol: String, CaseIterable, Codable, Sendable {
    case code, flag

    var title: String { self == .code ? "Kod" : "Bayrak" }
}

enum SpeechRate: String, CaseIterable, Codable, Sendable {
    case slow, normal, fast

    var title: String {
        switch self {
        case .slow: "Yavaş"
        case .normal: "Normal"
        case .fast: "Hızlı"
        }
    }

    var multiplier: Float {
        switch self {
        case .slow: 0.7
        case .normal: 0.92
        case .fast: 1.1
        }
    }
}

enum SpeechPitch: String, CaseIterable, Codable, Sendable {
    case low, normal, high

    var title: String {
        switch self {
        case .low: "Düşük"
        case .normal: "Normal"
        case .high: "Yüksek"
        }
    }

    var value: Float {
        switch self {
        case .low: 0.85
        case .normal: 1.0
        case .high: 1.15
        }
    }
}

struct SlovoSettings: Codable, Sendable, Equatable {
    // Learning
    var target: TargetLanguage = .ru
    var translation: TranslationLanguage = .tr
    var level: CEFRLevel = .a2
    var goals: [Goal] = [.travel, .personal]
    var interests: [Topic] = [.food, .travel, .daily]

    // Appearance
    var appearance: AppearanceMode = .system

    // Voice
    var voiceID: String?                       // legacy, Russian only
    var voiceByLanguage: [String: String] = [:]
    var rate: SpeechRate = .normal
    var pitch: SpeechPitch = .normal
    var slowerOnSecondTap = true
    var stressCorrection = true            // speak with IPA built from the stress marks
    var soundEffects = true

    // Reminders
    var remindersEnabled = false
    var remindersPerDay = 5
    var reminderStartMinutes = 10 * 60
    var reminderEndMinutes = 20 * 60

    // Widget
    var showFlags = true
    var widgetStyle: WidgetStyle = .cool
    var widgetAppearance: AppearanceMode = .system
    var refreshHours = 8
    var languageSymbol: LanguageSymbol = .flag
    var boldFont = false
    var showTranslit = true
    var showStressMarks = true
    var quizMode = false                   // hide translation until tapped

    static let refreshOptions = [4, 8, 12, 24]

    init() {}

    // Tolerant decoding: new settings get their defaults instead of wiping the file.
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func v<T: Decodable>(_ key: CodingKeys, _ fallback: T) -> T { (try? c.decodeIfPresent(T.self, forKey: key)) ?? fallback }
        target = v(.target, target)
        translation = v(.translation, translation)
        voiceByLanguage = v(.voiceByLanguage, voiceByLanguage)
        level = v(.level, level)
        goals = v(.goals, goals)
        interests = v(.interests, interests)
        appearance = v(.appearance, appearance)
        voiceID = (try? c.decodeIfPresent(String.self, forKey: .voiceID)) ?? nil
        rate = v(.rate, rate)
        pitch = v(.pitch, pitch)
        slowerOnSecondTap = v(.slowerOnSecondTap, slowerOnSecondTap)
        stressCorrection = v(.stressCorrection, stressCorrection)
        soundEffects = v(.soundEffects, soundEffects)
        remindersEnabled = v(.remindersEnabled, remindersEnabled)
        remindersPerDay = v(.remindersPerDay, remindersPerDay)
        reminderStartMinutes = v(.reminderStartMinutes, reminderStartMinutes)
        reminderEndMinutes = v(.reminderEndMinutes, reminderEndMinutes)
        showFlags = v(.showFlags, showFlags)
        widgetStyle = v(.widgetStyle, widgetStyle)
        widgetAppearance = v(.widgetAppearance, widgetAppearance)
        refreshHours = v(.refreshHours, refreshHours)
        languageSymbol = v(.languageSymbol, languageSymbol)
        boldFont = v(.boldFont, boldFont)
        showTranslit = v(.showTranslit, showTranslit)
        showStressMarks = v(.showStressMarks, showStressMarks)
        quizMode = v(.quizMode, quizMode)
    }

    /// Translation shown next to a word: never the language being learned.
    var shownTranslation: TranslationLanguage {
        target == .en && translation == .en ? .tr : translation
    }

    func voiceID(for lang: TargetLanguage) -> String? {
        voiceByLanguage[lang.rawValue] ?? (lang == .ru ? voiceID : nil)
    }

    /// Topic weights for the word queue: interests count double, goals add their topics.
    var topicWeights: [Topic: Double] {
        var w: [Topic: Double] = [:]
        for t in interests { w[t, default: 0] += 2 }
        for g in goals { for t in g.topics { w[t, default: 0] += 1 } }
        return w
    }
}
