import AppIntents
import WidgetKit

/// "Edit Widget" options: which words to show, and per-widget overrides of the app's widget settings.
struct WordWidgetConfig: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Günün kelimesi"
    static let description = IntentDescription("Her gün yeni bir kelime öğren.")

    @Parameter(title: "Kelimeler")
    var source: WordSourceEntity?

    @Parameter(title: "Görünüm", default: .app)
    var appearance: AppearanceOverride

    @Parameter(title: "Stil", default: .app)
    var style: StyleOverride

    @Parameter(title: "Bayraklar", default: .app)
    var flags: FlagsOverride

    init() {}

    /// The app's settings with this widget's overrides applied.
    func apply(to settings: SlovoSettings) -> SlovoSettings {
        var s = settings
        switch appearance {
        case .app: break
        case .system: s.widgetAppearance = .system
        case .light: s.widgetAppearance = .light
        case .dark: s.widgetAppearance = .dark
        }
        switch style {
        case .app: break
        case .cool: s.widgetStyle = .cool
        case .minimal: s.widgetStyle = .minimal
        }
        switch flags {
        case .app: break
        case .on: s.showFlags = true
        case .off: s.showFlags = false
        }
        return s
    }

    var listID: String? {
        guard let id = source?.id, id != WordSourceEntity.picksID else { return nil }
        return id
    }
}

struct WordSourceEntity: AppEntity {
    static let picksID = "picks"
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Kelime kaynağı"
    static let defaultQuery = WordSourceQuery()

    let id: String
    let name: String
    let subtitle: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "\(subtitle)")
    }

    static var picks: WordSourceEntity {
        WordSourceEntity(id: picksID, name: "Slovo seçkisi", subtitle: "Günün kelimesi")
    }

    init(id: String, name: String, subtitle: String) {
        self.id = id
        self.name = name
        self.subtitle = subtitle
    }

    init(list: WordList) {
        self.init(id: list.id, name: "\(list.icon) \(list.name)",
                  subtitle: "\(list.wordIDs.count) kelime · \(list.lang.turkishName)")
    }
}

struct WordSourceQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [WordSourceEntity] {
        try await suggestedEntities().filter { identifiers.contains($0.id) }
    }

    func suggestedEntities() async throws -> [WordSourceEntity] {
        [.picks] + Store.state().lists.map(WordSourceEntity.init(list:))
    }

    func defaultResult() async -> WordSourceEntity? { .picks }
}

enum AppearanceOverride: String, AppEnum {
    case app, system, light, dark
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Görünüm"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .app: "Uygulamayla aynı", .system: "Sistem", .light: "Açık", .dark: "Koyu",
    ]
}

enum StyleOverride: String, AppEnum {
    case app, cool, minimal
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Stil"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .app: "Uygulamayla aynı", .cool: "Canlı", .minimal: "Sade",
    ]
}

enum FlagsOverride: String, AppEnum {
    case app, on, off
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Bayraklar"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .app: "Uygulamayla aynı", .on: "Göster", .off: "Gizle",
    ]
}

// MARK: - List-driven widgets

extension Engine {
    /// Words of a list for the widget timeline: the current one plus the next slots.
    static func listSchedule(listID: String, now: Date = .now, slots: Int) -> [(date: Date, word: Word)] {
        let settings = Store.settings()
        let step = interval(settings)
        let (list, cursor): (WordList?, ListCursor) = Store.updateState { state in
            guard let list = state.lists.first(where: { $0.id == listID }), !list.wordIDs.isEmpty else {
                return (nil, ListCursor(index: 0, since: now))
            }
            var cursor = state.listCursors[listID] ?? ListCursor(index: 0, since: now)
            let elapsed = now.timeIntervalSince(cursor.since)
            if elapsed >= step {
                let k = Int(elapsed / step)
                cursor.index += k
                cursor.since = cursor.since.addingTimeInterval(Double(k) * step)
            }
            state.listCursors[listID] = cursor
            return (list, cursor)
        }
        guard let list else { return [] }
        let ids = list.wordIDs
        return (0...slots).compactMap { k in
            let id = ids[(cursor.index + k) % ids.count]
            let date = k == 0 ? now : cursor.since.addingTimeInterval(Double(k) * step)
            return db.word(id).map { (date: date, word: $0) }
        }
    }

    static func nextInList(_ listID: String, now: Date = .now) {
        Store.updateState { state in
            var cursor = state.listCursors[listID] ?? ListCursor(index: 0, since: now)
            cursor.index += 1
            cursor.since = now
            state.listCursors[listID] = cursor
        }
        WidgetCenter.shared.reloadAllTimelines()
    }
}
