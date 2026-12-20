import SwiftUI
import WidgetKit

@main
struct SlovoWidgetBundle: WidgetBundle {
    var body: some Widget {
        WordWidget()
        QuizWidget()
        LockScreenWidget()
    }
}

struct WordEntry: TimelineEntry {
    let date: Date
    let model: CardModel?
    var celebration: CelebrationModel? = nil
}

/// Puts the "Öğrendin!" card first when a word was just learned; the next word follows when it ends.
func withCelebration(_ entries: [WordEntry], now: Date = .now) -> [WordEntry] {
    let state = Store.state()
    guard let c = state.celebration, c.until > now, let first = entries.first, let model = first.model,
          let word = ContentDB.shared.word(c.wordID) else { return entries }
    let party = WordEntry(date: now, model: model, celebration: CelebrationModel(celebration: c, word: word, settings: model.settings))
    let next = WordEntry(date: c.until, model: model)
    return [party, next] + entries.dropFirst().filter { $0.date > c.until }
}

struct WordProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> WordEntry {
        WordEntry(date: .now, model: CardModel.placeholder)
    }

    func snapshot(for configuration: WordWidgetConfig, in context: Context) async -> WordEntry {
        if context.isPreview { return placeholder(in: context) }
        return entries(configuration, slots: 0).first ?? placeholder(in: context)
    }

    func timeline(for configuration: WordWidgetConfig, in context: Context) async -> Timeline<WordEntry> {
        let entries = withCelebration(entries(configuration, slots: 6))
        return Timeline(entries: entries.isEmpty ? [placeholder(in: context)] : entries, policy: .atEnd)
    }

    private func entries(_ config: WordWidgetConfig, slots: Int) -> [WordEntry] {
        let settings = config.apply(to: Store.settings())
        let state = Store.state()
        func revealed(_ word: Word, _ base: Bool) -> Bool { base || state.revealedWord == word.id }
        if let listID = config.listID {
            let items = Engine.listSchedule(listID: listID, slots: slots)
            if !items.isEmpty {
                return items.map { item in
                    WordEntry(date: item.date, model: CardModel(
                        word: item.word, settings: settings, revealed: revealed(item.word, false),
                        status: state.progress[item.word.id]?.status, listID: listID,
                        progress: state.progress[item.word.id]))
                }
            }
        }
        return Engine.schedule(slots: slots).map { item in
            WordEntry(date: item.date, model: CardModel(
                word: item.word, settings: settings, revealed: revealed(item.word, item.revealed),
                status: state.progress[item.word.id]?.status,
                progress: state.progress[item.word.id]))
        }
    }
}

/// Lock screen widgets follow the daily picks.
struct PicksProvider: TimelineProvider {
    func placeholder(in context: Context) -> WordEntry { WordEntry(date: .now, model: CardModel.placeholder) }

    func getSnapshot(in context: Context, completion: @escaping (WordEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : (entries(0).first ?? placeholder(in: context)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WordEntry>) -> Void) {
        let e = entries(6)
        completion(Timeline(entries: e.isEmpty ? [placeholder(in: context)] : e, policy: .atEnd))
    }

    private func entries(_ slots: Int) -> [WordEntry] {
        let settings = Store.settings()
        let state = Store.state()
        return Engine.schedule(slots: slots).map { item in
            WordEntry(date: item.date, model: CardModel(word: item.word, settings: settings, revealed: item.revealed,
                                                       status: state.progress[item.word.id]?.status))
        }
    }
}

/// Applies the widget appearance setting (system / light / dark) and the card background.
struct WidgetChrome<Content: View>: View {
    let settings: SlovoSettings
    @ViewBuilder let content: Content
    @Environment(\.colorScheme) private var systemScheme

    var body: some View {
        let scheme = settings.widgetAppearance.colorScheme ?? systemScheme
        content
            .environment(\.colorScheme, scheme)
            .containerBackground(for: .widget) {
                Rectangle().fill(Brand.cardBackground(settings.widgetStyle, scheme))
            }
    }
}

struct WordWidgetView: View {
    let entry: WordEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if let model = entry.model {
            WidgetChrome(settings: model.settings) {
                if let party = entry.celebration {
                    CelebrationCard(party: party, family: family)
                        .transition(.push(from: .bottom))
                } else {
                    Group {
                        switch family {
                        case .systemSmall: SmallCard(model: model).widgetURL(DeepLink.word(model.word.id))
                        case .systemLarge: LargeCard(model: model)
                        default: MediumCard(model: model)
                        }
                    }
                    .transition(.push(from: .bottom))
                }
            }
        } else {
            Text(Store.settings().shownTranslation.text("Kelime yükleniyor…", "Loading word…"))
                .containerBackground(.fill.tertiary, for: .widget)
        }
    }
}

struct WordWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "WordWidget", intent: WordWidgetConfig.self, provider: WordProvider()) { entry in
            WordWidgetView(entry: entry)
        }
        .configurationDisplayName("Günün kelimesi")
        .description("Her gün yeni kelimeler: telaffuz, örnek cümle ve çeviri.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .containerBackgroundRemovable(false)
    }
}

// MARK: - Lock screen

struct LockScreenView: View {
    let entry: WordEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if let model = entry.model {
            Group {
                switch family {
                case .accessoryInline:
                    Text("\(model.ru(model.word.lemma)) · \(model.hideTranslation ? "•••" : model.word.translation(model.lang))")
                default:
                    LockRectangularCard(model: model)
                }
            }
            .widgetURL(DeepLink.word(model.word.id))
            .containerBackground(.clear, for: .widget)
        } else {
            Text("Slovo").containerBackground(.clear, for: .widget)
        }
    }
}

struct LockScreenWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LockScreenWidget", provider: PicksProvider()) { entry in
            LockScreenView(entry: entry)
        }
        .configurationDisplayName("Kilit ekranı kelimesi")
        .description("Kelime, okunuş ve çeviri kilit ekranında.")
        .supportedFamilies([.accessoryRectangular, .accessoryInline])
    }
}
