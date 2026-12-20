import AVFoundation
import Foundation

/// A small diagnostic log for speech: one line per event, in the App Group container, shared by the
/// app and the widget extension. Speech sometimes stays silent on the phone even for a word that worked
/// a minute earlier; this records what differed (which process ran the tap, whether the audio session
/// opened, whether the voice started and finished).
/// Read it from the Mac (the app's copy in Documents):
///   xcrun devicectl device copy from --device <UDID> --domain-type appDataContainer \
///     --domain-identifier com.fuad.slovo --source Documents/speech-log.txt --destination ./speech-log.txt
enum SpeechLog {
    private static let maxLines = 400
    private static let queue = DispatchQueue(label: "SpeechLog")
    private static var url: URL { Store.baseURL.appendingPathComponent("speech-log.txt") }

    /// "app" or "widget": the process that runs this code.
    static var process: String { Bundle.main.bundleURL.pathExtension == "appex" ? "widget" : "app" }

    static func add(_ message: String) {
        let stamp = Date().formatted(.iso8601.year().month().day().time(includingFractionalSeconds: true))
        let line = "\(stamp) [\(process)] \(message)\n"
        queue.async {
            var text = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
            text += line
            let lines = text.split(separator: "\n", omittingEmptySubsequences: true)
            if lines.count > maxLines { text = lines.suffix(maxLines).joined(separator: "\n") + "\n" }
            try? text.write(to: url, atomically: true, encoding: .utf8)
            // The Mac can't read the App Group folder (devicectl access policy) but can read the app's own
            // Documents, so the app keeps a copy there. Lines from the widget arrive with the next app line.
            if process == "app", let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
                try? text.write(to: docs.appendingPathComponent("speech-log.txt"), atomically: true, encoding: .utf8)
            }
        }
    }

    /// Waits until queued lines are written (before the process ends on purpose).
    static func flush() { queue.sync {} }

    /// The audio situation at the moment of a tap.
    static func audioState() -> String {
        let s = AVAudioSession.sharedInstance()
        let outputs = s.currentRoute.outputs.map { $0.portType.rawValue }.joined(separator: ",")
        return "category=\(s.category.rawValue) otherAudio=\(s.isOtherAudioPlaying) volume=\(String(format: "%.2f", s.outputVolume)) route=\(outputs)"
    }
}
