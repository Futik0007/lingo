import SwiftUI

// MARK: - Model helpers

extension AppModel {
    var learnedCount: Int { knownWords.count }
    var learningCount: Int {
        state.progress.filter { $0.value.status != .known && ContentDB.shared.word($0.key)?.lang == settings.target }.count
    }
    var hasReminder: Bool { !state.reminderWords.isEmpty }

    func unlocked(_ a: Achievement) -> Bool {
        a.isUnlocked(learned: learnedCount, hasReminder: hasReminder, quizCorrect: state.quizCorrect)
    }

    var unlockedCount: Int { Achievement.all.filter(unlocked).count }

    /// The next learning milestone (for the home card).
    var nextMilestone: Achievement? {
        Achievement.all.first { if case .learned = $0.kind { return !unlocked($0) } else { return false } }
    }

    var lastMilestone: Achievement? {
        Achievement.all.last { if case .learned = $0.kind { return unlocked($0) } else { return false } }
    }

    var activeDays: Int {
        Set(state.history.map { Calendar.current.startOfDay(for: $0.date) }).count
    }
}

// MARK: - Home card

struct JourneyCard: View {
    @Environment(AppModel.self) private var model
    @Binding var showJourney: Bool

    var body: some View {
        let next = model.nextMilestone
        let last = model.lastMilestone
        Button { showJourney = true } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Text(model.settings.target.flag).font(.system(size: 20)).frame(width: 24, height: 24).clipShape(Circle())
                    Text("\(model.settings.target.turkishName) yolculuğun").font(.headline)
                    Spacer()
                    Image(systemName: "chevron.right").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                }
                HStack(spacing: 14) {
                    ZStack {
                        Circle().strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                            .foregroundStyle(Brand.teal.opacity(0.5))
                        Image(systemName: (last ?? next)?.symbol ?? "sparkles")
                            .font(.title2)
                            .foregroundStyle(last != nil ? Brand.coral : Brand.teal.opacity(0.6))
                    }
                    .frame(width: 54, height: 54)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(last?.title ?? next?.title ?? "Yolculuk").font(.title3.bold())
                        Text(last == nil ? "İlk kilometre taşın seni bekliyor" : "Sıradaki: \(next?.title ?? "—") · \(next?.detail ?? "")")
                            .font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 18).fill(.white.opacity(0.45)))
                HStack(spacing: 6) {
                    Image(systemName: "sparkle").font(.caption).foregroundStyle(Brand.coral)
                    Text(subtitle).font(.subheadline).italic().foregroundStyle(.secondary)
                }
                ProgressView(value: progress).tint(Brand.teal)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 26)
                    .fill(LinearGradient(colors: [Brand.teal.opacity(0.16), Brand.coral.opacity(0.12), Brand.tealLight.opacity(0.14)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
            )
            .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(.white.opacity(0.5)))
        }
        .buttonStyle(.plain)
    }

    private var progress: Double {
        guard let next = model.nextMilestone, case .learned(let n) = next.kind else { return 1 }
        var lower = 0
        if let last = model.lastMilestone, case .learned(let m) = last.kind { lower = m }
        return Double(model.learnedCount - lower) / Double(max(n - lower, 1))
    }

    private var subtitle: String {
        let learned = model.learnedCount
        if learned == 0 { return "Yolculuğun burada başlıyor" }
        return "\(learned) kelime öğrendin · \(model.activeDays) gün"
    }
}

// MARK: - Journey sheet

struct JourneyView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var showAll = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    achievements
                    stats
                    if !Quiz.pool(state: model.state, target: model.settings.target, level: model.settings.level).isEmpty {
                        SectionTitle(title: "Hızlı tekrar", symbol: "brain.head.profile")
                        QuizCard()
                    }
                    activeReminders
                    tip
                }
                .padding(16)
            }
            .background(
                LinearGradient(colors: [Brand.teal.opacity(0.10), Color(.systemGroupedBackground), Brand.coral.opacity(0.08)],
                               startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            )
            .navigationTitle("Yolculuğun")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button { dismiss() } label: { Image(systemName: "xmark") } } }
            .sheet(isPresented: $showAll) { AllAchievementsView() }
        }
    }

    private var achievements: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionTitle(title: "Başarımlar", symbol: "star.fill")
                Spacer()
                Button { showAll = true } label: {
                    Text("Tümü (\(model.unlockedCount)/\(Achievement.all.count))")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Brand.teal.opacity(0.12), in: Capsule())
                }
            }
            AchievementGrid(items: Array(Achievement.all.prefix(9)))
        }
    }

    private var stats: some View {
        HStack(spacing: 0) {
            Stat(value: model.learnedCount, label: "öğrenildi", symbol: "checkmark.seal.fill", tint: Brand.known)
            Divider().frame(height: 30)
            Stat(value: model.learningCount, label: "öğreniliyor", symbol: "arrow.counterclockwise", tint: Brand.learning)
            Divider().frame(height: 30)
            Stat(value: model.reminderWords.count, label: "hatırlatıcı", symbol: "bell.fill", tint: Brand.coral)
            Divider().frame(height: 30)
            Stat(value: model.activeDays, label: "gün", symbol: "flame.fill", tint: Brand.amber)
        }
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color(.secondarySystemGroupedBackground).opacity(0.85)))
    }

    @ViewBuilder
    private var activeReminders: some View {
        let words = model.reminderWords
        if !words.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                SectionTitle(title: "Aktif hatırlatıcılar", symbol: "bell.fill")
                VStack(spacing: 0) {
                    ForEach(words) { w in
                        HStack {
                            Button { model.detailWord = w } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(w.lemma.stressShown).font(.headline)
                                    Text("\(w.translation(model.lang)) · \(dateText(model.state.reminderDates[w.id]))")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            .buttonStyle(.plain)
                            Spacer()
                            Button {
                                _ = model.toggleReminder(w)
                            } label: {
                                Label("Bitir", systemImage: "checkmark")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 10).padding(.vertical, 6)
                                    .background(Brand.teal, in: Capsule())
                                    .foregroundStyle(.white)
                            }
                        }
                        .padding(14)
                        if w.id != words.last?.id { Divider().padding(.leading, 14) }
                    }
                }
                .background(RoundedRectangle(cornerRadius: 18).fill(Color(.secondarySystemGroupedBackground).opacity(0.85)))
            }
        }
    }

    private var tip: some View {
        let tip = LearningTip.ofTheDay()
        return VStack(alignment: .leading, spacing: 8) {
            Label("Biliyor muydun?", systemImage: "lightbulb.fill").font(.headline).foregroundStyle(Brand.amber)
            Text(tip.text).font(.body.weight(.medium))
            Text(tip.source).font(.caption).italic().foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color(.secondarySystemGroupedBackground).opacity(0.85)))
    }

    private func dateText(_ date: Date?) -> String {
        guard let date else { return "" }
        return Calendar.current.isDateInToday(date) ? "Bugün" : date.formatted(.dateTime.day().month())
    }
}

struct SectionTitle: View {
    let title: String
    let symbol: String

    var body: some View {
        Label(title, systemImage: symbol)
            .font(.title3.bold())
            .labelStyle(TintedIconLabel())
    }
}

private struct TintedIconLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            configuration.icon.foregroundStyle(Brand.teal)
            configuration.title
        }
    }
}

private struct Stat: View {
    let value: Int
    let label: String
    let symbol: String
    let tint: Color

    var body: some View {
        VStack(spacing: 3) {
            HStack(spacing: 4) {
                Image(systemName: symbol).font(.caption).foregroundStyle(tint)
                Text("\(value)").font(.headline)
            }
            Text(label).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct AchievementGrid: View {
    @Environment(AppModel.self) private var model
    let items: [Achievement]

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 16) {
            ForEach(items) { a in
                let on = model.unlocked(a)
                VStack(spacing: 6) {
                    ZStack {
                        Circle()
                            .fill(on ? AnyShapeStyle(LinearGradient(colors: [Brand.coral, Brand.amber], startPoint: .topLeading, endPoint: .bottomTrailing))
                                     : AnyShapeStyle(Color.primary.opacity(0.06)))
                        Image(systemName: on ? a.symbol : "lock.fill")
                            .font(.system(size: on ? 22 : 16, weight: .semibold))
                            .foregroundStyle(on ? .white : .secondary)
                    }
                    .frame(width: 54, height: 54)
                    .overlay {
                        if !on {
                            Circle().trim(from: 0, to: a.progress(learned: model.learnedCount, hasReminder: model.hasReminder, quizCorrect: model.state.quizCorrect))
                                .stroke(Brand.teal, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                        }
                    }
                    Text(a.title).font(.caption.weight(.semibold)).foregroundStyle(on ? .primary : .secondary)
                    Text(a.detail).font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center).lineLimit(2)
                }
            }
        }
    }
}

struct AllAchievementsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    Label("\(model.unlockedCount) / \(Achievement.all.count) tamamlandı", systemImage: "trophy.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Brand.teal)
                        .frame(maxWidth: .infinity)
                        .padding(10)
                        .background(Brand.teal.opacity(0.10), in: Capsule())
                    AchievementGrid(items: Achievement.all)
                }
                .padding(16)
            }
            .navigationTitle("Tüm başarımlar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button { dismiss() } label: { Image(systemName: "xmark") } } }
        }
    }
}
