import SwiftUI
import UserNotifications

/// Slovo's whole interface. The standalone Slovo app shows it as its window; Fuad Player shows it
/// full screen when you open Slovo there (both build from these same files).
struct SlovoRootView: View {
    @Bindable var model: AppModel
    /// Set by a host app (Fuad Player): shows a close button that returns to the host.
    var onClose: (() -> Void)?
    /// The standalone app follows the Appearance setting; inside Fuad Player the host's dark look stays.
    var appliesColorScheme = true

    var body: some View {
        NavigationStack {
            SlovoHomeView()
                .toolbar {
                    if let onClose {
                        ToolbarItem(placement: .topBarLeading) {
                            Button {
                                onClose()
                            } label: {
                                Image(systemName: "xmark")
                            }
                            .accessibilityLabel("Kapat")
                        }
                    }
                }
        }
        .environment(model)
        .tint(Brand.teal)
        .preferredColorScheme(appliesColorScheme ? model.settings.appearance.colorScheme : nil)
        .sheet(item: $model.detailWord) { word in
            WordDetailView(word: word)
                .environment(model)
                .presentationDragIndicator(.visible)
        }
    }
}

/// Things both the standalone app and a host app call at the right moments.
@MainActor
enum SlovoLifecycle {
    /// At launch. `mayEndProcess` says whether the process may quit after background speech
    /// (a host that plays its own audio answers false while it does).
    static func launched(mayEndProcess: @escaping @MainActor () -> Bool = { true }) {
        Backup.restoreAfterMove()
        UNUserNotificationCenter.current().delegate = SlovoNotifications.shared
        ReminderScheduler.registerCategories()
        // A widget speaker tap wakes the app in the background. Once suspended, iOS won't let it open the
        // audio session again (the voice then "speaks" in silence), but a fresh launch always can. So after
        // background speech goes quiet, the process ends itself; the next tap launches it fresh (~50 ms).
        Speaker.backgroundIdleHandler = {
            guard UIApplication.shared.applicationState == .background, mayEndProcess() else { return }
            SpeechLog.add("idle in background: ending the process so the next tap starts fresh")
            SpeechLog.flush()
            exit(0)
        }
    }

    static func becameActive(_ model: AppModel?) {
        model?.refresh()
        ReminderScheduler.reschedule()
    }

    static func enteredBackground() {
        Backup.autoSave()
        Speaker.shared.appDidEnterBackground()
    }

    /// slovo://word/<id> (widget and reminder taps). Returns false for other links.
    @discardableResult
    static func open(_ url: URL, model: AppModel) -> Bool {
        guard url.scheme == "slovo" else { return false }
        if let id = DeepLink.wordID(from: url), let word = ContentDB.shared.word(id) {
            model.detailWord = word
        }
        return true
    }
}

/// Handles reminder taps and their "I know it" / "Again" buttons.
@MainActor
final class SlovoNotifications: NSObject, UNUserNotificationCenterDelegate {
    static let shared = SlovoNotifications()

    /// The model of the Slovo screen, when it exists (a tap on a reminder opens that word).
    var model: AppModel?
    /// Set by a host app: show Slovo (it may not be on screen).
    var present: (() -> Void)?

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
                self.present?()
                self.model?.detailWord = word
            }
            self.model?.refresh()
            ReminderScheduler.reschedule()
        }
        completionHandler()
    }
}
