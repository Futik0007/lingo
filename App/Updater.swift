import Foundation
import Observation
import SwiftUI
import UIKit

/// GitHub'da yeni build var mı bakar, varsa .ipa'yı AltStore'a verir.
/// CI her push'ta Slovo.ipa ve version.json'ı (herkese açık) reponun "latest" sürümüne koyar;
/// AltStore indirip uygulamanın üstüne kurar, veriler korunur.
@MainActor
@Observable
final class Updater {
    struct RemoteVersion: Decodable {
        let version: String
        let build: Int
        let commit: String?
    }

    enum State: Equatable {
        case idle
        case checking
        case upToDate
        case available(version: String, build: Int)
        case failed(String)
    }

    static let shared = Updater()
    static let repo = "Futik0007/lingo"
    static let versionURL = URL(string: "https://github.com/\(repo)/releases/latest/download/version.json")!
    static let ipaURL = "https://github.com/\(repo)/releases/latest/download/Slovo.ipa"

    private(set) var state: State = .idle
    /// Ana ekranda bir kez gösterilen "güncelleme var" uyarısı.
    var showPrompt = false
    private var lastCheck = Date.distantPast

    var currentVersion: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?" }
    var currentBuild: Int { Int(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "") ?? 0 }

    /// Otomatik kontrol: en fazla 30 dakikada bir.
    func checkIfDue() {
        guard Date().timeIntervalSince(lastCheck) > 1800 else { return }
        Task { await check(automatic: true) }
    }

    func check(automatic: Bool = false) async {
        lastCheck = Date()
        state = .checking
        do {
            var request = URLRequest(url: Self.versionURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
            request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                state = .failed("Güncelleme sunucusuna ulaşılamadı.")
                return
            }
            let remote = try JSONDecoder().decode(RemoteVersion.self, from: data)
            if remote.build > currentBuild {
                state = .available(version: remote.version, build: remote.build)
                let key = "updatePromptShownBuild"
                if automatic, UserDefaults.standard.integer(forKey: key) != remote.build {
                    UserDefaults.standard.set(remote.build, forKey: key)
                    showPrompt = true
                }
            } else {
                state = .upToDate
            }
        } catch {
            state = .failed("İnternet bağlantısı yok.")
        }
    }

    /// AltStore'u açar; yeni .ipa'yı indirip bu uygulamanın üstüne kurar.
    func installUpdate() {
        var components = URLComponents()
        components.scheme = "altstore"
        components.host = "install"
        components.queryItems = [URLQueryItem(name: "url", value: Self.ipaURL)]
        guard let url = components.url else { return }
        UIApplication.shared.open(url) { opened in
            if !opened {
                Task { @MainActor in
                    Updater.shared.state = .failed("Bu iPhone'da AltStore yüklü değil.")
                }
            }
        }
    }
}

/// Ayarlar'daki güncelleme bölümü.
struct UpdateSection: View {
    @State private var updater = Updater.shared

    var body: some View {
        Section {
            switch updater.state {
            case let .available(version, build):
                Button {
                    updater.installUpdate()
                } label: {
                    Label("Güncelle: \(version) (build \(build))", systemImage: "arrow.down.circle.fill")
                }
            case .upToDate:
                Label("En son sürüm yüklü", systemImage: "checkmark.circle")
                    .foregroundStyle(.secondary)
            case .checking:
                HStack(spacing: 8) {
                    ProgressView()
                    Text("Kontrol ediliyor…").foregroundStyle(.secondary)
                }
            case let .failed(message):
                Label(message, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.secondary)
            case .idle:
                EmptyView()
            }
            Button {
                Task { await updater.check() }
            } label: {
                Label("Güncellemeleri denetle", systemImage: "arrow.clockwise")
            }
            LabeledContent("Yüklü build", value: "\(updater.currentVersion) (\(updater.currentBuild))")
        } header: {
            Text("Güncelleme")
        } footer: {
            Text("Güncelle'ye basınca AltStore açılır ve yeni sürümü kurar. Kelimeler ve ilerlemen korunur.")
        }
    }
}
