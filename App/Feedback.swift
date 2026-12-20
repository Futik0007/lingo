import UIKit
import AudioToolbox

/// Small sounds and haptics for answers and milestones ("Sound effects" setting).
@MainActor
enum Feedback {
    static func correct() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        play(1057)                     // short "tink"
    }

    static func wrong() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
        play(1053)
    }

    static func learned() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        play(1054)
    }

    static func tap() {
        UISelectionFeedbackGenerator().selectionChanged()
    }

    private static func play(_ id: SystemSoundID) {
        guard Store.settings().soundEffects else { return }
        AudioServicesPlaySystemSound(id)
    }
}
