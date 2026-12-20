import Foundation
import SQLite3

/// Read-only access to the bundled word database. All words are small enough to keep in memory.
final class ContentDB: @unchecked Sendable {
    static let shared = ContentDB()

    let words: [Word]
    private let byID: [Int: Word]
    private let db: OpaquePointer?
    private let lock = NSLock()
    private var exampleCache: [Int: [Example]] = [:]

    private init() {
        var handle: OpaquePointer?
        if let url = Bundle.main.url(forResource: "slovo", withExtension: "sqlite") {
            sqlite3_open_v2(url.path, &handle, SQLITE_OPEN_READONLY | SQLITE_OPEN_FULLMUTEX, nil)
        }
        db = handle
        var loaded: [Word] = []
        Self.query(handle, """
            SELECT id, lemma, bare, pos, level, freq_rank, topics, tr, en, translit, ipa,
                   gender, aspect, partner, forms, essential, lang, emoji, speak_ipa FROM words ORDER BY id
            """) { s in
            loaded.append(Word(
                id: Int(sqlite3_column_int(s, 0)),
                lang: TargetLanguage(rawValue: Self.text(s, 16) ?? "") ?? .ru,
                lemma: Self.text(s, 1) ?? "",
                bare: Self.text(s, 2) ?? "",
                pos: PartOfSpeech(rawValue: Self.text(s, 3) ?? "") ?? .other,
                level: CEFRLevel(rawValue: Self.text(s, 4) ?? "") ?? .a1,
                freqRank: Int(sqlite3_column_int(s, 5)),
                topics: (Self.text(s, 6) ?? "").split(separator: ",").compactMap { Topic(rawValue: String($0)) },
                tr: Self.text(s, 7) ?? "",
                en: Self.text(s, 8) ?? "",
                translit: Self.text(s, 9) ?? "",
                ipa: Self.text(s, 10),
                speakIPA: Self.text(s, 18),
                gender: Self.text(s, 11),
                aspect: Self.text(s, 12),
                partners: (Self.text(s, 13) ?? "").split(separator: ",").map(String.init),
                formsJSON: Self.text(s, 14),
                essential: sqlite3_column_int(s, 15) == 1,
                emoji: Self.text(s, 17)
            ))
        }
        words = loaded
        byID = Dictionary(uniqueKeysWithValues: loaded.map { ($0.id, $0) })
    }

    func word(_ id: Int) -> Word? { byID[id] }

    func words(in lang: TargetLanguage) -> [Word] { words.filter { $0.lang == lang } }

    func examples(for wordID: Int) -> [Example] {
        lock.lock()
        defer { lock.unlock() }
        if let cached = exampleCache[wordID] { return cached }
        var result: [Example] = []
        Self.query(db, "SELECT id, word_id, ord, text, translit, tr, en, ipa FROM examples WHERE word_id = \(wordID) ORDER BY ord") { s in
            result.append(Example(
                id: Int(sqlite3_column_int(s, 0)),
                wordID: Int(sqlite3_column_int(s, 1)),
                order: Int(sqlite3_column_int(s, 2)),
                text: Self.text(s, 3) ?? "",
                translit: Self.text(s, 4) ?? "",
                tr: Self.text(s, 5) ?? "",
                en: Self.text(s, 6) ?? "",
                ipa: Self.spans(Self.text(s, 7))
            ))
        }
        exampleCache[wordID] = result
        return result
    }

    func firstExample(for wordID: Int) -> Example? { examples(for: wordID).first }

    // MARK: - SQLite helpers

    private static func query(_ db: OpaquePointer?, _ sql: String, row: (OpaquePointer) -> Void) {
        guard let db else { return }
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK, let stmt else { return }
        defer { sqlite3_finalize(stmt) }
        while sqlite3_step(stmt) == SQLITE_ROW { row(stmt) }
    }

    private static func text(_ s: OpaquePointer, _ i: Int32) -> String? {
        guard let c = sqlite3_column_text(s, i) else { return nil }
        return String(cString: c)
    }

    private static func spans(_ json: String?) -> [IPASpan] {
        guard let data = json?.data(using: .utf8),
              let raw = try? JSONSerialization.jsonObject(with: data) as? [[Any]] else { return [] }
        return raw.compactMap { item in
            guard item.count == 3, let s = item[0] as? Int, let l = item[1] as? Int, let ipa = item[2] as? String else { return nil }
            return IPASpan(start: s, length: l, ipa: ipa)
        }
    }
}

// MARK: - Grammar tables decoded from the forms JSON

struct WordForms: Decodable, Sendable {
    struct Conjugation: Decodable, Sendable {
        let imperative: [String]
        let past: [String]
        let present: [String]
    }
    struct Declension: Decodable, Sendable {
        let sg: [String]?
        let pl: [String]?
        let m: [String]?
        let f: [String]?
        let n: [String]?
    }

    let conj: Conjugation?
    let decl: Declension?
    let short: [String]?
    let comparative: String?

    static func decode(_ json: String?) -> WordForms? {
        guard let data = json?.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(WordForms.self, from: data)
    }
}

extension String {
    /// Removes the combining acute accent used as a stress mark.
    var withoutStress: String { replacingOccurrences(of: "\u{0301}", with: "") }

    /// For display only: system fonts centre the acute over the whole of "ы", so it lands on the
    /// soft-sign half. Writing the letter as "ь" + dotless "ı" draws the same shape, and the mark
    /// then sits on the bar where Russian puts it. Speech and stored text keep the real letter.
    var stressShown: String {
        // Check scalars: Swift's String.contains works on whole characters ("ы́" is one), so it
        // would never see the combining mark on its own.
        guard unicodeScalars.contains("\u{0301}") else { return self }
        return replacingOccurrences(of: "ы\u{0301}", with: "ь\u{0131}\u{0301}")
            .replacingOccurrences(of: "Ы\u{0301}", with: "Ь\u{0049}\u{0301}")
    }
}
