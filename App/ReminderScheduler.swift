import Foundation
import UserNotifications

/// Local reminders: N per day, spread over the user's time window.
/// iOS keeps at most 64 pending notifications, so we schedule a rolling window of days
/// and refill it whenever the app becomes active or a word changes state.
enum ReminderScheduler {
    static let category = "WORD_REMINDER"
    static let knownAction = "KNOWN"
    static let againAction = "AGAIN"
    private static let maxPending = 60
    private static let prefix = "slovo.reminder."

    static func registerCategories() {
        let known = UNNotificationAction(identifier: knownAction, title: "Biliyorum ✓", options: [])
        let again = UNNotificationAction(identifier: againAction, title: "Tekrar göster", options: [])
        let cat = UNNotificationCategory(identifier: category, actions: [known, again], intentIdentifiers: [], options: [])
        UNUserNotificationCenter.current().setNotificationCategories([cat])
    }

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func reschedule(now: Date = .now) {
        let settings = Store.settings()
        let state = Store.state()
        Task {
            let center = UNUserNotificationCenter.current()
            let pending = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(prefix) }
            center.removePendingNotificationRequests(withIdentifiers: pending)
            guard settings.remindersEnabled else { return }
            let auth = await center.notificationSettings().authorizationStatus
            guard auth == .authorized || auth == .provisional else { return }

            let pool = wordPool(state: state, settings: settings)
            guard !pool.isEmpty else { return }
            let times = fireDates(settings: settings, now: now)
            for (i, date) in times.enumerated() {
                let word = pool[i % pool.count]
                let content = makeContent(word: word, settings: settings)
                let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
                let request = UNNotificationRequest(
                    identifier: "\(prefix)\(Int(date.timeIntervalSince1970))",
                    content: content,
                    trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false))
                try? await center.add(request)
            }
        }
    }

    /// Words the user asked to be reminded of first, then words still being learned, then recent ones.
    static func wordPool(state: LearningState, settings: SlovoSettings) -> [Word] {
        let db = ContentDB.shared
        var ids: [Int] = state.reminderWords
        ids += state.progress.filter { $0.value.status != .known }
            .sorted { ($0.value.nextReview ?? .distantFuture) < ($1.value.nextReview ?? .distantFuture) }
            .map(\.key)
        ids += state.history.prefix(30).map(\.wordID)
        if ids.isEmpty { ids = Engine.ranked(settings).prefix(30).map { $0 } }
        let known = state.knownIDs
        var seen = Set<Int>()
        return ids.filter { !known.contains($0) && seen.insert($0).inserted }.compactMap(db.word)
            .filter { $0.lang == settings.target }
    }

    static func fireDates(settings: SlovoSettings, now: Date) -> [Date] {
        let perDay = max(1, min(settings.remindersPerDay, 12))
        let start = settings.reminderStartMinutes
        let end = max(settings.reminderEndMinutes, start + 30)
        let calendar = Calendar.current
        var dates: [Date] = []
        var day = calendar.startOfDay(for: now)
        while dates.count < maxPending {
            for i in 0..<perDay {
                let span = Double(end - start)
                let slot = span / Double(perDay)
                // Spread evenly, with a stable nudge so reminders don't feel robotic.
                let nudge = (Double((i * 37 + calendar.component(.day, from: day) * 11) % 21) - 10) / 100 * slot
                let minutes = Double(start) + slot * (Double(i) + 0.5) + nudge
                let date = day.addingTimeInterval(minutes * 60)
                if date > now.addingTimeInterval(60) { dates.append(date) }
                if dates.count >= maxPending { break }
            }
            day = calendar.date(byAdding: .day, value: 1, to: day)!
            if dates.isEmpty && day > now.addingTimeInterval(14 * 86_400) { break }
        }
        return dates
    }

    static func makeContent(word: Word, settings: SlovoSettings) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        let lang = settings.shownTranslation
        let reading = word.translit.isEmpty ? "" : " (\(word.translit))"
        content.title = "\(word.lang.flag) \(word.lemma.stressShown)\(reading) — \(word.translation(lang)) \(lang.flag)"
        if let ex = ContentDB.shared.firstExample(for: word.id) {
            content.body = [ex.text.stressShown, ex.translit, ex.translation(lang)].filter { !$0.isEmpty }.joined(separator: "\n")
        }
        content.sound = .default
        content.categoryIdentifier = category
        content.userInfo = ["wordID": word.id]
        content.threadIdentifier = "slovo.words"
        return content
    }
}
