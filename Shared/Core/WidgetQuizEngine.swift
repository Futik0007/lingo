import Foundation
import WidgetKit

/// The quiz widget: learned words come back as multiple-choice questions in three kinds, taken in turn:
/// word → meaning, meaning → word, and listening (hear the word, pick the meaning).
/// A wrong answer sends a learned word back to review ("Neredeyse", tomorrow) and asks it again three
/// questions later, so a forgotten word gets a second try while it is fresh.
enum WidgetQuizEngine {
    static var db: ContentDB { .shared }

    /// How long the answer stays on screen before the next question slides in.
    static let correctPause: TimeInterval = 1.8
    static let wrongPause: TimeInterval = 3.5
    /// Below this many learned words, words still being learned fill the pool.
    static let minimumKnown = 4
    /// A missed word comes back after this many other answers.
    static let retryAfter = 3
    /// Answers per day that fill the ring.
    static let dailyGoal = 10
    /// Streak lengths that get their own message.
    static let streakMilestones = [5, 10, 20, 30, 50, 75, 100]

    // MARK: State

    /// Which language and level the quiz is made for.
    static func key(_ settings: SlovoSettings) -> String { "\(settings.target.rawValue)-\(settings.level.rawValue)" }

    /// Brings the quiz up to date: a question for the current language, and the next one once the answer's pause ended.
    /// A new language or level starts the quiz over: new question, streak and pending second tries cleared
    /// (the best streak and today's ring stay; they count the user's effort, not this quiz).
    static func resolve(_ state: inout LearningState, settings: SlovoSettings, now: Date = .now) {
        if state.quizDay != dayKey(now) {
            state.quizDay = dayKey(now)
            state.quizToday = 0
        }
        let target = settings.target, level = settings.level
        let key = key(settings)
        if state.quizKey != key {
            let firstRun = state.quizKey == nil
            state.quizKey = key
            if !firstRun {
                state.quizStreak = 0
                state.quizRetry = [:]
                state.widgetQuiz = makeRound(state, target: target, level: level, mode: .meaning).map { WidgetQuiz(round: $0) }
                return
            }
        }
        if let quiz = state.widgetQuiz, db.word(quiz.round.wordID)?.lang == target {
            guard quiz.picked != nil, let until = quiz.feedbackUntil, until <= now else { return }
            let next = quiz.upcoming.flatMap { isValid($0, target) ? $0 : nil }
                ?? makeRound(state, target: target, level: level, mode: nextMode(after: quiz.round.mode))
            state.widgetQuiz = next.map { WidgetQuiz(round: $0) }
        } else {
            state.widgetQuiz = makeRound(state, target: target, level: level, mode: .meaning).map { WidgetQuiz(round: $0) }
        }
    }

    static func answer(questionID: Int, optionID: Int, now: Date = .now) {
        let settings = Store.settings()
        Store.updateState { state in
            resolve(&state, settings: settings, now: now)
            guard var quiz = state.widgetQuiz, quiz.round.wordID == questionID, quiz.picked == nil else { return }
            let correct = optionID == questionID
            quiz.picked = optionID
            quiz.feedbackUntil = now.addingTimeInterval(correct ? correctPause : wrongPause)
            quiz.demoted = recordAnswer(&state, wordID: questionID, correct: correct, now: now)
            state.widgetQuiz = quiz
            quiz.upcoming = makeRound(state, target: settings.target, level: settings.level,
                                      mode: nextMode(after: quiz.round.mode))
            state.widgetQuiz = quiz
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// The one rule for every quiz answer, on the widget and in the app: counts, streak, today's ring, and for a
    /// wrong answer a second try three questions later; a learned word answered wrong goes back to review
    /// (Neredeyse, tomorrow). Returns true when that happened.
    @discardableResult
    static func recordAnswer(_ state: inout LearningState, wordID: Int, correct: Bool, now: Date = .now) -> Bool {
        if state.quizDay != dayKey(now) {
            state.quizDay = dayKey(now)
            state.quizToday = 0
        }
        state.quizAnswered += 1
        state.quizToday += 1
        state.quizSeen[wordID] = now
        state.quizRetry[wordID] = nil
        state.engaged[wordID] = now
        if correct {
            state.quizCorrect += 1
            state.quizStreak += 1
            state.quizBest = max(state.quizBest, state.quizStreak)
            return false
        }
        state.quizStreak = 0
        state.quizRetry[wordID] = state.quizAnswered + retryAfter
        guard state.progress[wordID]?.status == .known else { return false }
        Engine.record(&state, wordID, as: .almost, now: now, celebrate: false)
        // Tomorrow, not in 3 days: it was just forgotten.
        state.progress[wordID]?.nextReview = now.addingTimeInterval(86_400)
        state.progress[wordID]?.interval = 1
        return true
    }

    /// Skips the question, or ends the answer's pause right away.
    static func next(now: Date = .now) {
        let settings = Store.settings()
        Store.updateState { state in
            if var quiz = state.widgetQuiz, quiz.picked != nil {
                quiz.feedbackUntil = now
                state.widgetQuiz = quiz
                resolve(&state, settings: settings, now: now)
            } else {
                let last = state.widgetQuiz?.round
                if let last { state.quizSeen[last.wordID] = now }
                let mode = last.map { nextMode(after: $0.mode) } ?? .meaning
                state.widgetQuiz = makeRound(state, target: settings.target, level: settings.level, mode: mode)
                    .map { WidgetQuiz(round: $0) }
            }
        }
        WidgetCenter.shared.reloadTimelines(ofKind: "QuizWidget")
    }

    static func nextMode(after mode: QuizRound.Mode) -> QuizRound.Mode {
        switch mode {
        case .meaning: .recall
        case .recall: .listen
        case .listen: .meaning
        }
    }

    static func dayKey(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    // MARK: Questions

    /// Learned words first; while there are only a few, words being learned and then recently seen words join them.
    /// Those fillers stay within the user's level (one above at most), like the daily words.
    static func pool(_ state: LearningState, target: TargetLanguage, level: CEFRLevel) -> [Word] {
        let mine = state.progress.compactMap { id, p in db.word(id).map { (word: $0, status: p.status) } }
            .filter { $0.word.lang == target }
        let known = mine.filter { $0.status == .known }.map(\.word)
        guard known.count < minimumKnown else { return known }
        let fits = { (w: Word) in w.level.rank <= level.rank + 1 }
        var words = known + mine.filter { $0.status != .known }.map(\.word).filter(fits)
        if words.count < minimumKnown {
            var ids = Set(words.map(\.id))
            let seen = state.history.prefix(30).compactMap { db.word($0.wordID) }.filter { $0.lang == target && fits($0) }
            for w in seen where ids.insert(w.id).inserted { words.append(w) }
        }
        return words
    }

    static func knownCount(_ state: LearningState, target: TargetLanguage) -> Int {
        state.knownIDs.filter { db.word($0)?.lang == target }.count
    }

    static func makeRound(_ state: LearningState, target: TargetLanguage, level: CEFRLevel,
                          mode: QuizRound.Mode) -> QuizRound? {
        let current = state.widgetQuiz?.round.wordID
        // A missed word whose turn has come goes first, even when it has left the pool.
        let retry = state.quizRetry
            .filter { $0.value <= state.quizAnswered && $0.key != current }
            .sorted { $0.value < $1.value }
            .compactMap { db.word($0.key) }
            .first { $0.lang == target }
        let word: Word
        if let retry {
            word = retry
        } else {
            let pool = pool(state, target: target, level: level)
            guard !pool.isEmpty else { return nil }
            let candidates = pool.count > 1 ? pool.filter { $0.id != current } : pool
            // Least recently asked first, with some variety among the oldest few.
            let ordered = candidates.sorted {
                (state.quizSeen[$0.id] ?? .distantPast, $0.id) < (state.quizSeen[$1.id] ?? .distantPast, $1.id)
            }
            word = ordered[Int.random(in: 0..<min(ordered.count, 6))]
        }
        let distractors = distractors(for: word, recall: mode == .recall, count: 2)
        guard distractors.count == 2 else { return nil }
        return QuizRound(wordID: word.id, mode: mode, options: (distractors + [word]).map(\.id).shuffled())
    }

    /// Wrong options of the same kind (part of speech, near the level). An option that shares a meaning word with
    /// the answer is left out (здравствуйте "merhaba (resmî)" never gets привет "merhaba, selam" as a wrong option).
    private static func distractors(for word: Word, recall: Bool, count: Int) -> [Word] {
        func shown(_ w: Word) -> String { recall ? w.lemma.withoutStress.lowercased() : shortMeaning(w).lowercased() }
        let answer = shown(word)
        let answerTokens = meaningTokens(word)
        let all = db.words(in: word.lang).filter {
            $0.id != word.id && shown($0) != answer && meaningTokens($0).isDisjoint(with: answerTokens)
        }
        let close = all.filter { $0.pos == word.pos && abs($0.level.rank - word.level.rank) <= 1 }
        var picked: [Word] = []
        var texts: Set<String> = [answer]
        for w in close.shuffled() + all.shuffled() where texts.insert(shown(w)).inserted {
            picked.append(w)
            if picked.count == count { break }
        }
        return picked
    }

    private static func isValid(_ round: QuizRound, _ target: TargetLanguage) -> Bool {
        db.word(round.wordID)?.lang == target && round.options.allSatisfy { db.word($0) != nil }
    }

    private static let stopWords: Set<String> = [
        "bir", "ile", "için", "gibi", "çok", "daha", "olan", "olmak", "etmek", "yapmak", "kendi", "şey", "biri", "her",
        "the", "get", "make", "have", "something", "someone", "for", "and", "with", "out", "off", "into", "from", "about",
    ]

    /// The content words of every meaning (Turkish and English), for spotting synonyms in either translation.
    static func meaningTokens(_ word: Word) -> Set<String> {
        let text = (word.tr + " " + word.en).lowercased(with: Locale(identifier: "tr"))
        let words = text.split { !$0.isLetter }.map(String.init)
        return Set(words.filter { $0.count >= 3 && !stopWords.contains($0) })
    }

    /// The first meaning only ("belge, rapor; bilgi" → "belge, rapor"), so options stay short.
    static func shortMeaning(_ word: Word, _ lang: TranslationLanguage = .tr) -> String {
        let full = word.translation(lang)
        let first = full.split(separator: ";").first.map(String.init) ?? full
        return first.trimmingCharacters(in: .whitespaces)
    }
}
