import AppIntents
import WidgetKit

/// Speaker buttons. As an AudioPlaybackIntent compiled into both targets, the system runs it
/// in the app process in the background: the voice plays without the app coming to the front.
struct SpeakIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "Seslendir"
    static let isDiscoverable = false
    static let openAppWhenRun = false

    @Parameter(title: "Kelime") var wordID: Int
    /// -1 speaks the word itself, otherwise the example with this order.
    @Parameter(title: "Örnek") var exampleOrder: Int

    init() {}
    init(wordID: Int, exampleOrder: Int = -1) {
        self.wordID = wordID
        self.exampleOrder = exampleOrder
    }

    /// Waits until the voice finishes, so iOS keeps the app's audio permission for the whole utterance.
    /// The widget ignores taps while an intent runs; Speaker's watchdog ends the wait after 2 s when
    /// speech never starts, so a stuck voice can no longer freeze the widget.
    @MainActor
    func perform() async throws -> some IntentResult {
        Speaker.shared.cancelIdle()
        SpeechLog.add("SpeakIntent begin word=\(wordID) example=\(exampleOrder)")
        defer { SpeechLog.add("SpeakIntent return") }
        guard let word = ContentDB.shared.word(wordID) else { return .result() }
        Engine.engage(wordID)
        if exampleOrder >= 0, let example = ContentDB.shared.examples(for: wordID).first(where: { $0.order == exampleOrder }) {
            await Speaker.shared.speak(example: example, until: .finished)
        } else {
            await Speaker.shared.speak(word: word, until: .finished)
        }
        return .result()
    }
}

/// Refresh button: next word, without opening the app.
struct NextWordIntent: AppIntent {
    static let title: LocalizedStringResource = "Sonraki kelime"
    static let isDiscoverable = false
    static let openAppWhenRun = false

    /// Empty for the daily picks, otherwise the list this widget shows.
    @Parameter(title: "Liste") var listID: String

    init() { listID = "" }
    init(listID: String?) { self.listID = listID ?? "" }

    func perform() async throws -> some IntentResult {
        if listID.isEmpty { Engine.next() } else { Engine.nextInList(listID) }
        return .result()
    }
}

/// "Show later" button: this word goes away now and comes back within about a day.
struct LaterIntent: AppIntent {
    static let title: LocalizedStringResource = "Sonra göster"
    static let isDiscoverable = false
    static let openAppWhenRun = false

    @Parameter(title: "Kelime") var wordID: Int
    /// Empty for the daily picks, otherwise the list this widget shows (lists just move on).
    @Parameter(title: "Liste") var listID: String

    init() { wordID = 0; listID = "" }
    init(wordID: Int, listID: String?) {
        self.wordID = wordID
        self.listID = listID ?? ""
    }

    func perform() async throws -> some IntentResult {
        if listID.isEmpty { Engine.later(wordID) } else { Engine.nextInList(listID) }
        return .result()
    }
}

/// Learning / Almost / Learned buttons on the large widget, and the ✓ button.
struct MarkWordIntent: AppIntent {
    static let title: LocalizedStringResource = "Kelimeyi işaretle"
    static let isDiscoverable = false
    static let openAppWhenRun = false

    @Parameter(title: "Kelime") var wordID: Int
    @Parameter(title: "Durum") var status: String
    /// Set by the ✓ button on a list widget: after marking, the list moves on.
    @Parameter(title: "Liste") var listID: String

    init() { listID = "" }
    init(wordID: Int, status: WordStatus, listID: String? = nil) {
        self.wordID = wordID
        self.status = status.rawValue
        self.listID = listID ?? ""
    }

    func perform() async throws -> some IntentResult {
        if let s = WordStatus(rawValue: status) { Engine.mark(wordID, as: s) }
        if !listID.isEmpty { Engine.nextInList(listID) }
        return .result()
    }
}

/// Quiz mode: tap to show the hidden translation.
struct RevealIntent: AppIntent {
    static let title: LocalizedStringResource = "Çeviriyi göster"
    static let isDiscoverable = false
    static let openAppWhenRun = false

    @Parameter(title: "Kelime") var wordID: Int

    init() { wordID = 0 }
    init(wordID: Int) { self.wordID = wordID }

    func perform() async throws -> some IntentResult {
        Engine.reveal(wordID)
        return .result()
    }
}

/// Quiz widget: an answer option.
struct QuizAnswerIntent: AppIntent {
    static let title: LocalizedStringResource = "Quiz cevabı"
    static let isDiscoverable = false
    static let openAppWhenRun = false

    @Parameter(title: "Soru") var questionID: Int
    @Parameter(title: "Cevap") var optionID: Int

    init() { questionID = 0; optionID = 0 }
    init(questionID: Int, optionID: Int) {
        self.questionID = questionID
        self.optionID = optionID
    }

    func perform() async throws -> some IntentResult {
        WidgetQuizEngine.answer(questionID: questionID, optionID: optionID)
        return .result()
    }
}

/// Quiz widget: skip the question, or go on right away after an answer.
struct QuizNextIntent: AppIntent {
    static let title: LocalizedStringResource = "Sonraki soru"
    static let isDiscoverable = false
    static let openAppWhenRun = false

    func perform() async throws -> some IntentResult {
        WidgetQuizEngine.next()
        return .result()
    }
}

enum DeepLink {
    static func word(_ id: Int) -> URL { URL(string: "slovo://word/\(id)")! }

    static func wordID(from url: URL) -> Int? {
        guard url.scheme == "slovo", url.host == "word" else { return nil }
        return Int(url.lastPathComponent)
    }
}
