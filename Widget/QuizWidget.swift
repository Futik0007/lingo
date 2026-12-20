import AppIntents
import SwiftUI
import WidgetKit

// MARK: - Timeline

struct QuizEntry: TimelineEntry {
    let date: Date
    let settings: SlovoSettings
    let quiz: QuizCardModel?
    var knownCount = 0
}

/// One question as the widget draws it, with the answer once tapped.
struct QuizCardModel: Sendable {
    let word: Word
    let mode: QuizRound.Mode
    let options: [Word]
    let picked: Int?
    let streak: Int
    let best: Int
    let today: Int
    let demoted: Bool
    let settings: SlovoSettings

    var recall: Bool { mode == .recall }
    var listen: Bool { mode == .listen }
    var goalReached: Bool { today >= WidgetQuizEngine.dailyGoal }

    var answered: Bool { picked != nil }
    var correct: Bool { picked == word.id }
    var lang: TranslationLanguage { settings.shownTranslation }

    func target(_ w: Word) -> String { settings.showStressMarks ? w.lemma.stressShown : w.lemma.withoutStress }
    func meaning(_ w: Word) -> String { WidgetQuizEngine.shortMeaning(w, lang) }

    /// The big line: the word in meaning questions, the meaning in recall questions; in listening questions
    /// the word only shows once answered.
    var prompt: String { recall ? meaning(word) : target(word) }
    var showsPrompt: Bool { !listen || answered }
    /// The small widget has room for one short line: the first meaning only ("affedersiniz").
    var shortPrompt: String {
        guard recall else { return prompt }
        return prompt.split(separator: ",").first.map { $0.trimmingCharacters(in: .whitespaces) } ?? prompt
    }
    func optionText(_ w: Word) -> String { recall ? target(w) : meaning(w) }

    var question: String {
        switch mode {
        case .meaning: lang.text("Ne demek?", "What does it mean?")
        case .recall: lang.text("\(word.lang.turkishName) nasıl söylenir?", "How do you say it in \(word.lang.name(in: .en))?")
        case .listen: lang.text("Dinle: ne duydun?", "Listen: what did you hear?")
        }
    }

    /// What the answer line says after a tap.
    var verdict: String {
        if today == WidgetQuizEngine.dailyGoal {
            return correct ? lang.text("Doğru! Günlük hedef tamam", "Right! Daily goal done") : lang.text("Günlük hedef tamam", "Daily goal done")
        }
        if correct {
            if WidgetQuizEngine.streakMilestones.contains(streak) { return lang.text("\(streak)'lik seri!", "\(streak) in a row!") }
            return streak >= 3 ? lang.text("Doğru! Seri sürüyor", "Right! Streak going") : rightWord
        }
        return demoted ? lang.text("Olmadı · yarın tekrar gelecek", "Not quite · back tomorrow")
                       : lang.text("Olmadı · birazdan tekrar sorulacak", "Not quite · asked again soon")
    }

    var rightWord: String { lang.text("Doğru!", "Right!") }
    var wrongWord: String { lang.text("Olmadı", "Not quite") }

    var listenWord: String { lang.text("Dinle", "Listen") }
    func bestLine(_ best: Int) -> String { lang.text("En iyi seri \(best)", "Best streak \(best)") }
    var footer: String { lang.text("Yanlış cevap kelimeyi tekrara gönderir", "A wrong answer sends the word back to review") }

    init?(round: QuizRound, picked: Int?, demoted: Bool, state: LearningState, settings: SlovoSettings) {
        let db = ContentDB.shared
        guard let word = db.word(round.wordID) else { return nil }
        let options = round.options.compactMap(db.word)
        guard options.count == round.options.count else { return nil }
        self.word = word
        self.mode = round.mode
        self.options = options
        self.picked = picked
        self.streak = state.quizStreak
        self.best = state.quizBest
        self.today = state.quizToday
        self.demoted = demoted
        self.settings = settings
    }

    /// For the widget gallery.
    static func sample(_ settings: SlovoSettings) -> QuizCardModel? {
        let words = ContentDB.shared.words(in: settings.target).filter(\.essential).prefix(3)
        guard words.count == 3 else { return nil }
        var state = LearningState()
        state.quizStreak = 4
        let ids = words.map(\.id)
        return QuizCardModel(round: QuizRound(wordID: ids[1], mode: .meaning, options: ids), picked: nil,
                             demoted: false, state: state, settings: settings)
    }
}

struct QuizProvider: TimelineProvider {
    func placeholder(in context: Context) -> QuizEntry {
        let settings = Store.settings()
        return QuizEntry(date: .now, settings: settings, quiz: .sample(settings))
    }

    func getSnapshot(in context: Context, completion: @escaping (QuizEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : (entries().first ?? placeholder(in: context)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<QuizEntry>) -> Void) {
        // Refresh at midnight so the daily ring starts again from zero without a tap.
        let midnight = Calendar.current.startOfDay(for: .now.addingTimeInterval(86_400))
        completion(Timeline(entries: entries(), policy: .after(midnight)))
    }

    /// The question now; after an answer, the answer until its pause ends and then the next question.
    private func entries(now: Date = .now) -> [QuizEntry] {
        let settings = Store.settings()
        let state = Store.updateState { state in
            WidgetQuizEngine.resolve(&state, settings: settings, now: now)
            return state
        }
        let known = WidgetQuizEngine.knownCount(state, target: settings.target)
        guard let quiz = state.widgetQuiz,
              let card = QuizCardModel(round: quiz.round, picked: quiz.picked, demoted: quiz.demoted, state: state, settings: settings)
        else { return [QuizEntry(date: now, settings: settings, quiz: nil, knownCount: known)] }
        var result = [QuizEntry(date: now, settings: settings, quiz: card, knownCount: known)]
        if quiz.picked != nil, let until = quiz.feedbackUntil, let upcoming = quiz.upcoming,
           let next = QuizCardModel(round: upcoming, picked: nil, demoted: false, state: state, settings: settings) {
            result.append(QuizEntry(date: until, settings: settings, quiz: next, knownCount: known))
        }
        return result
    }
}

struct QuizWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "QuizWidget", provider: QuizProvider()) { entry in
            QuizWidgetView(entry: entry)
        }
        .configurationDisplayName("Kelime quiz'i")
        .description("Öğrendiğin kelimeler soru olarak gelir. Kelime widget'ının üstüne bırakıp aşağı-yukarı kaydırarak geçiş yap.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .containerBackgroundRemovable(false)
    }
}

// MARK: - Views

struct QuizWidgetView: View {
    let entry: QuizEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        WidgetChrome(settings: entry.settings) {
            if let quiz = entry.quiz {
                QuizCardView(quiz: quiz, family: family)
                    .id(quiz.word.id)
                    .transition(.push(from: .bottom))
            } else {
                QuizEmptyView(known: entry.knownCount, family: family, lang: entry.settings.shownTranslation)
            }
        }
    }
}

private struct QuizCardView: View {
    let quiz: QuizCardModel
    let family: WidgetFamily
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        switch family {
        case .systemSmall: small
        case .systemLarge: large
        default: medium
        }
    }

    // MARK: Layouts

    private var medium: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                QuizBadge()
                DirectionPill(quiz: quiz)
                Spacer(minLength: 2)
                DailyRing(today: quiz.today, size: 25)
                StreakBadge(streak: quiz.streak, hot: quiz.answered && quiz.correct)
                NextButton(answered: quiz.answered, size: 27)
            }
            Spacer(minLength: 4)
            HStack(spacing: 6) {
                if quiz.showsPrompt { promptText(size: 25) }
                speaker(size: 27)
            }
            answerLine(size: 12.5)
            Spacer(minLength: 6)
            options(vertical: false, height: 44, font: 14)
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 4) {
                if quiz.answered {
                    IconText(text: quiz.correct ? quiz.rightWord : quiz.wrongWord, symbol: quiz.correct ? "sparkles" : "arrow.uturn.backward")
                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                        .foregroundStyle(quiz.correct ? Brand.known : Brand.coral)
                        .lineLimit(1)
                        .transition(.scale.combined(with: .opacity))
                } else {
                    StreakBadge(streak: quiz.streak, hot: false, compact: true)
                }
                Spacer(minLength: 0)
                DailyRing(today: quiz.today, size: 21)
                NextButton(answered: quiz.answered, size: 22)
            }
            Spacer(minLength: 2)
            if quiz.showsPrompt {
                promptText(size: 19, short: true)
            } else {
                speaker(size: 24)
            }
            Spacer(minLength: 4)
            options(vertical: true, height: 25, font: 12.5)
        }
    }

    private var large: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                QuizBadge()
                DirectionPill(quiz: quiz)
                Spacer(minLength: 2)
                DailyRing(today: quiz.today, size: 28)
                StreakBadge(streak: quiz.streak, hot: quiz.answered && quiz.correct)
                NextButton(answered: quiz.answered, size: 30)
            }
            Spacer(minLength: 8)
            HStack(spacing: 8) {
                if quiz.showsPrompt { promptText(size: 32) }
                speaker(size: 32)
            }
            if !quiz.recall && quiz.showsPrompt && quiz.settings.showTranslit && quiz.word.lang.hasTranslit {
                HStack(spacing: 4) {
                    TranslitGlyph(size: 12)
                    Text(quiz.word.translit).font(.system(size: 14)).italic().foregroundStyle(.secondary)
                }
                .padding(.top, 2)
            }
            answerLine(size: 14).padding(.top, 4)
            Spacer(minLength: 10)
            options(vertical: true, height: 50, font: 17)
            Spacer(minLength: 10)
            HStack {
                IconText(text: quiz.bestLine(quiz.best), symbol: "trophy.fill")
                Spacer()
                Text(quiz.footer)
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(.secondary)
        }
    }

    // MARK: Pieces

    private func promptText(size: CGFloat, short: Bool = false) -> some View {
        Text(short ? quiz.shortPrompt : quiz.prompt)
            .font(.system(size: size, weight: .heavy, design: .rounded))
            .foregroundStyle(quiz.recall ? Color.primary : Brand.word(scheme))
            .lineLimit(1)
            .minimumScaleFactor(0.5)
    }

    /// The voice reads the word: right away in meaning questions, after the answer in recall questions.
    @ViewBuilder
    private func speaker(size: CGFloat) -> some View {
        if quiz.listen && !quiz.answered {
            Button(intent: SpeakIntent(wordID: quiz.word.id)) {
                HStack(spacing: size * 0.25) {
                    Image(systemName: "speaker.wave.3.fill")
                    Text(quiz.listenWord)
                }
                .font(.system(size: size * 0.6, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .padding(.horizontal, size * 0.55)
                .frame(height: size * 1.15)
                .background(Capsule().fill(Brand.coral.gradient))
            }
            .buttonStyle(.plain)
        } else if !quiz.recall || quiz.answered {
            Button(intent: SpeakIntent(wordID: quiz.word.id)) {
                RoundIcon(symbol: "speaker.wave.2.fill", tint: Brand.coral, size: size)
            }
            .buttonStyle(.plain)
        }
    }

    private func answerLine(size: CGFloat) -> some View {
        Group {
            if quiz.answered {
                IconText(text: quiz.verdict, symbol: quiz.correct ? "sparkles" : "arrow.uturn.backward.circle.fill")
                    .foregroundStyle(quiz.correct ? Brand.known : Brand.coral)
                    .transition(.scale(scale: 0.6, anchor: .leading).combined(with: .opacity))
            } else {
                Text(quiz.question).foregroundStyle(.secondary)
            }
        }
        .font(.system(size: size, weight: .bold, design: .rounded))
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }

    @ViewBuilder
    private func options(vertical: Bool, height: CGFloat, font: CGFloat) -> some View {
        let tiles = ForEach(Array(quiz.options.enumerated()), id: \.element.id) { index, option in
            OptionTile(quiz: quiz, option: option, index: index, height: height, font: font)
        }
        if vertical {
            VStack(spacing: height * 0.18) { tiles }
        } else {
            HStack(spacing: 6) { tiles }
        }
    }
}

/// One answer. Before the answer it is a button; afterwards it shows right (green) or wrong (coral).
private struct OptionTile: View {
    let quiz: QuizCardModel
    let option: Word
    let index: Int
    let height: CGFloat
    let font: CGFloat
    @Environment(\.colorScheme) private var scheme

    private enum Look { case idle, right, wrong, faded }

    private var look: Look {
        guard quiz.answered else { return .idle }
        if option.id == quiz.word.id { return .right }
        return option.id == quiz.picked ? .wrong : .faded
    }

    var body: some View {
        if quiz.answered {
            Button(intent: QuizNextIntent()) { tile }.buttonStyle(.plain)
        } else {
            Button(intent: QuizAnswerIntent(questionID: quiz.word.id, optionID: option.id)) { tile }.buttonStyle(.plain)
        }
    }

    private var tint: Color {
        switch look {
        case .right: Brand.known
        case .wrong: Brand.coral
        case .idle, .faded: quiz.recall ? Brand.word(scheme) : Brand.teal
        }
    }

    private var tile: some View {
        let shape = RoundedRectangle(cornerRadius: height * 0.32, style: .continuous)
        let filled = look == .right || look == .wrong
        let picked = option.id == quiz.picked
        return HStack(spacing: 5) {
            if let mark {
                Image(systemName: mark)
                    .font(.system(size: font * 0.95, weight: .bold))
                    .transition(.scale.combined(with: .opacity))
            }
            Text(quiz.optionText(option))
                .font(.system(size: font, weight: .bold, design: quiz.recall ? .rounded : .default))
                .multilineTextAlignment(.center)
                .lineLimit(height > 36 ? 2 : 1)
                .minimumScaleFactor(0.6)
        }
        .foregroundStyle(filled ? Color.white : (quiz.recall && look == .idle ? Brand.word(scheme) : Color.primary))
        .frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
        .padding(.horizontal, 4)
        .background(shape.fill(filled ? AnyShapeStyle(tint.gradient) : AnyShapeStyle(tint.opacity(look == .faded ? 0.05 : 0.12))))
        .overlay(shape.strokeBorder(tint.opacity(filled ? 0 : (look == .faded ? 0.08 : 0.28)), lineWidth: 0.8))
        .opacity(look == .faded ? 0.45 : 1)
        .scaleEffect(look == .right && picked ? 1.03 : 1)
    }

    private var mark: String? {
        switch look {
        case .right: "checkmark.circle.fill"
        case .wrong: "xmark.circle.fill"
        default: nil
        }
    }
}

/// Icon and text closer together than `Label` puts them.
private struct IconText: View {
    let text: String
    let symbol: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: symbol)
            Text(text)
        }
    }
}

private struct QuizBadge: View {
    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "brain.head.profile")
            Text("Quiz")
        }
        .font(.system(size: 11.5, weight: .heavy, design: .rounded))
        .foregroundStyle(.white)
        .padding(.horizontal, 7).padding(.vertical, 3)
        .background(LinearGradient(colors: [Brand.teal, Brand.tealLight], startPoint: .leading, endPoint: .trailing), in: Capsule())
    }
}

private struct DirectionPill: View {
    let quiz: QuizCardModel

    var body: some View {
        HStack(spacing: 3) {
            if quiz.listen {
                Image(systemName: "ear.fill").font(.system(size: 10, weight: .bold)).foregroundStyle(Brand.coral)
            } else {
                Text(quiz.recall ? quiz.lang.flag : quiz.word.lang.flag)
            }
            Image(systemName: "arrow.right").font(.system(size: 8, weight: .heavy)).foregroundStyle(.secondary)
            Text(quiz.recall ? quiz.word.lang.flag : quiz.lang.flag)
        }
        .font(.system(size: 11))
        .padding(.horizontal, 6).padding(.vertical, 2.5)
        .background(.primary.opacity(0.06), in: Capsule())
    }
}

/// 🔥 and the number of correct answers in a row; glows right after a correct answer.
private struct StreakBadge: View {
    let streak: Int
    let hot: Bool
    var compact = false

    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: streak > 0 ? "flame.fill" : "flame")
            Text("\(streak)").contentTransition(.numericText(value: Double(streak)))
        }
        .font(.system(size: compact ? 12 : 13, weight: .heavy, design: .rounded))
        .foregroundStyle(hot ? Color.white : (streak > 0 ? Brand.coral : Color.secondary))
        .padding(.horizontal, compact ? 6 : 8).padding(.vertical, 3)
        .background(Capsule().fill(hot ? AnyShapeStyle(LinearGradient(colors: [Brand.amber, Brand.coral], startPoint: .top, endPoint: .bottom))
                                       : AnyShapeStyle(Brand.coral.opacity(streak > 0 ? 0.14 : 0.06))))
        .scaleEffect(hot ? 1.08 : 1)
    }
}

/// Today's answers against the daily goal; a green check once it is reached.
private struct DailyRing: View {
    let today: Int
    var size: CGFloat = 25

    private var goal: Int { WidgetQuizEngine.dailyGoal }
    private var done: Bool { today >= goal }

    var body: some View {
        ZStack {
            Circle().stroke(Brand.teal.opacity(0.15), lineWidth: size * 0.13)
            Circle()
                .trim(from: 0, to: min(Double(today) / Double(goal), 1))
                .stroke(done ? Brand.known : Brand.teal, style: StrokeStyle(lineWidth: size * 0.13, lineCap: .round))
                .rotationEffect(.degrees(-90))
            if done {
                Image(systemName: "checkmark").font(.system(size: size * 0.4, weight: .heavy)).foregroundStyle(Brand.known)
            } else {
                Text("\(today)").font(.system(size: size * 0.42, weight: .heavy, design: .rounded)).foregroundStyle(Brand.teal)
                    .contentTransition(.numericText(value: Double(today)))
            }
        }
        .frame(width: size, height: size)
    }
}

/// Skip before the answer; go on right away after it.
private struct NextButton: View {
    let answered: Bool
    var size: CGFloat = 27

    var body: some View {
        Button(intent: QuizNextIntent()) {
            RoundIcon(symbol: answered ? "arrow.right" : "forward.fill", tint: answered ? Brand.known : Brand.teal, size: size)
        }
        .buttonStyle(.plain)
    }
}

private struct QuizEmptyView: View {
    let known: Int
    let family: WidgetFamily
    let lang: TranslationLanguage

    var body: some View {
        VStack(spacing: family == .systemSmall ? 6 : 8) {
            Image(systemName: "brain.head.profile")
                .font(.system(size: family == .systemSmall ? 30 : 36, weight: .semibold))
                .foregroundStyle(Brand.teal)
            Text(lang.text("Quiz seni bekliyor", "Your quiz is waiting"))
                .font(.system(size: family == .systemSmall ? 15 : 18, weight: .heavy, design: .rounded))
            Text(lang.text("Kelime widget'ında ✓ ile işaretlediğin kelimeler burada sorulur.",
                           "Words you mark with ✓ on the word widget are asked here."))
                .font(.system(size: family == .systemSmall ? 11 : 13))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(3)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
