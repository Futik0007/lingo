import SwiftUI
import WidgetKit

/// What the "Öğrendin!" card shows: the word just learned and the new total.
struct CelebrationModel: Sendable {
    let word: Word
    let total: Int
    let isMilestone: Bool
    let kind: Celebration.Kind
    let gapDays: Double?
    let settings: SlovoSettings

    init(celebration: Celebration, word: Word, settings: SlovoSettings) {
        self.word = word
        self.total = celebration.total
        self.kind = celebration.kind ?? .known
        self.isMilestone = kind == .known && celebration.isMilestone
        self.gapDays = celebration.gapDays
        self.settings = settings
    }

    // MARK: The note after Öğreniyorum / Neredeyse / Sonra

    var lang: TranslationLanguage { settings.shownTranslation }

    var noteTitle: String {
        switch kind {
        case .learning: WordStatus.learning.title(lang)
        case .almost: WordStatus.almost.title(lang)
        case .later: lang.text("Sonra", "Later")
        case .known: title
        }
    }

    var title: String { isMilestone ? lang.text("Tebrikler!", "Well done!") : lang.text("Öğrendin!", "Learned!") }

    var noteSymbol: String {
        switch kind {
        case .learning: "arrow.counterclockwise"
        case .almost: "circle.lefthalf.filled"
        case .later: "clock.arrow.circlepath"
        case .known: "checkmark"
        }
    }

    var noteTint: Color {
        switch kind {
        case .learning: Brand.status(.learning)
        case .almost: Brand.status(.almost)
        case .later: Brand.teal
        case .known: Brand.known
        }
    }

    /// "Yarın tekrar gelecek", "7 gün sonra tekrar", "20 saat sonra tekrar".
    var noteLine: String {
        guard let days = gapDays else { return lang.text("Tekrar gelecek", "Coming back") }
        let text = intervalText(days, lang)
        if days >= 0.95 && days < 1.5 { return lang.text("Yarın tekrar gelecek", "Back tomorrow") }
        return lang.text("\(text) sonra tekrar gelecek", "Back in \(text)")
    }

    var lemma: String { settings.showStressMarks ? word.lemma.stressShown : word.lemma.withoutStress }
    var translation: String { word.translation(settings.shownTranslation) }

    /// The line under the word: a milestone message on round numbers, otherwise the running total.
    var totalLine: String {
        guard isMilestone else { return lang.text("Toplam \(total) kelime", "\(total) words in total") }
        switch total {
        case 5: return lang.text("İlk 5 kelime! Güzel başlangıç", "First 5 words! Great start")
        case 10: return lang.text("10 kelime! Harika gidiyorsun", "10 words! You're doing great")
        case 25: return lang.text("25 kelime! Durmak yok", "25 words! Keep going")
        case 50: return lang.text("50 kelime! Yarım yüz", "50 words! Halfway to 100")
        case 100: return lang.text("100 kelime! Üç haneli oldun", "100 words! Triple digits")
        case 1000: return lang.text("1000 kelime! İnanılmaz", "1000 words! Incredible")
        default: return lang.text("\(total) kelime! Muhteşem", "\(total) words! Amazing")
        }
    }
}

/// Shown for a few seconds after the ✓ / Öğrendim button, then the next word slides in.
/// Widgets can't vibrate, so the "feel" is visual: a seal that pops in, sparkles and the new total.
struct CelebrationCard: View {
    let party: CelebrationModel
    let family: WidgetFamily
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        if party.kind != .known {
            NoteCard(party: party, family: family)
        } else {
            switch family {
            case .systemSmall: small
            case .systemLarge: large
            default: medium
            }
        }
    }

    private var medium: some View {
        HStack(spacing: 16) {
            Seal(size: 78)
            VStack(alignment: .leading, spacing: 5) {
                title(size: 25)
                wordLine(size: 20)
                totalBadge(size: 13)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var small: some View {
        VStack(spacing: 6) {
            Seal(size: 54)
            title(size: 19)
            Text(party.lemma)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.6)
            totalBadge(size: 11)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var large: some View {
        VStack(spacing: 12) {
            Spacer(minLength: 0)
            Seal(size: 120)
            title(size: 32)
            wordLine(size: 24)
                .multilineTextAlignment(.center)
            totalBadge(size: 15)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func title(size: CGFloat) -> some View {
        Text(party.title)
            .font(.system(size: size, weight: .heavy, design: .rounded))
            .foregroundStyle(Brand.known)
    }

    private func wordLine(size: CGFloat) -> some View {
        VStack(alignment: family == .systemLarge ? .center : .leading, spacing: 1) {
            Text(party.lemma)
                .font(.system(size: size, weight: .bold, design: .rounded))
                .foregroundStyle(Brand.word(scheme))
                .lineLimit(1).minimumScaleFactor(0.5)
            Text(party.translation)
                .font(.system(size: size * 0.7, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1).minimumScaleFactor(0.6)
        }
    }

    private func totalBadge(size: CGFloat) -> some View {
        HStack(spacing: 4) {
            Image(systemName: party.isMilestone ? "trophy.fill" : "sparkles")
            Text(party.totalLine)
        }
        .font(.system(size: size, weight: .semibold, design: .rounded))
        .foregroundStyle(party.isMilestone ? Brand.amber : Brand.known)
        .padding(.horizontal, size * 0.75).padding(.vertical, size * 0.35)
        .background((party.isMilestone ? Brand.amber : Brand.known).opacity(0.14), in: Capsule())
        .lineLimit(1).minimumScaleFactor(0.7)
    }
}

/// A green seal with a check and sparkles around it.
private struct Seal: View {
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(Brand.known.opacity(0.14))
                .frame(width: size * 1.18, height: size * 1.18)
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: size * 0.9, weight: .bold))
                .foregroundStyle(.white, Brand.known)
            sparkle("sparkle", Brand.coral, size * 0.24, x: size * 0.55, y: -size * 0.48)
            sparkle("sparkle", Brand.amber, size * 0.17, x: -size * 0.58, y: size * 0.42)
            sparkle("circle.fill", Brand.tealLight, size * 0.09, x: size * 0.6, y: size * 0.36)
            sparkle("circle.fill", Brand.coral.opacity(0.8), size * 0.07, x: -size * 0.5, y: -size * 0.5)
        }
        .frame(width: size * 1.3, height: size * 1.3)
        .transition(.scale(scale: 0.4).combined(with: .opacity))
    }

    private func sparkle(_ name: String, _ color: Color, _ s: CGFloat, x: CGFloat, y: CGFloat) -> some View {
        Image(systemName: name).font(.system(size: s, weight: .bold)).foregroundStyle(color).offset(x: x, y: y)
    }
}

/// After Öğreniyorum / Neredeyse / Sonra: a short note of when the word comes back, then the next word.
private struct NoteCard: View {
    let party: CelebrationModel
    let family: WidgetFamily
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let big = family == .systemLarge
        let small = family == .systemSmall
        Group {
            if small || big {
                VStack(spacing: big ? 12 : 7) {
                    badge(size: big ? 84 : 48)
                    texts(alignment: .center, title: big ? 28 : 18, line: big ? 16 : 12)
                }
            } else {
                HStack(spacing: 16) {
                    badge(size: 62)
                    texts(alignment: .leading, title: 24, line: 14)
                    Spacer(minLength: 0)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func badge(size: CGFloat) -> some View {
        Image(systemName: party.noteSymbol)
            .font(.system(size: size * 0.42, weight: .heavy))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Circle().fill(party.noteTint.gradient))
            .overlay(Circle().strokeBorder(party.noteTint.opacity(0.25), lineWidth: size * 0.09).padding(-size * 0.09))
            .padding(size * 0.09)
    }

    private func texts(alignment: HorizontalAlignment, title: CGFloat, line: CGFloat) -> some View {
        VStack(alignment: alignment, spacing: 3) {
            Text(party.noteTitle)
                .font(.system(size: title, weight: .heavy, design: .rounded))
                .foregroundStyle(party.noteTint)
            HStack(spacing: 4) {
                Image(systemName: "calendar")
                Text(party.noteLine)
            }
            .font(.system(size: line, weight: .semibold, design: .rounded))
            .foregroundStyle(.secondary)
            .lineLimit(1).minimumScaleFactor(0.7)
            if family != .systemSmall {
                Text("\(party.lemma) · \(party.translation)")
                    .font(.system(size: line * 0.95, weight: .medium))
                    .foregroundStyle(Brand.word(scheme))
                    .lineLimit(1).minimumScaleFactor(0.6)
            }
        }
        .multilineTextAlignment(alignment == .center ? .center : .leading)
    }
}
