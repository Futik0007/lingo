import Foundation
import WidgetKit

/// Picks which word to show and keeps the shared learning state moving.
/// One rule: the word changes every `refreshHours`, or right away on refresh / Learned.
enum Engine {
    static var db: ContentDB { .shared }

    // MARK: Queries

    /// The word on screen now, advancing first if its time slot has passed.
    @discardableResult
    static func current(now: Date = .now) -> Word? {
        let settings = Store.settings()
        let id: Int? = Store.updateState { state in
            resolve(&state, now: now, settings: settings)
            return state.currentWordID
        }
        return id.flatMap(db.word)
    }

    /// The current word plus the words that will follow at each future slot (for widget timelines).
    static func schedule(now: Date = .now, slots: Int) -> [(date: Date, word: Word, revealed: Bool)] {
        let settings = Store.settings()
        var state = Store.updateState { state in
            resolve(&state, now: now, settings: settings)
            return state
        }
        guard let firstID = state.currentWordID, let first = db.word(firstID) else { return [] }
        var result = [(date: now, word: first, revealed: state.revealed)]
        var slotStart = state.currentSince
        for _ in 0..<slots {
            slotStart = slotStart.addingTimeInterval(interval(settings))
            advance(&state, now: slotStart, settings: settings)
            if let id = state.currentWordID, let w = db.word(id) {
                result.append((date: slotStart, word: w, revealed: false))
            }
        }
        return result
    }

    static func status(of wordID: Int) -> WordStatus? { Store.state().progress[wordID]?.status }

    // MARK: Actions (called from buttons in the app and the widget)

    static func next(now: Date = .now) {
        let settings = Store.settings()
        Store.updateState { advance(&$0, now: now, settings: settings) }
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// How long the widget shows "Öğrendin!" before the next word.
    static let celebrationLength: TimeInterval = 3.5
    /// How long the note after Öğreniyorum / Neredeyse / Sonra stays.
    static let noteLength: TimeInterval = 1.6

    static func mark(_ wordID: Int, as status: WordStatus, now: Date = .now) {
        let settings = Store.settings()
        Store.updateState { state in
            record(&state, wordID, as: status, now: now)
            if state.currentWordID == wordID { advance(&state, now: now, settings: settings) }
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Stores a new status with its next review date (and the "Öğrendin!" moment for a newly learned word).
    static func record(_ state: inout LearningState, _ wordID: Int, as status: WordStatus, now: Date, celebrate: Bool = true) {
        let old = state.progress[wordID]
        let days = nextInterval(status, after: old, now: now)
        state.engaged[wordID] = now
        if celebrate {
            switch status {
            case .known:
                if old?.status != .known, let lang = db.word(wordID)?.lang {
                    let total = state.knownIDs.filter { db.word($0)?.lang == lang }.count + 1
                    state.celebration = Celebration(wordID: wordID, until: now.addingTimeInterval(celebrationLength),
                                                    total: total, kind: .known)
                }
            case .almost, .learning:
                state.celebration = Celebration(wordID: wordID, until: now.addingTimeInterval(noteLength), total: 0,
                                                kind: status == .almost ? .almost : .learning, gapDays: days)
            }
        }
        state.progress[wordID] = WordProgress(
            status: status, updated: now,
            nextReview: days.map { now.addingTimeInterval($0 * 86_400) }, interval: days)
    }

    /// Spaced repetition with growing gaps.
    /// - Öğreniyorum: back tomorrow, every time (the word starts over).
    /// - Neredeyse: 3 days the first time, then each gap is about 2.3× the last one (3 → 7 → 16 → 37 → 85),
    ///   capped at 90 days. Marking it "Öğreniyorum" again resets it.
    /// - Öğrendim: leaves the daily rotation; the quiz widget still checks it now and then.
    static func nextInterval(_ status: WordStatus, after old: WordProgress?, now: Date = .now) -> Double? {
        switch status {
        case .learning:
            return 1
        case .almost:
            guard old?.status == .almost, let old, let last = old.interval, last >= 3 else { return 3 }
            // Grow only when the word really came back after its gap; tapping again the same day keeps the gap.
            let waited = now.timeIntervalSince(old.updated) / 86_400
            return waited >= last * 0.6 ? min((last * 2.3).rounded(), 90) : last
        case .known:
            return nil
        }
    }



    /// How long "Show later" keeps a word away.
    static let laterDelay: TimeInterval = 20 * 3600

    /// "Show later": the word leaves now and comes back within about a day (plain "next" keeps a
    /// skipped word away for two weeks). Its learning status does not change.
    static func later(_ wordID: Int, now: Date = .now) {
        let settings = Store.settings()
        Store.updateState { state in
            state.later[wordID] = now.addingTimeInterval(laterDelay)
            state.engaged[wordID] = now
            state.celebration = Celebration(wordID: wordID, until: now.addingTimeInterval(noteLength), total: 0,
                                            kind: .later, gapDays: laterDelay / 86_400)
            if state.currentWordID == wordID { advance(&state, now: now, settings: settings) }
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    static func unmark(_ wordID: Int) {
        Store.updateState { $0.progress[wordID] = nil }
        WidgetCenter.shared.reloadAllTimelines()
    }

    static func toggleReminder(_ wordID: Int) -> Bool {
        let on: Bool = Store.updateState { state in
            if let i = state.reminderWords.firstIndex(of: wordID) {
                state.reminderWords.remove(at: i)
                state.reminderDates[wordID] = nil
                return false
            }
            state.reminderWords.insert(wordID, at: 0)
            state.reminderDates[wordID] = .now
            return true
        }
        return on
    }

    static func reveal(_ wordID: Int? = nil) {
        Store.updateState { state in
            if let id = (wordID ?? 0) != 0 ? wordID : state.currentWordID { state.engaged[id] = .now }
            if let wordID, wordID != 0, wordID != state.currentWordID {
                state.revealedWord = state.revealedWord == wordID ? nil : wordID
            } else {
                state.revealed.toggle()
            }
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Shows a specific word now (e.g. picked from a list in the app).
    static func show(_ wordID: Int, now: Date = .now) {
        Store.updateState { state in
            state.currentWordID = wordID
            state.currentSince = now
            state.revealed = false
            state.engaged[wordID] = now
            recordSeen(&state, wordID, now)
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: Core logic (pure functions over the state)

    static func interval(_ settings: SlovoSettings) -> TimeInterval { TimeInterval(settings.refreshHours) * 3600 }

    static func resolve(_ state: inout LearningState, now: Date, settings: SlovoSettings) {
        // A learned word can be on screen: it came back as a check (`knownCheckDays`).
        let valid = state.currentWordID.flatMap(db.word)?.lang == settings.target
        guard valid else {
            advance(&state, now: now, settings: settings)
            return
        }
        let step = interval(settings)
        let elapsed = now.timeIntervalSince(state.currentSince)
        guard elapsed >= step else { return }
        let slots = min(Int(elapsed / step), 50)
        for k in 1...slots {
            advance(&state, now: state.currentSince.addingTimeInterval(step), settings: settings)
            if k == slots { break }
        }
        // Keep slots aligned to the original schedule, but never in the future.
        if state.currentSince > now { state.currentSince = now }
    }

    static func advance(_ state: inout LearningState, now: Date, settings: SlovoSettings) {
        guard let id = pick(state, now: now, settings: settings) else { return }
        state.pickCount += 1
        // A due review that is shown but not marked comes back tomorrow (the widget may have rotated past it
        // unseen), instead of staying due and returning every dozen words. Its gap only grows on a tap.
        if var p = state.progress[id], p.status != .known, let due = p.nextReview, due <= now {
            p.nextReview = now.addingTimeInterval(86_400)
            state.progress[id] = p
        }
        if state.progress[id]?.status == .known { state.checkedAt[id] = now }
        state.currentWordID = id
        state.currentSince = now
        state.revealed = false
        recordSeen(&state, id, now)
    }

    private static func recordSeen(_ state: inout LearningState, _ id: Int, _ now: Date) {
        if let date = state.later[id], date <= now { state.later[id] = nil }   // it came back as asked
        state.history.removeAll { $0.wordID == id }
        state.history.insert(HistoryItem(wordID: id, date: now), at: 0)
        if state.history.count > 300 { state.history.removeLast(state.history.count - 300) }
        if state.engaged.count > 400 {
            state.engaged = state.engaged.filter { now.timeIntervalSince($0.value) < 30 * 86_400 }
        }
    }

    /// The user did something with this word (spoke it, revealed it, opened it): it counts as really seen.
    static func engage(_ wordID: Int, now: Date = .now) {
        Store.updateState { $0.engaged[wordID] = now }
    }

    /// A learned word comes back once as a check when neither the widget nor the quiz showed it for this long.
    static let knownCheckDays: Double = 45
    /// A new word shown only by the timer (no tap on it) may come back after this many days;
    /// a word the user did something with stays away for `seenDays`.
    static let glimpseDays: Double = 2
    static let seenDays: Double = 14

    /// Reviews that are due come back about every third word; otherwise the best new word.
    static func pick(_ state: LearningState, now: Date, settings: SlovoSettings) -> Int? {
        let recent = Set(state.history.prefix(12).map(\.wordID))
        // The widget changes words on a timer even when nobody looks. A word shown that way, with no tap on it,
        // may come back after two days; one the user did something with stays away for two weeks.
        let seenRecently = Set(state.history.filter { item in
            let days = state.engaged[item.wordID].map { $0 >= item.date.addingTimeInterval(-60) } == true ? seenDays : glimpseDays
            return now.timeIntervalSince(item.date) < days * 86_400
        }.map(\.wordID))

        // Reviews and "show later" words whose time has come, oldest first.
        var dueDates: [Int: Date] = [:]
        for (id, p) in state.progress where p.status != .known {
            if let d = p.nextReview, d <= now { dueDates[id] = d }
        }
        for (id, d) in state.later where d <= now && state.progress[id]?.status != .known {
            dueDates[id] = min(dueDates[id] ?? d, d)
        }
        // Learned words: a check when neither the widget nor the quiz has shown them for `knownCheckDays`.
        for (id, p) in state.progress where p.status == .known {
            let last = [p.updated, state.checkedAt[id], state.quizSeen[id]].compactMap { $0 }.max() ?? p.updated
            let checkDue = last.addingTimeInterval(knownCheckDays * 86_400)
            if checkDue <= now { dueDates[id] = checkDue }
        }
        let due = dueDates
            .filter { !recent.contains($0.key) && db.word($0.key)?.lang == settings.target }
            .sorted { $0.value < $1.value }
            .map(\.key)

        let fresh = ranked(settings).filter { state.progress[$0] == nil && !seenRecently.contains($0) && state.later[$0] == nil }

        // The share of reviews grows with the backlog, so overdue words can't pile up: a simulation of 90 days
        // with a fixed "every third word" let the backlog grow without limit (41 overdue at 3 words a day,
        // 130 at 12 a day); with this rule it stays around 20 at any pace.
        let reviewTurn: Bool = switch due.count {
        case 0: false
        case ...3: state.pickCount % 3 == 2      // 1 of 3
        case ...8: state.pickCount % 2 == 1      // 1 of 2
        case ...20: state.pickCount % 3 != 0     // 2 of 3
        default: true                            // reviews only until the backlog is back under 20
        }
        if let r = due.first, reviewTurn || fresh.isEmpty { return r }
        // Every eighth word is a stretch: the best new word one level above.
        if state.pickCount % 8 == 4,
           let stretch = fresh.first(where: { db.word($0)?.level.rank == settings.level.rank + 1 }) {
            return stretch
        }
        if let f = fresh.first { return f }
        if let r = due.first { return r }

        // Everything seen: cycle through non-known words, least recently seen first.
        let known = state.knownIDs
        let lastSeen = Dictionary(state.history.map { ($0.wordID, $0.date) }, uniquingKeysWith: max)
        return ranked(settings)
            .filter { !known.contains($0) && !recent.contains($0) }
            .min { (lastSeen[$0] ?? .distantPast) < (lastSeen[$1] ?? .distantPast) }
            ?? ranked(settings).first { !known.contains($0) }
    }

    /// New-word order for the user's level and interests.
    static func ranked(_ settings: SlovoSettings) -> [Int] {
        let weights = settings.topicWeights
        let maxWeight = max(weights.values.max() ?? 1, 1)
        let scored: [(Int, Double)] = db.words(in: settings.target).compactMap { w in
            let gap = settings.level.rank - w.level.rank
            // Own level first, then one below, then one level above, further below last. Two or more levels
            // above never come. `pick` also takes every eighth new word from one level above ("i+1").
            guard gap >= -1 else { return nil }
            var score: Double = switch gap {
            case 0: 0
            case 1: 0.6
            case -1: 1.0
            default: 1.6
            }
            if w.essential && gap <= 1 { score -= 0.3 }
            let topic = w.topics.map { weights[$0] ?? 0 }.max() ?? 0
            score -= 0.8 * topic / maxWeight
            score += min(Double(w.freqRank), 5000) / 5000 * 0.5
            score += Double((w.id &* 2_654_435_761) % 1000) / 1000 * 0.45  // stable shuffle
            return (w.id, score)
        }
        return scored.sorted { $0.1 < $1.1 }.map(\.0)
    }
}
