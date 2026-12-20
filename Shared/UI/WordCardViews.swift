import SwiftUI
import AppIntents

/// Everything a word card needs, resolved once (widget timeline entry or app preview).
struct CardModel: Sendable {
    let word: Word
    let example: Example?
    let extraExample: Example?
    let settings: SlovoSettings
    let revealed: Bool
    let status: WordStatus?
    var listID: String? = nil
    var progress: WordProgress? = nil

    init(word: Word, settings: SlovoSettings, revealed: Bool, status: WordStatus?, listID: String? = nil,
         progress: WordProgress? = nil) {
        self.listID = listID
        self.progress = progress
        let examples = ContentDB.shared.examples(for: word.id)
        self.word = word
        self.example = examples.first
        self.extraExample = examples.dropFirst().first
        self.settings = settings
        self.revealed = revealed
        self.status = status
    }

    var hideTranslation: Bool { settings.quizMode && !revealed }

    /// When the word would come back after each choice, for the captions under the status buttons.
    func nextGap(_ status: WordStatus) -> String {
        guard let days = Engine.nextInterval(status, after: progress) else { return lang.text("tamam", "done") }
        return intervalText(days, lang)
    }
    var minimal: Bool { settings.widgetStyle == .minimal }
    var lang: TranslationLanguage { settings.shownTranslation }
    var showTranslit: Bool { settings.showTranslit && word.lang.hasTranslit }

    func ru(_ text: String) -> String { settings.showStressMarks ? text.stressShown : text.withoutStress }

    var targetMark: LanguageMark.Language { .target(word.lang) }

    static var placeholder: CardModel? {
        let settings = Store.settings()
        let pool = ContentDB.shared.words(in: settings.target)
        guard let w = pool.first(where: { $0.essential }) ?? pool.first ?? ContentDB.shared.words.first else { return nil }
        return CardModel(word: w, settings: settings, revealed: true, status: nil)
    }
}

// MARK: - Building blocks

private struct WordLine: View {
    let model: CardModel
    var size: CGFloat = 22
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(alignment: .center, spacing: 6) {
            if model.settings.showFlags {
                LanguageMark(language: model.targetMark, symbol: model.settings.languageSymbol, size: size * 0.82)
            }
            Text(model.ru(model.word.lemma))
                .font(.system(size: size, weight: model.settings.boldFont ? .heavy : .bold, design: .rounded))
                .foregroundStyle(model.minimal ? Color.primary : Brand.word(scheme))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .layoutPriority(2)
            if model.showTranslit {
                Rectangle().fill(.primary.opacity(0.12)).frame(width: 1, height: size * 0.8)
                HStack(spacing: 3) {
                    TranslitGlyph(size: size * 0.45)
                    Text(model.word.translit)
                        .font(.system(size: size * 0.55, weight: .medium)).italic()
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .layoutPriority(0)
            }
        }
    }
}

private struct TranslationLine: View {
    let model: CardModel
    var size: CGFloat = 19
    var lines = 1

    var body: some View {
        HStack(spacing: 6) {
            if model.settings.showFlags {
                LanguageMark(language: .translation(model.lang), symbol: model.settings.languageSymbol, size: size * 0.85)
            }
            if model.hideTranslation {
                Button(intent: RevealIntent(wordID: model.word.id)) {
                    HStack(spacing: 5) {
                        Image(systemName: "eye.slash").font(.system(size: size * 0.6, weight: .semibold))
                        Text(model.lang.text("Çeviriyi göster", "Show translation")).font(.system(size: size * 0.7, weight: .semibold))
                    }
                    .foregroundStyle(Brand.teal)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Brand.teal.opacity(0.12), in: Capsule())
                }
                .buttonStyle(.plain)
            } else {
                Text(model.word.translation(model.lang))
                    .font(.system(size: size, weight: model.settings.boldFont ? .heavy : .bold))
                    .lineLimit(lines)
                    .minimumScaleFactor(0.6)
            }
        }
    }
}

private struct ExampleBlock: View {
    let model: CardModel
    let example: Example
    var size: CGFloat = 13.5
    var lines = 2
    /// A small speaker in front of the sentence instead of a separate button (medium widget).
    var inlineSpeaker = false

    var body: some View {
        VStack(alignment: .leading, spacing: 1.5) {
            HStack(alignment: inlineSpeaker ? .center : .firstTextBaseline, spacing: 5) {
                if inlineSpeaker {
                    Button(intent: SpeakIntent(wordID: model.word.id, exampleOrder: example.order)) {
                        Image(systemName: "speaker.wave.1.fill")
                            .font(.system(size: size * 0.72, weight: .bold))
                            .foregroundStyle(model.minimal ? Color.primary.opacity(0.75) : Brand.coral)
                            .frame(width: size * 1.75, height: size * 1.75)
                            .background(Circle().fill(model.minimal ? Color.primary.opacity(0.07) : Brand.coral.opacity(0.16)))
                    }
                    .buttonStyle(.plain)
                } else {
                    Image(systemName: "quote.opening")
                        .font(.system(size: size * 0.7, weight: .black))
                        .foregroundStyle(Brand.coral)
                }
                Text(model.ru(example.text))
                    .font(.system(size: size, weight: model.settings.boldFont ? .semibold : .regular))
                    .lineLimit(lines)
                    .minimumScaleFactor(0.85)
            }
            if model.showTranslit {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    TranslitGlyph(size: size * 0.7)
                    Text(example.translit)
                        .font(.system(size: size * 0.82)).italic()
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
            if !model.hideTranslation {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Image(systemName: "quote.opening")
                        .font(.system(size: size * 0.7, weight: .black))
                        .foregroundStyle(Brand.teal.opacity(0.8))
                    Text(example.translation(model.lang))
                        .font(.system(size: size * 0.92, weight: model.settings.boldFont ? .semibold : .regular))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
            }
        }
    }
}

private struct HairLine: View {
    var body: some View { Rectangle().fill(.primary.opacity(0.09)).frame(height: 0.7) }
}

private struct SpeakButton: View {
    let wordID: Int
    var exampleOrder = -1
    let model: CardModel
    var size: CGFloat = 30

    var body: some View {
        Button(intent: SpeakIntent(wordID: wordID, exampleOrder: exampleOrder)) {
            RoundIcon(symbol: exampleOrder < 0 ? "speaker.wave.2.fill" : "speaker.wave.1.fill",
                      tint: Brand.coral, size: size, minimal: model.minimal)
        }
        .buttonStyle(.plain)
    }
}

/// One status button: a round icon, filled when it is the word's current status.
private struct StatusButton: View {
    let model: CardModel
    let status: WordStatus?          // nil = "Sonra"
    var size: CGFloat = 30

    var body: some View {
        if let status {
            Button(intent: MarkWordIntent(wordID: model.word.id, status: status, listID: model.listID)) {
                icon(status.widgetSymbol, Brand.status(status), current: model.status == status)
            }
            .buttonStyle(.plain)
        } else {
            Button(intent: LaterIntent(wordID: model.word.id, listID: model.listID)) {
                icon("clock.arrow.circlepath", Brand.teal, current: false)
            }
            .buttonStyle(.plain)
        }
    }

    private func icon(_ symbol: String, _ tint: Color, current: Bool) -> some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.44, weight: .bold))
            .foregroundStyle(current ? Color.white : tint)
            .frame(width: size, height: size)
            .background(Circle().fill(current ? tint : tint.opacity(model.minimal ? 0.1 : 0.16)))
            .overlay(Circle().strokeBorder(tint.opacity(current ? 0 : 0.28), lineWidth: 0.6))
    }
}

/// Medium widget: the four choices as a 2×2 pad (Öğreniyorum Neredeyse / Öğrendim Sonra).
private struct StatusPad: View {
    let model: CardModel
    var size: CGFloat = 30
    var spacing: CGFloat = 6

    var body: some View {
        VStack(spacing: spacing) {
            HStack(spacing: spacing) {
                StatusButton(model: model, status: .learning, size: size)
                StatusButton(model: model, status: .almost, size: size)
            }
            HStack(spacing: spacing) {
                StatusButton(model: model, status: .known, size: size)
                StatusButton(model: model, status: nil, size: size)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: size * 0.6, style: .continuous)
                .fill(Color.primary.opacity(0.045))
                .padding(-4)
        )
    }
}

/// Small widget: the four choices in one row.
private struct StatusStrip: View {
    let model: CardModel
    var size: CGFloat = 27

    var body: some View {
        HStack(spacing: 0) {
            StatusButton(model: model, status: .learning, size: size)
            Spacer(minLength: 2)
            StatusButton(model: model, status: .almost, size: size)
            Spacer(minLength: 2)
            StatusButton(model: model, status: .known, size: size)
            Spacer(minLength: 2)
            StatusButton(model: model, status: nil, size: size)
        }
    }
}

extension WordStatus {
    /// Filled symbols read better at widget size.
    var widgetSymbol: String {
        switch self {
        case .learning: "arrow.counterclockwise"
        case .almost: "circle.lefthalf.filled"
        case .known: "checkmark"
        }
    }
}

private struct DictionaryButton: View {
    let model: CardModel
    var size: CGFloat = 30

    var body: some View {
        Link(destination: DeepLink.word(model.word.id)) {
            RoundIcon(symbol: "character.book.closed.fill", tint: Brand.amber, size: size, minimal: model.minimal)
        }
    }
}

// MARK: - Widget families

struct MediumCard: View {
    let model: CardModel

    var body: some View {
        // Word on top; translation and example on the left, the four choices as a pad on the right.
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                WordLine(model: model, size: 24)
                Spacer(minLength: 2)
                DictionaryButton(model: model, size: 30)
                SpeakButton(wordID: model.word.id, model: model, size: 30)
            }
            Spacer(minLength: 3)
            HairLine()
            Spacer(minLength: 3)
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 0) {
                    TranslationLine(model: model, size: 19)
                    Spacer(minLength: 3)
                    HairLine()
                    Spacer(minLength: 3)
                    if let example = model.example {
                        ExampleBlock(model: model, example: example, size: 13, inlineSpeaker: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                StatusPad(model: model, size: 30)
            }
        }
        .frame(maxHeight: .infinity)
    }
}

struct SmallCard: View {
    let model: CardModel
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 5) {
                if model.settings.showFlags {
                    LanguageMark(language: model.targetMark, symbol: model.settings.languageSymbol, size: 16)
                }
                Text(model.word.level.rawValue)
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
                SpeakButton(wordID: model.word.id, model: model, size: 25)
            }
            Text(model.ru(model.word.lemma))
                .font(.system(size: 23, weight: model.settings.boldFont ? .heavy : .bold, design: .rounded))
                .foregroundStyle(model.minimal ? Color.primary : Brand.word(scheme))
                .lineLimit(1)
                .minimumScaleFactor(0.45)
            if model.showTranslit {
                HStack(spacing: 3) {
                    TranslitGlyph(size: 10)
                    Text(model.word.translit).font(.system(size: 12)).italic().foregroundStyle(.secondary).lineLimit(1)
                }
            }
            HairLine().padding(.vertical, 2)
            if model.hideTranslation {
                Button(intent: RevealIntent(wordID: model.word.id)) {
                    Label(model.lang.text("Göster", "Show"), systemImage: "eye.slash")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Brand.teal)
                }
                .buttonStyle(.plain)
            } else {
                Text(model.word.translation(model.lang))
                    .font(.system(size: 15, weight: .semibold))
                    .lineLimit(model.showTranslit ? 1 : 2)
                    .minimumScaleFactor(0.65)
            }
            Spacer(minLength: 0)
            StatusStrip(model: model, size: 27)
        }
    }
}

struct LargeCard: View {
    let model: CardModel

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                WordLine(model: model, size: 26)
                Spacer(minLength: 2)
                DictionaryButton(model: model, size: 34)
                SpeakButton(wordID: model.word.id, model: model, size: 34)
            }
            HStack(spacing: 6) {
                Chip(text: model.word.level.rawValue, tint: Brand.teal)
                Chip(text: model.word.pos.title(model.lang), tint: Brand.amber)
                if let aspect = model.word.aspect, !aspect.isEmpty {
                    Chip(text: aspect == "perfective" ? "СВ" : "НСВ", tint: Brand.coral)
                }
                Spacer()
            }
            HairLine()
            TranslationLine(model: model, size: 21)
            HairLine()
            ForEach([model.example, model.extraExample].compactMap { $0 }, id: \.id) { example in
                HStack(alignment: .center, spacing: 6) {
                    ExampleBlock(model: model, example: example, size: 14.5, lines: 2)
                    Spacer(minLength: 2)
                    SpeakButton(wordID: model.word.id, exampleOrder: example.order, model: model, size: 32)
                }
            }
            Spacer(minLength: 0)
            HStack(spacing: 5) {
                ForEach(WordStatus.allCases, id: \.self) { status in
                    Button(intent: MarkWordIntent(wordID: model.word.id, status: status, listID: model.listID)) {
                        StatusPill(symbol: status.symbol, title: status.title(model.lang), caption: model.nextGap(status),
                                   tint: Brand.status(status), current: model.status == status)
                    }
                    .buttonStyle(.plain)
                }
                Button(intent: LaterIntent(wordID: model.word.id, listID: model.listID)) {
                    StatusPill(symbol: "clock.arrow.circlepath", title: model.lang.text("Sonra", "Later"),
                               caption: intervalText(Engine.laterDelay / 86_400, model.lang),
                               tint: Brand.teal, current: false)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// Large widget: a status with when the word comes back.
private struct StatusPill: View {
    let symbol: String
    let title: String
    let caption: String
    let tint: Color
    let current: Bool

    var body: some View {
        VStack(spacing: 1) {
            HStack(spacing: 3) {
                Image(systemName: symbol).font(.system(size: 11, weight: .bold))
                Text(title).font(.system(size: 11.5, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.65)
            }
            Text(caption).font(.system(size: 10, weight: .medium)).opacity(0.8).lineLimit(1)
        }
        .foregroundStyle(current ? .white : tint)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(tint.opacity(current ? 1 : 0.14)))
    }
}

struct Chip: View {
    let text: String
    let tint: Color

    var body: some View {
        Text(text)
            .font(.system(size: 10.5, weight: .bold, design: .rounded))
            .lineLimit(1)
            .fixedSize()
            .foregroundStyle(tint)
            .padding(.horizontal, 7).padding(.vertical, 2.5)
            .background(tint.opacity(0.13), in: Capsule())
    }
}

struct LockRectangularCard: View {
    let model: CardModel

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 4) {
                Image(systemName: "text.bubble.fill").font(.system(size: 11))
                Text(model.ru(model.word.lemma)).font(.system(size: 15, weight: .bold)).lineLimit(1).minimumScaleFactor(0.6)
            }
            if model.showTranslit {
                HStack(spacing: 4) {
                    Image(systemName: "character.textbox").font(.system(size: 10))
                    Text(model.word.translit).font(.system(size: 13)).italic().lineLimit(1)
                }
            }
            HStack(spacing: 4) {
                Text(model.lang.code).font(.system(size: 9, weight: .heavy))
                    .padding(.horizontal, 3).background(.primary.opacity(0.2), in: RoundedRectangle(cornerRadius: 3))
                Text(model.hideTranslation ? "•••" : model.word.translation(model.lang))
                    .font(.system(size: 13, weight: .medium)).lineLimit(1).minimumScaleFactor(0.7)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
