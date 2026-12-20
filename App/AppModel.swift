import SwiftUI
import WidgetKit

@MainActor
@Observable
final class AppModel {
    var settings: SlovoSettings {
        didSet {
            guard settings != oldValue else { return }
            // Record which language and level the current quiz belongs to before the new settings are saved
            // (the widget may reload first); a missing key would otherwise make the change look like a first run.
            let oldKey = WidgetQuizEngine.key(oldValue)
            Store.updateState { if $0.quizKey == nil { $0.quizKey = oldKey } }
            Store.saveSettings(settings)
            if settings.target != oldValue.target, settings.target == .en, settings.translation == .en {
                settings.translation = .tr
            }
            if settings.level != oldValue.level || settings.interests != oldValue.interests
                || settings.goals != oldValue.goals || settings.target != oldValue.target {
                // A new level or new interests should show up right away.
                Engine.next()
            }
            if settings.level != oldValue.level || settings.target != oldValue.target {
                // The quizzes start over for the new language or level (see WidgetQuizEngine.resolve).
                let settings = settings
                Store.updateState { WidgetQuizEngine.resolve(&$0, settings: settings) }
            }
            refresh()
            ReminderScheduler.reschedule()
        }
    }
    var state: LearningState
    var current: Word?
    var detailWord: Word?

    init() {
        let saved = Store.settings()
        let key = WidgetQuizEngine.key(saved)
        Store.updateState { if $0.quizKey == nil { $0.quizKey = key } }
        settings = saved
        state = Store.state()
        current = Engine.current()
        state = Store.state()
    }

    func refresh() {
        current = Engine.current()
        state = Store.state()
    }

    // MARK: Actions

    func mark(_ word: Word, _ status: WordStatus) {
        let previous = state.progress[word.id]?.status
        if previous == status {
            Engine.unmark(word.id)
        } else {
            Engine.mark(word.id, as: status)
        }
        if status == .known && previous != .known { Feedback.learned() } else { Feedback.tap() }
        refresh()
        ReminderScheduler.reschedule()
    }

    func next() {
        Engine.next()
        UISelectionFeedbackGenerator().selectionChanged()
        refresh()
    }

    func toggleReminder(_ word: Word) -> Bool {
        let on = Engine.toggleReminder(word.id)
        refresh()
        if on && !settings.remindersEnabled { settings.remindersEnabled = true }
        ReminderScheduler.reschedule()
        return on
    }

    func speak(_ word: Word) { Task { await Speaker.shared.speak(word: word) } }
    func speak(_ example: Example) { Task { await Speaker.shared.speak(example: example) } }

    func show(_ word: Word) {
        Engine.show(word.id)
        refresh()
    }

    /// After a backup was restored: take settings and progress from the store again.
    func reloadAfterRestore() {
        settings = Store.settings()
        refresh()
        ReminderScheduler.reschedule()
    }

    func resetKnowledge() {
        Store.resetLearning()
        refresh()
        ReminderScheduler.reschedule()
    }

    // MARK: Derived

    func status(_ word: Word) -> WordStatus? { state.progress[word.id]?.status }

    var lang: TranslationLanguage { settings.shownTranslation }

    var knownWords: [Word] {
        state.progress
            .filter { $0.value.status == .known }
            .sorted { $0.value.updated > $1.value.updated }
            .compactMap { ContentDB.shared.word($0.key) }
            .filter { $0.lang == settings.target }
    }

    var historyWords: [(word: Word, date: Date)] {
        state.history.compactMap { item in ContentDB.shared.word(item.wordID).map { ($0, item.date) } }
            .filter { $0.word.lang == settings.target }
    }

    var reminderWords: [Word] {
        state.reminderWords.compactMap(ContentDB.shared.word).filter { $0.lang == settings.target }
    }

    var targetWords: [Word] { ContentDB.shared.words(in: settings.target) }

    var essentials: [Word] { targetWords.filter(\.essential) }

    func cardModel(for word: Word) -> CardModel {
        CardModel(word: word, settings: settings, revealed: state.revealed || word.id != state.currentWordID,
                  status: status(word))
    }
}
