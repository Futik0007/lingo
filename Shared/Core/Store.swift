import Foundation
import WidgetKit

/// JSON files in the App Group container, shared by the app and the widget.
/// Reads and writes go through NSFileCoordinator so both processes see consistent data.
enum Store {
    /// AltStore may rename the App Group (it lists the real names under ALTAppGroups in Info.plist);
    /// an Xcode install keeps the original name.
    static let appGroupID: String = {
        (Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String])?.first ?? "group.com.fuad.slovo"
    }()

    static var baseURL: URL {
        if let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) { return url }
        let url = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private static var stateURL: URL { baseURL.appendingPathComponent("learning.json") }
    private static var settingsURL: URL { baseURL.appendingPathComponent("settings.json") }

    // MARK: Settings

    static func settings() -> SlovoSettings { read(settingsURL) ?? SlovoSettings() }

    static func saveSettings(_ settings: SlovoSettings) {
        write(settings, to: settingsURL)
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: Learning state

    static func state() -> LearningState { read(stateURL) ?? LearningState() }

    /// Read-modify-write under one coordinated write, so app and widget never lose each other's changes.
    @discardableResult
    static func updateState<T>(_ change: (inout LearningState) -> T) -> T {
        var result: T!
        let coordinator = NSFileCoordinator()
        var error: NSError?
        coordinator.coordinate(writingItemAt: stateURL, options: .forMerging, error: &error) { url in
            var state: LearningState = (try? decoder.decode(LearningState.self, from: Data(contentsOf: url))) ?? LearningState()
            result = change(&state)
            if let data = try? encoder.encode(state) { try? data.write(to: url, options: .atomic) }
        }
        if result == nil {
            // Coordination failed: fall back to a plain read-modify-write.
            var state = self.state()
            result = change(&state)
            write(state, to: stateURL)
        }
        return result
    }

    static func resetLearning() {
        updateState { $0 = LearningState() }
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: Plumbing

    private static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .secondsSince1970
        return e
    }()

    private static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .secondsSince1970
        return d
    }()

    private static func read<T: Decodable>(_ url: URL) -> T? {
        var value: T?
        var error: NSError?
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &error) { url in
            value = try? decoder.decode(T.self, from: Data(contentsOf: url))
        }
        return value
    }

    private static func write<T: Encodable>(_ value: T, to url: URL) {
        guard let data = try? encoder.encode(value) else { return }
        var error: NSError?
        NSFileCoordinator().coordinate(writingItemAt: url, options: .forReplacing, error: &error) { url in
            try? data.write(to: url, options: .atomic)
        }
    }
}
