import SwiftUI

struct SlovoHomeView: View {
    @Environment(AppModel.self) private var model
    @State private var showJourney = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                JourneyCard(showJourney: $showJourney)
                if let word = model.current {
                    WordCard(word: word, isCurrent: true)
                }
                ListsSection()
                KnownSection()
                RemindersSection()
                HistorySection()
                if !Quiz.pool(state: model.state, target: model.settings.target, level: model.settings.level).isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Hızlı tekrar", symbol: "brain.head.profile",
                                      trailing: "\(Quiz.pool(state: model.state, target: model.settings.target, level: model.settings.level).count)")
                        QuizCard()
                    }
                }
                EssentialsSection()
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 30)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Slovo")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink { SlovoSettingsView() } label: { Image(systemName: "gearshape.fill") }
            }
        }
        .refreshable { model.refresh() }
        .sheet(isPresented: $showJourney) { JourneyView() }
    }
}

private struct RemindersSection: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let words = model.reminderWords
        if !words.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Hatırlatıcılar", symbol: "bell.badge.fill", tint: Brand.coral, trailing: "\(words.count)")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(words) { w in
                            Button { model.detailWord = w } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(w.lemma.stressShown).font(.headline).lineLimit(1)
                                    if !w.translit.isEmpty {
                                        Text(w.translit).font(.caption).italic().foregroundStyle(.secondary).lineLimit(1)
                                    }
                                    Text(w.translation(model.lang)).font(.caption).lineLimit(1)
                                }
                                .frame(width: 120, alignment: .leading)
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemGroupedBackground)))
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button { model.speak(w) } label: { Label("Dinle", systemImage: "speaker.wave.2.fill") }
                                Button(role: .destructive) { _ = model.toggleReminder(w) } label: {
                                    Label("Hatırlatıcıdan çıkar", systemImage: "bell.slash")
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Word card (home + detail)

struct WordCard: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var scheme
    let word: Word
    var isCurrent = false
    var showsDetailsButton = true
    @State private var reminderOn = false

    private var lang: TranslationLanguage { model.lang }
    private var example: Example? { ContentDB.shared.firstExample(for: word.id) }
    private var hidden: Bool { isCurrent && model.settings.quizMode && !model.state.revealed }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(display(word.lemma))
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundStyle(Brand.word(scheme))
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                    if model.settings.showTranslit && !word.translit.isEmpty {
                        HStack(spacing: 5) {
                            TranslitGlyph(size: 13)
                            Text(word.translit).font(.system(size: 17)).italic().foregroundStyle(.secondary)
                        }
                    }
                }
                Spacer()
                if showsDetailsButton {
                    Button { model.detailWord = word } label: {
                        RoundIcon(symbol: "character.book.closed.fill", tint: Brand.amber, size: 44)
                    }
                }
                Button { model.speak(word) } label: { RoundIcon(symbol: "speaker.wave.2.fill", size: 44) }
            }
            .padding(.bottom, 14)

            Divider()

            Group {
                if hidden {
                    Button { Engine.reveal(); model.refresh() } label: {
                        Label("Çeviriyi göster", systemImage: "eye.slash")
                            .font(.headline)
                            .padding(.vertical, 6).padding(.horizontal, 12)
                            .background(Brand.teal.opacity(0.12), in: Capsule())
                    }
                } else {
                    HStack(spacing: 8) {
                        if model.settings.showFlags {
                            LanguageMark(language: .translation(lang), symbol: model.settings.languageSymbol, size: 20)
                        }
                        Text(word.translation(lang)).font(.system(size: 24, weight: .bold))
                    }
                }
            }
            .padding(.vertical, 14)

            Divider()

            if let example {
                HStack(alignment: .center, spacing: 10) {
                    ExampleText(example: example, lang: lang, hideTranslation: hidden, display: display)
                    Spacer(minLength: 4)
                    Button { model.speak(example) } label: { RoundIcon(symbol: "speaker.wave.1.fill", size: 40) }
                }
                .padding(.vertical, 14)
            }

            StatusButtons(word: word)

            if isCurrent {
                HStack(spacing: 10) {
                    Button {
                        reminderOn = model.toggleReminder(word)
                    } label: {
                        Label(reminderOn ? "Hatırlatıcıda" : "Hatırlatıcı kur",
                              systemImage: reminderOn ? "bell.badge.fill" : "bell")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(RoundedRectangle(cornerRadius: 14).strokeBorder(.primary.opacity(0.15)))
                    }
                    Button { model.next() } label: {
                        Label("Sonraki", systemImage: "arrow.triangle.2.circlepath")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(RoundedRectangle(cornerRadius: 14).strokeBorder(.primary.opacity(0.15)))
                    }
                }
                .foregroundStyle(.primary)
                .padding(.top, 10)
            }
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 26).fill(Color(.secondarySystemGroupedBackground)))
        .onAppear { reminderOn = model.state.reminderWords.contains(word.id) }
        .onChange(of: word.id) { reminderOn = model.state.reminderWords.contains(word.id) }
    }

    private func display(_ text: String) -> String { model.settings.showStressMarks ? text.stressShown : text.withoutStress }
}

struct ExampleText: View {
    let example: Example
    let lang: TranslationLanguage
    var hideTranslation = false
    let display: (String) -> String
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Image(systemName: "quote.opening").font(.caption.weight(.black)).foregroundStyle(Brand.coral)
                Text(display(example.text)).font(.system(size: 18, weight: .medium))
            }
            if model.settings.showTranslit && !example.translit.isEmpty {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    TranslitGlyph(size: 11)
                    Text(example.translit).font(.system(size: 15)).italic().foregroundStyle(.secondary)
                }
            }
            if !hideTranslation {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Image(systemName: "quote.opening").font(.caption.weight(.black)).foregroundStyle(Brand.teal.opacity(0.8))
                    Text(example.translation(lang)).font(.system(size: 16))
                }
            }
        }
        .textSelection(.enabled)
    }
}

struct StatusButtons: View {
    @Environment(AppModel.self) private var model
    let word: Word

    var body: some View {
        HStack(spacing: 8) {
            ForEach(WordStatus.allCases, id: \.self) { status in
                let active = model.status(word) == status
                Button { model.mark(word, status) } label: {
                    Label(status.title, systemImage: status.symbol)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .foregroundStyle(active ? .white : Brand.status(status))
                        .background(RoundedRectangle(cornerRadius: 14).fill(Brand.status(status).opacity(active ? 1 : 0.13)))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Sections

struct SectionHeader: View {
    let title: String
    let symbol: String
    var tint: Color = Brand.teal
    var trailing: String?

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: symbol).foregroundStyle(tint)
            Text(title).font(.title3.bold())
            if let trailing {
                Text(trailing)
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(tint.opacity(0.15), in: Capsule())
                    .foregroundStyle(tint)
            }
            Spacer()
        }
    }
}

private struct EssentialsSection: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let essentials = model.essentials
        let known = essentials.filter { model.status($0) == .known }.count
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Temel kelimeler", symbol: "sparkles", tint: Brand.amber)
            NavigationLink { EssentialsView() } label: {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Kişisel kelimelerinin yanında temelleri de bildiğinden emin ol.")
                            .font(.subheadline).foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                    }
                    HStack(spacing: 6) {
                        ForEach(essentials.prefix(5)) { w in
                            Text(w.emoji ?? "•").font(.title3)
                                .frame(width: 38, height: 38)
                                .background(Circle().fill(Brand.amber.opacity(0.12)))
                        }
                        Spacer(minLength: 0)
                        Text("\(essentials.count) temel")
                            .font(.caption.weight(.semibold)).foregroundStyle(Brand.teal)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(Brand.teal.opacity(0.10), in: Capsule())
                    }
                    ProgressView(value: Double(known), total: Double(max(essentials.count, 1))) {
                        Text("\(known) / \(essentials.count) temel kelime").font(.caption).foregroundStyle(.secondary)
                    }
                    .tint(Brand.amber)
                }
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 22).fill(Color(.secondarySystemGroupedBackground)))
            }
            .buttonStyle(.plain)
        }
    }
}

private struct KnownSection: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let known = model.knownWords
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Bildiğim kelimeler", symbol: "checkmark.seal.fill", tint: Brand.known, trailing: "\(known.count)")
            if known.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "book.closed").font(.system(size: 34)).foregroundStyle(.secondary)
                    Text("Kelimeleri \"Öğrendim\" olarak işaretle, burada görünsünler.")
                        .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(24)
                .background(RoundedRectangle(cornerRadius: 22).fill(Color(.secondarySystemGroupedBackground)))
            } else {
                NavigationLink { KnownWordsView() } label: {
                    WordRows(words: Array(known.prefix(3)), trailing: { _ in AnyView(Image(systemName: "checkmark.circle.fill").foregroundStyle(Brand.known)) })
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct HistorySection: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let items = model.historyWords
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Geçmiş", symbol: "clock.arrow.circlepath")
                VStack(spacing: 0) {
                    ForEach(items.prefix(4), id: \.word.id) { item in
                        Button { model.detailWord = item.word } label: {
                            WordRow(word: item.word) { StatusBadge(status: model.status(item.word)) }
                        }
                        .buttonStyle(.plain)
                        Divider().padding(.leading, 16)
                    }
                    NavigationLink { HistoryView() } label: {
                        HStack {
                            Text("Tümünü göster").font(.headline).foregroundStyle(Brand.teal)
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(Brand.teal)
                        }
                        .padding(16)
                    }
                }
                .background(RoundedRectangle(cornerRadius: 22).fill(Color(.secondarySystemGroupedBackground)))
            }
        }
    }
}

// MARK: - Rows

struct WordRow<Trailing: View>: View {
    @Environment(AppModel.self) private var model
    let word: Word
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 2).fill(Brand.teal.opacity(0.6)).frame(width: 3, height: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(word.lemma.stressShown).font(.headline)
                if !word.translit.isEmpty {
                    Text(word.translit).font(.subheadline).italic().foregroundStyle(.secondary)
                }
                Text(word.translation(model.lang)).font(.subheadline)
            }
            Spacer()
            trailing
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}

struct WordRows: View {
    let words: [Word]
    let trailing: (Word) -> AnyView

    var body: some View {
        VStack(spacing: 0) {
            ForEach(words) { w in
                WordRow(word: w) { trailing(w) }
                if w.id != words.last?.id { Divider().padding(.leading, 16) }
            }
        }
        .background(RoundedRectangle(cornerRadius: 22).fill(Color(.secondarySystemGroupedBackground)))
    }
}

struct StatusBadge: View {
    let status: WordStatus?

    var body: some View {
        let title = status?.title ?? "Görüldü"
        let tint = status.map(Brand.status) ?? Brand.teal
        Label(title, systemImage: status?.symbol ?? "clock.fill")
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 9).padding(.vertical, 5)
            .background(tint.opacity(0.14), in: Capsule())
            .foregroundStyle(tint)
    }
}
