import AVFoundation

/// Speaks Russian words and sentences with the user's voice settings.
/// When stress correction is on, each word carries an IPA attribute built from its stress mark,
/// so homographs like за́мок / замо́к are read correctly.
@MainActor
final class Speaker: NSObject, AVSpeechSynthesizerDelegate {
    static let shared = Speaker()

    /// Replaced when it gets stuck (an utterance that never starts).
    private var synthesizer = AVSpeechSynthesizer()
    /// The utterance that is speaking now. Callbacks for older, cancelled utterances arrive late
    /// and must not end this one or switch the audio session off under it.
    private var currentID: ObjectIdentifier?
    private var waiters: [ObjectIdentifier: CheckedContinuation<Void, Never>] = [:]
    /// Kept alive until their delegate callback is handled, so an identifier is never reused meanwhile.
    private var live: [ObjectIdentifier: AVSpeechUtterance] = [:]
    private var sessionGeneration = 0
    /// Utterances whose didStart arrived.
    private var started: Set<ObjectIdentifier> = []
    /// Callers that only wait until speech starts (widget buttons), not until it ends.
    private var startWaiters: Set<ObjectIdentifier> = []

    /// Short numbers for the diagnostic log (#1, #2…), so start/finish lines can be matched to their tap.
    private var tags: [ObjectIdentifier: Int] = [:]
    private var nextTag = 0
    private func tag(_ id: ObjectIdentifier) -> String { tags[id].map { "#\($0)" } ?? "#?" }

    /// Set by the app: called when speech has been idle for a moment. In the background the app ends its
    /// process there. The speech log showed that a suspended app woken by a widget tap can't open the audio
    /// session (561015905, cannotStartPlaying), while a freshly launched one always could.
    static var backgroundIdleHandler: (() -> Void)?
    /// Set by a host app that plays its own audio (Fuad Player): while it returns true the voice uses the
    /// host's audio session as it is, instead of switching it to spoken audio mixed with others.
    static var keepsHostSession: () -> Bool = { false }
    private var idleGeneration = 0

    /// The app went to the background: without this, a suspended app would wait there with an audio session
    /// it can't reopen, and the next widget tap would be silent.
    func appDidEnterBackground() {
        if currentID == nil { scheduleIdle(after: 1.5) }
    }

    /// First thing a widget tap does, so a pending idle exit can't end the process under it.
    func cancelIdle() { idleGeneration += 1 }

    private func scheduleIdle(after seconds: Double) {
        idleGeneration += 1
        let generation = idleGeneration
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(seconds))
            guard generation == self.idleGeneration, self.currentID == nil, !self.synthesizer.isSpeaking else { return }
            Self.backgroundIdleHandler?()
        }
    }

    /// How long a caller waits: until the voice starts, or until it finishes.
    enum Wait { case started, finished }

    override init() {
        super.init()
        synthesizer.delegate = self
        SpeechLog.add("Speaker created (process start or first use)")
    }

    private func resetSynthesizerLog() { SpeechLog.add("synthesizer reset") }

    // MARK: Public

    func speak(word: Word, until wait: Wait = .finished) async {
        let spans = word.speakIPA.map { [IPASpan(start: 0, length: (word.lemma.withoutStress as NSString).length, ipa: $0)] } ?? []
        await speak(text: word.lemma.withoutStress, spans: spans, lang: word.lang, until: wait)
    }

    func speak(example: Example, until wait: Wait = .finished) async {
        let lang = ContentDB.shared.word(example.wordID)?.lang ?? Store.settings().target
        await speak(text: example.text.withoutStress, spans: example.ipa, lang: lang, until: wait)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        if let id = currentID { complete(id) }
        currentID = nil
        deactivateSessionSoon()
    }

    static func voices(for lang: TargetLanguage) -> [AVSpeechSynthesisVoice] {
        AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.hasPrefix(lang.voiceLanguage) }
            .sorted { ($0.quality.rawValue, $0.name) > ($1.quality.rawValue, $1.name) }
    }

    static func qualityTitle(_ voice: AVSpeechSynthesisVoice) -> String {
        switch voice.quality {
        case .premium: "Premium"
        case .enhanced: "Geliştirilmiş"
        default: "Standart"
        }
    }

    // MARK: Internals

    /// The stored IPA is standard (and shown on the detail screen), but Apple's Russian voice (Milena)
    /// supports only part of it. Measured on the voice by rendering words to audio and comparing them
    /// with its own reading of the plain text:
    /// - ч t͡ɕ came out as a bare "t" (обычный → "abıtnıy"); ɕ, ʂ, ʐ and ɫ were dropped altogether,
    ///   so щ, ш, ж and hard л went missing. tʃʲ, ʃʲ, ʃ, ʒ and l give the same hiss and length as plain text.
    /// - ə was read as "и" and ɐ almost vanished (спасибо → "spisibi"); plain "a" was too long at the end
    ///   and moved the heard stress there. ʌ (pre-stress) and ɤ (reduced) match the voice's own vowels.
    /// - A full "a" at the end (ja, ʲa) pulled the stress to the end in all words tested (мо́ря, неде́ля);
    ///   ɤ keeps it in place, so final -я/-а stays ɤ (история/порция are read as plain text anyway).
    /// - t͡s, ɨ, ɪ, ʲ, x and ɡ work as they are. Unsupported symbols (ă, ɑ) cut the word off.
    /// - After ш/ж/ч/щ the reduced vowel as ɤ also became "и" (груша → "grushi", кушать → "kushit'"); ʌ stays "а".
    /// Since 2026-11-30 IPA is only sent for words whose stress the voice can't know (homographs and
    /// measured mistakes, ~5%); everything else is read as plain text, which this voice does best.
    /// The table was measured on Milena only, so other voices get the stored IPA unchanged.
    static let speechSubstitutions: [(String, String)] = [
        ("t͡ɕə", "tʃʲʌ"), ("ɕːə", "ʃʲʌ"), ("ʂə", "ʃʌ"), ("ʐə", "ʒʌ"),
        ("t͡ɕ", "tʃʲ"), ("ɕː", "ʃʲ"), ("ɕ", "ʃʲ"), ("ʂ", "ʃ"), ("ʐ", "ʒ"), ("ɫ", "l"),
        ("ɐ", "ʌ"), ("ə", "ɤ"), ("ʊ", "u"),
    ]

    static func speechIPA(_ ipa: String, voice: AVSpeechSynthesisVoice?) -> String {
        guard voice?.identifier.contains("Milena") ?? true else { return ipa }
        var out = ipa
        for (stored, voiced) in speechSubstitutions {
            out = out.replacingOccurrences(of: stored, with: voiced)
        }
        return out
    }

    private func speak(text: String, spans: [IPASpan], lang: TargetLanguage, until wait: Wait) async {
        let settings = Store.settings()
        let now = Date()
        let repeated: Bool = Store.updateState { state in
            let again = state.lastSpoken == text && now.timeIntervalSince(state.lastSpokenAt ?? .distantPast) < 8
            state.lastSpoken = again ? nil : text      // a third tap goes back to normal speed
            state.lastSpokenAt = now
            return again
        }

        let voice = settings.voiceID(for: lang).flatMap(AVSpeechSynthesisVoice.init(identifier:))
            ?? AVSpeechSynthesisVoice(language: lang.defaultVoiceLocale).flatMap { v in
                Self.voices(for: lang).first { $0.language == v.language } ?? v }
            ?? Self.voices(for: lang).first
        let attributed = NSMutableAttributedString(string: text)
        if settings.stressCorrection {
            let length = (text as NSString).length
            for span in spans where span.start >= 0 && span.start + span.length <= length {
                attributed.addAttribute(NSAttributedString.Key(AVSpeechSynthesisIPANotationAttribute),
                                        value: Self.speechIPA(span.ipa, voice: voice), range: NSRange(location: span.start, length: span.length))
            }
        }
        let utterance = AVSpeechUtterance(attributedString: attributed)
        utterance.voice = voice
        var rate = AVSpeechUtteranceDefaultSpeechRate * settings.rate.multiplier
        if repeated && settings.slowerOnSecondTap { rate *= 0.65 }
        utterance.rate = max(AVSpeechUtteranceMinimumSpeechRate, min(rate, AVSpeechUtteranceMaximumSpeechRate))
        utterance.pitchMultiplier = settings.pitch.value

        let id = ObjectIdentifier(utterance)
        nextTag += 1
        tags[id] = nextTag
        SpeechLog.add("\(tag(id)) speak \"\(text.prefix(40))\" wait=\(wait) voice=\(utterance.voice?.identifier ?? "nil") ipa=\(settings.stressCorrection) speaking=\(synthesizer.isSpeaking) \(SpeechLog.audioState())")
        idleGeneration += 1   // a new tap cancels a pending idle exit
        guard activateSession() else {
            // Speaking now would be silent, and waiting for it would block the widget. Give up at once;
            // the idle handler then ends the process so the next tap starts fresh.
            SpeechLog.add("\(tag(id)) skipped: no audio session")
            tags.removeValue(forKey: id)
            if currentID == nil { scheduleIdle(after: 0.3) }
            return
        }
        if let old = currentID {
            // Stopping and speaking again on the same synthesizer left it stuck on the phone (2026-12-01:
            // the new word "started" but never finished, and nothing reached the app after that). The old
            // utterance is cleaned up here and the new one gets a fresh synthesizer instead.
            SpeechLog.add("\(tag(id)) replaces \(tag(old))")
            resetSynthesizer()
            complete(old)
            started.remove(old)
            live.removeValue(forKey: old)
            tags.removeValue(forKey: old)
        }
        currentID = id
        live[id] = utterance
        if wait == .started { startWaiters.insert(id) }
        watch(id, seconds: Double(text.count) * 0.25 / Double(max(settings.rate.multiplier, 0.3)) + 5)
        await withCheckedContinuation { continuation in
            waiters[id] = continuation
            synthesizer.speak(utterance)
        }
    }

    private func complete(_ id: ObjectIdentifier) {
        startWaiters.remove(id)
        waiters.removeValue(forKey: id)?.resume()
    }

    /// Nobody waits forever. A widget button stays blocked while its intent runs, so an utterance that
    /// never starts (or never reports its end) used to freeze the widget until iOS killed the intent.
    private func watch(_ id: ObjectIdentifier, seconds limit: Double) {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            guard self.live[id] != nil else { return }
            if !self.started.contains(id) {
                SpeechLog.add("\(self.tag(id)) NO START after 2 s (current=\(self.currentID == id)) \(SpeechLog.audioState())")
                if self.currentID == id {
                    // The synthesizer is stuck: start over with a fresh one so the next tap works.
                    self.resetSynthesizer()
                }
                self.finished(id)   // a replaced utterance whose cancel callback never came: just clean up
                return
            }
            try? await Task.sleep(for: .seconds(max(limit - 2, 1)))
            if self.live[id] != nil {
                SpeechLog.add("\(self.tag(id)) no finish callback after \(Int(limit)) s (current=\(self.currentID == id)), giving up on it")
                // The phone's log showed the process going silent after this: the stuck utterance kept
                // `currentID` set, so the idle exit never ran and the app sat suspended with a synthesizer
                // that no longer answered. Treat it like a voice that never started: fresh synthesizer,
                // clear the utterance, and let the idle exit end the process so the next tap starts clean.
                if self.currentID == id { self.resetSynthesizer() }
                self.finished(id, how: "timeout")
            }
        }
    }

    private func resetSynthesizer() {
        resetSynthesizerLog()
        synthesizer.delegate = nil
        synthesizer.stopSpeaking(at: .immediate)
        synthesizer = AVSpeechSynthesizer()
        synthesizer.delegate = self
    }

    private func didStart(_ id: ObjectIdentifier) {
        SpeechLog.add("\(tag(id)) started")
        started.insert(id)
        if startWaiters.contains(id) { complete(id) }
    }

    private func finished(_ id: ObjectIdentifier, how: String = "cleanup") {
        if live[id] != nil { SpeechLog.add("\(tag(id)) \(how)") }
        complete(id)
        started.remove(id)
        live.removeValue(forKey: id)
        tags.removeValue(forKey: id)
        guard currentID == id else { return }   // a late callback for an utterance that was replaced
        currentID = nil
        deactivateSessionSoon()
        scheduleIdle(after: 1.5)
    }

    /// The session stays active once opened. The speech log showed why: after an utterance the session
    /// used to be closed, and when the app had sat in the background for ~10 s iOS refused to reopen it
    /// (561015905, cannotStartPlaying). The voice then "started" in silence. Mixing with other audio
    /// (instead of ducking it) means a session left open doesn't keep music turned down.
    @discardableResult
    private func activateSession() -> Bool {
        sessionGeneration += 1
        let session = AVAudioSession.sharedInstance()
        for attempt in 1...2 {
            do {
                if !Self.keepsHostSession(),
                   session.category != .playback || session.mode != .spokenAudio || !session.categoryOptions.contains(.mixWithOthers) {
                    try session.setCategory(.playback, mode: .spokenAudio, options: [.mixWithOthers])
                }
                try session.setActive(true)
                if attempt > 1 { SpeechLog.add("audio session opened on retry") }
                return true
            } catch {
                SpeechLog.add("audio session FAILED (attempt \(attempt)): \((error as NSError).code)")
                if attempt == 1 { Thread.sleep(forTimeInterval: 0.15) }
            }
        }
        return false
    }

    /// Deliberately does nothing now: closing the session made the next tap from the background silent
    /// (see activateSession). Kept as the single place to change that decision.
    private func deactivateSessionSoon() {}

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in self.didStart(id) }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in self.finished(id, how: "finished") }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in self.finished(id, how: "cancelled") }
    }
}
