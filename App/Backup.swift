import SwiftUI
import UniformTypeIdentifiers
import WidgetKit

/// Progress backup. The app is installed with a free Apple ID and stops opening after 7 days until it is
/// reinstalled; deleting it would also delete the progress. So:
/// - every time the app goes to the background it writes `Slovo-yedek.json` to its Documents folder, which the
///   Files app shows under "On My iPhone › Slovo" (survives reinstalls, not deleting the app);
/// - Settings can export a copy anywhere (iCloud Drive survives deleting the app) and restore one.
struct BackupFile: Codable {
    var version = 1
    var created: Date
    var settings: SlovoSettings
    var state: LearningState
}

enum Backup {
    static let fileName = "Slovo-yedek.json"

    static var autoURL: URL? {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?.appendingPathComponent(fileName)
    }

    private static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .secondsSince1970
        e.outputFormatting = [.sortedKeys]
        return e
    }()

    private static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .secondsSince1970
        return d
    }()

    static func current(now: Date = .now) -> BackupFile {
        BackupFile(created: now, settings: Store.settings(), state: Store.state())
    }

    static func encode(_ file: BackupFile) throws -> Data { try encoder.encode(file) }

    /// Writes the automatic copy (only when there is progress to keep).
    static func autoSave() {
        // Never replace the copy that is still waiting to be brought over (see restoreAfterMove).
        if Store.usesVault { guard case .data = Vault.read("moved") else { return } }
        let file = current()
        guard !file.state.progress.isEmpty || !file.state.history.isEmpty, let url = autoURL,
              let data = try? encode(file) else { return }
        try? data.write(to: url, options: .atomic)
    }

    static var lastAutoSave: Date? {
        guard let url = autoURL else { return nil }
        return (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
    }

    /// Reads a backup and checks it before anything is replaced.
    static func read(_ data: Data) throws -> BackupFile {
        let file = try decoder.decode(BackupFile.self, from: data)
        guard file.version == 1 else { throw CocoaError(.fileReadCorruptFile) }
        return file
    }

    /// First launch after moving from the App Group to the shared keychain (Fuad Sign instead of AltStore): the old
    /// container is out of reach, but the automatic copy in Documents came along. The widget may already have started
    /// a fresh state, so the copy wins whenever it knows at least as many words.
    static func restoreAfterMove() {
        guard Store.usesVault, case .missing = Vault.read("moved") else { return }
        if let url = autoURL, let data = try? Data(contentsOf: url) {
            guard let file = try? read(data) else {
                // Unreadable: keep it for a manual look, and go on.
                try? data.write(to: url.deletingLastPathComponent().appendingPathComponent("Slovo-yedek-eski.json"))
                Vault.write(Data("1".utf8), "moved")
                return
            }
            if file.state.progress.count >= Store.state().progress.count { restore(file) }
            guard Store.state().progress.count >= file.state.progress.count else { return } // not saved: try again next time
        }
        Vault.write(Data("1".utf8), "moved")
    }

    static func restore(_ file: BackupFile) {
        Store.saveSettings(file.settings)
        Store.updateState { $0 = file.state }
        WidgetCenter.shared.reloadAllTimelines()
    }
}

/// The export / import wrapper for the system file dialogs.
struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self.data = data
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

/// Settings section: last automatic copy, export and restore.
struct BackupSection: View {
    @Environment(AppModel.self) private var model
    @State private var exporting = false
    @State private var importing = false
    @State private var document: BackupDocument?
    @State private var pending: BackupFile?
    @State private var message: String?

    var body: some View {
        Section {
            if let date = Backup.lastAutoSave {
                LabeledContent("Otomatik yedek", value: date.formatted(date: .abbreviated, time: .shortened))
            }
            Button {
                if let data = try? Backup.encode(Backup.current()) {
                    document = BackupDocument(data: data)
                    exporting = true
                }
            } label: {
                Label("Yedeği dışa aktar", systemImage: "square.and.arrow.up")
            }
            Button { importing = true } label: {
                Label("Yedekten geri yükle", systemImage: "square.and.arrow.down")
            }
        } header: {
            Text("Yedek")
        } footer: {
            Text("Uygulama her kapandığında ilerlemeni Dosyalar › iPhone'umda › Slovo içine kaydeder. Uygulamayı silmeden önce yedeği iCloud Drive'a aktar; yeniden kurunca oradan geri yükle.")
        }
        .fileExporter(isPresented: $exporting, document: document, contentType: .json,
                      defaultFilename: "Slovo-yedek-\(Date.now.formatted(.iso8601.year().month().day()))") { result in
            if case .failure = result { message = "Yedek kaydedilemedi." }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            guard case .success(let url) = result else { return }
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            do {
                pending = try Backup.read(Data(contentsOf: url))
            } catch {
                message = "Bu dosya bir Slovo yedeği değil."
            }
        }
        .confirmationDialog("Yedek geri yüklensin mi?", isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
                            titleVisibility: .visible) {
            Button("Geri yükle", role: .destructive) {
                if let pending {
                    Backup.restore(pending)
                    model.reloadAfterRestore()
                    message = "Yedek geri yüklendi: \(pending.state.knownIDs.count) öğrenilmiş kelime."
                }
                pending = nil
            }
        } message: {
            if let pending {
                Text("\(pending.created.formatted(date: .abbreviated, time: .shortened)) tarihli yedek: \(pending.state.progress.count) işaretli kelime. Şu anki ilerlemenin yerine geçer.")
            }
        }
        .alert(message ?? "", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("Tamam", role: .cancel) {}
        }
    }
}
