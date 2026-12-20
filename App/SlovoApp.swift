import SwiftUI
import UserNotifications

/// The standalone Slovo app. (Inside Fuad Player this file isn't used: Fuad Player shows SlovoRootView itself.)
@main
struct SlovoApp: App {
    @UIApplicationDelegateAdaptor(SlovoAppDelegate.self) private var delegate
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase
    @State private var updater = Updater.shared

    var body: some Scene {
        WindowGroup {
            SlovoRootView(model: model)
                .onOpenURL { url in SlovoLifecycle.open(url, model: model) }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active {
                        SlovoLifecycle.becameActive(model)
                        updater.checkIfDue()
                    } else if phase == .background {
                        SlovoLifecycle.enteredBackground()
                    }
                }
                .onAppear { SlovoNotifications.shared.model = model }
                .alert("Yeni sürüm var", isPresented: $updater.showPrompt) {
                    Button("Güncelle") { updater.installUpdate() }
                    Button("Sonra", role: .cancel) {}
                } message: {
                    if case let .available(version, build) = updater.state {
                        Text("Slovo \(version) (build \(build)) hazır. AltStore açılıp kuracak; ilerlemen korunur.")
                    }
                }
        }
    }
}

final class SlovoAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        MainActor.assumeIsolated { SlovoLifecycle.launched() }
        return true
    }
}
