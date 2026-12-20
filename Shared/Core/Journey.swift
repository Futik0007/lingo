import Foundation

// MARK: - Achievements

struct Achievement: Identifiable, Hashable, Sendable {
    enum Kind: Hashable, Sendable {
        case learned(Int)
        case reminder
        case quiz(Int)
    }

    let id: String
    let title: String
    let detail: String
    let symbol: String
    let kind: Kind

    static let all: [Achievement] = [
        .init(id: "first", title: "İlk Adım", detail: "İlk kelimeni öğren", symbol: "shoeprints.fill", kind: .learned(1)),
        .init(id: "explorer", title: "Kaşif", detail: "5 kelime öğren", symbol: "binoculars.fill", kind: .learned(5)),
        .init(id: "pathfinder", title: "İz Sürücü", detail: "10 kelime öğren", symbol: "map.fill", kind: .learned(10)),
        .init(id: "adventurer", title: "Maceracı", detail: "25 kelime öğren", symbol: "mountain.2.fill", kind: .learned(25)),
        .init(id: "scholar", title: "Bilgin", detail: "50 kelime öğren", symbol: "book.fill", kind: .learned(50)),
        .init(id: "linguist", title: "Dilbilimci", detail: "100 kelime öğren", symbol: "character.bubble.fill", kind: .learned(100)),
        .init(id: "sage", title: "Bilge", detail: "250 kelime öğren", symbol: "brain.head.profile.fill", kind: .learned(250)),
        .init(id: "polyglot", title: "Poliglot", detail: "500 kelime öğren", symbol: "globe.europe.africa.fill", kind: .learned(500)),
        .init(id: "master", title: "Usta", detail: "750 kelime öğren", symbol: "crown.fill", kind: .learned(750)),
        .init(id: "virtuoso", title: "Virtüöz", detail: "1000 kelime öğren", symbol: "star.circle.fill", kind: .learned(1000)),
        .init(id: "keeper", title: "Not Defteri", detail: "İlk hatırlatıcını kur", symbol: "bell.badge.fill", kind: .reminder),
        .init(id: "recall10", title: "Keskin Hafıza", detail: "Hızlı tekrarda 10 doğru", symbol: "bolt.fill", kind: .quiz(10)),
        .init(id: "recall100", title: "Hafıza Ustası", detail: "Hızlı tekrarda 100 doğru", symbol: "bolt.shield.fill", kind: .quiz(100)),
    ]

    func isUnlocked(learned: Int, hasReminder: Bool, quizCorrect: Int) -> Bool {
        switch kind {
        case .learned(let n): learned >= n
        case .reminder: hasReminder
        case .quiz(let n): quizCorrect >= n
        }
    }

    /// Progress toward this achievement, 0...1.
    func progress(learned: Int, hasReminder: Bool, quizCorrect: Int) -> Double {
        switch kind {
        case .learned(let n): min(Double(learned) / Double(n), 1)
        case .reminder: hasReminder ? 1 : 0
        case .quiz(let n): min(Double(quizCorrect) / Double(n), 1)
        }
    }
}

// MARK: - Quick recall quiz

struct QuizQuestion: Identifiable, Sendable, Equatable {
    enum Direction: Sendable { case meaning, recall }   // target→native, native→target

    let id = UUID()
    let word: Word
    let direction: Direction
    let options: [Word]          // includes `word`, shuffled

    static func == (l: Self, r: Self) -> Bool { l.id == r.id }
}

enum Quiz {
    /// Words worth practising: reminders first, then words being learned, then recently seen ones.
    static func pool(state: LearningState, target: TargetLanguage, level: CEFRLevel) -> [Word] {
        let db = ContentDB.shared
        // Missed words whose second try is due come first (same rule as the quiz widget).
        var ids = state.quizRetry.filter { $0.value <= state.quizAnswered }.sorted { $0.value < $1.value }.map(\.key)
        ids += state.reminderWords
        ids += state.progress.filter { $0.value.status != .known }
            .sorted { $0.value.updated > $1.value.updated }.map(\.key)
        ids += state.history.prefix(20).map(\.wordID)
        var seen = Set<Int>()
        return ids.filter { seen.insert($0).inserted }
            .compactMap(db.word)
            .filter { $0.lang == target && state.progress[$0.id]?.status != .known }
            // Recently seen words fill in only within the user's level (one above at most).
            .filter { state.progress[$0.id] != nil || state.reminderWords.contains($0.id) || $0.level.rank <= level.rank + 1 }
    }

    static func next(state: LearningState, target: TargetLanguage, level: CEFRLevel, previous: QuizQuestion?) -> QuizQuestion? {
        let pool = pool(state: state, target: target, level: level)
        guard !pool.isEmpty else { return nil }
        let candidates = pool.count > 1 ? pool.filter { $0.id != previous?.word.id } : pool
        // Favour the front of the pool (reminders, fresh mistakes) but keep some variety.
        let word = candidates[Int.random(in: 0..<min(candidates.count, 5))]
        let direction: QuizQuestion.Direction = previous?.direction == .meaning ? .recall : .meaning

        let all = ContentDB.shared.words(in: target).filter { $0.id != word.id }
        let samePOS = all.filter { $0.pos == word.pos }.shuffled()
        var distractors = Array(samePOS.prefix(2))
        if distractors.count < 2 { distractors += all.shuffled().filter { !distractors.contains($0) }.prefix(2 - distractors.count) }
        guard distractors.count == 2 else { return nil }
        return QuizQuestion(word: word, direction: direction, options: (distractors + [word]).shuffled())
    }
}

// MARK: - Learning tips ("Did you know?")

struct LearningTip: Sendable {
    let text: String
    let source: String

    static let all: [LearningTip] = [
        .init(text: "Bir kelimeyi hafızandan çağırmaya çalışmak, onu yeniden okumaktan çok daha kalıcı öğrenme sağlar.",
              source: "Karpicke & Roediger (2008). The critical importance of retrieval for learning. Science, 319, 966–968."),
        .init(text: "Tekrarları zamana yaymak, aynı süreyi tek seferde çalışmaktan daha iyi hatırlatır.",
              source: "Cepeda ve ark. (2006). Distributed practice in verbal recall tasks. Psychological Bulletin, 132(3), 354–380."),
        .init(text: "Yeni öğrenilen bilgi ilk günlerde hızla unutulur; kısa aralıklı ilk tekrarlar bu yüzden önemlidir.",
              source: "Ebbinghaus, H. (1885). Über das Gedächtnis."),
        .init(text: "Biraz zorlanarak hatırlamak (\"istenen zorluklar\") uzun vadeli öğrenmeyi güçlendirir.",
              source: "Bjork, R. A. (1994). Memory and metamemory considerations in the training of human beings."),
        .init(text: "Bir metnin %98'ini anlamak için yaklaşık 8–9 bin kelime ailesi gerekir; her gün birkaç kelime bu yolu kısaltır.",
              source: "Nation, I. S. P. (2006). How large a vocabulary is needed for reading and listening? Canadian Modern Language Review, 63(1), 59–82."),
        .init(text: "Kelimeyi hem duyup hem görmek, tek kanaldan öğrenmekten daha güçlü iz bırakır.",
              source: "Paivio, A. (1971). Imagery and Verbal Processes."),
        .init(text: "Bir kelimeyle yaklaşık 10 kez karşılaşmak, onu anlam, biçim ve kullanım yönünden belirgin şekilde daha iyi öğretir.",
              source: "Webb, S. (2007). The effects of repetition on vocabulary knowledge. Applied Linguistics, 28(1), 46–65."),
    ]

    static func ofTheDay(_ date: Date = .now) -> LearningTip {
        let day = Calendar.current.ordinality(of: .day, in: .era, for: date) ?? 0
        return all[day % all.count]
    }
}
