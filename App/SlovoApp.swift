import SwiftUI
import UserNotifications

@main
struct SlovoApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase
    @State private var updater = Updater.shared

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                HomeView()
            }
            .environment(model)
            .tint(Brand.teal)
            .preferredColorScheme(model.settings.appearance.colorScheme)
            .sheet(item: $model.detailWord) { word in
                WordDetailView(word: word)
                    .environment(model)
                    .presentationDragIndicator(.visible)
            }
            .onOpenURL { url in
                if let id = DeepLink.wordID(from: url), let word = ContentDB.shared.word(id) {
                    model.detailWord = word
                }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    model.refresh()
                    ReminderScheduler.reschedule()
                    updater.checkIfDue()
                } else if phase == .background {
                    Backup.autoSave()
                    Speaker.shared.appDidEnterBackground()
                }
            }
            .onAppear { delegate.model = model }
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

/// Handles notification taps and the "I know it" / "Again" buttons on reminders.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    @MainActor var model: AppModel?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        ReminderScheduler.registerCategories()
        // A widget speaker tap wakes this app in the background. Once suspended, iOS won't let it open the
        // audio session again (the voice then "speaks" in silence), but a fresh launch always can. So after
        // background speech goes quiet, the process ends itself; the next tap launches it fresh (~50 ms).
        Speaker.backgroundIdleHandler = {
            guard UIApplication.shared.applicationState == .background else { return }
            SpeechLog.add("idle in background: ending the process so the next tap starts fresh")
            SpeechLog.flush()
            exit(0)
        }
        return true
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                            withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                            withCompletionHandler completionHandler: @escaping () -> Void) {
        let id = response.notification.request.content.userInfo["wordID"] as? Int
        let action = response.actionIdentifier
        if let id {
            switch action {
            case ReminderScheduler.knownAction: Engine.mark(id, as: .known)
            case ReminderScheduler.againAction: Engine.mark(id, as: .learning)
            default: break
            }
        }
        Task { @MainActor in
            if let id, action == UNNotificationDefaultActionIdentifier, let word = ContentDB.shared.word(id) {
                self.model?.detailWord = word
            }
            self.model?.refresh()
            ReminderScheduler.reschedule()
        }
        completionHandler()
    }
}
