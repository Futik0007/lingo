import SwiftUI

/// Basic words to master alongside the personalised queue. Swipe to mark as known.
struct EssentialsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        List {
            Section {
                ForEach(model.essentials) { word in
                    Button { model.detailWord = word } label: {
                        HStack(spacing: 12) {
                            Text(word.emoji ?? "•").font(.title3)
                                .frame(width: 40, height: 40)
                                .background(Circle().fill(Brand.amber.opacity(0.12)))
                            Text(word.translation(model.lang)).foregroundStyle(.secondary).lineLimit(1)
                            Image(systemName: "arrow.right").font(.caption.bold()).foregroundStyle(Brand.amber)
                            Text(word.lemma.stressShown).font(.headline).foregroundStyle(Brand.teal).lineLimit(1)
                            Spacer()
                            if model.status(word) == .known {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(Brand.known)
                            }
                        }
                    }
                    .swipeActions(edge: .trailing) {
                        if model.status(word) == .known {
                            Button("Geri al") { Engine.unmark(word.id); model.refresh() }.tint(.gray)
                        } else {
                            Button { model.mark(word, .known) } label: { Label("Biliyorum", systemImage: "checkmark") }
                                .tint(Brand.known)
                        }
                    }
                    .swipeActions(edge: .leading) {
                        Button { model.speak(word) } label: { Label("Dinle", systemImage: "speaker.wave.2.fill") }
                            .tint(Brand.coral)
                    }
                }
            } footer: {
                Text("Sola kaydır: biliyorum · Sağa kaydır: dinle")
            }
        }
        .navigationTitle("Temel kelimeler")
    }
}

struct KnownWordsView: View {
    @Environment(AppModel.self) private var model
    @State private var search = ""

    var body: some View {
        let words = model.knownWords.filter {
            search.isEmpty || $0.bare.localizedCaseInsensitiveContains(search)
                || $0.tr.localizedCaseInsensitiveContains(search) || $0.en.localizedCaseInsensitiveContains(search)
        }
        List {
            if words.isEmpty {
                ContentUnavailableView("Henüz bilinen kelime yok", systemImage: "book.closed",
                                       description: Text("\"Öğrendim\" dediğin kelimeler burada toplanır."))
            }
            ForEach(words) { word in
                Button { model.detailWord = word } label: { WordRow(word: word) { EmptyView() } }
                    .buttonStyle(.plain)
                    .listRowInsets(EdgeInsets())
                    .swipeActions {
                        Button("Tekrar öğren") { model.mark(word, .learning) }.tint(Brand.learning)
                    }
            }
        }
        .searchable(text: $search, prompt: "Ara")
        .navigationTitle("Bildiğim kelimeler (\(model.knownWords.count))")
    }
}

struct HistoryView: View {
    @Environment(AppModel.self) private var model
    @State private var filter: Filter = .all

    enum Filter: String, CaseIterable {
        case all, learning, almost, known, seen

        var title: String {
            switch self {
            case .all: "Tümü"
            case .learning: "Öğreniyorum"
            case .almost: "Neredeyse"
            case .known: "Öğrendim"
            case .seen: "Sadece görüldü"
            }
        }

        func matches(_ status: WordStatus?) -> Bool {
            switch self {
            case .all: true
            case .learning: status == .learning
            case .almost: status == .almost
            case .known: status == .known
            case .seen: status == nil
            }
        }
    }

    var body: some View {
        let groups = groupedByDay
        List {
            if groups.isEmpty {
                ContentUnavailableView("Burada kelime yok", systemImage: "clock",
                                       description: Text(filter == .all ? "Gördüğün kelimeler burada birikir." : "Bu filtreye uyan kelime yok."))
            }
            ForEach(groups, id: \.0) { day, items in
                Section(day.formatted(.dateTime.day().month(.wide).weekday(.wide))) {
                    ForEach(items, id: \.word.id) { item in
                        Button { model.detailWord = item.word } label: {
                            WordRow(word: item.word) { StatusBadge(status: model.status(item.word)) }
                        }
                        .buttonStyle(.plain)
                        .listRowInsets(EdgeInsets())
                        .swipeActions(edge: .trailing) {
                            Button { model.mark(item.word, .known) } label: { Label("Öğrendim", systemImage: "checkmark.circle") }
                                .tint(Brand.known)
                            Button { model.mark(item.word, .almost) } label: { Label("Neredeyse", systemImage: "circle.dotted") }
                                .tint(Brand.almost)
                        }
                        .swipeActions(edge: .leading) {
                            Button { model.mark(item.word, .learning) } label: { Label("Öğreniyorum", systemImage: "arrow.counterclockwise") }
                                .tint(Brand.learning)
                            Button { model.speak(item.word) } label: { Label("Dinle", systemImage: "speaker.wave.2.fill") }
                                .tint(Brand.coral)
                        }
                    }
                }
            }
        }
        .navigationTitle("Geçmiş")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Filtre", selection: $filter) {
                        ForEach(Filter.allCases, id: \.self) { Text($0.title).tag($0) }
                    }
                } label: {
                    Image(systemName: filter == .all ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
                }
            }
        }
        .safeAreaInset(edge: .top) {
            if !(model.state.seenTips["historySwipe"] ?? false) && !groups.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "hand.draw.fill").foregroundStyle(Brand.teal)
                    Text("Satırı sola kaydır: öğrendim · sağa kaydır: tekrar öğren").font(.footnote)
                    Spacer()
                    Button {
                        Store.updateState { $0.seenTips["historySwipe"] = true }
                        model.refresh()
                    } label: { Image(systemName: "xmark").font(.caption.bold()) }
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 14).fill(Brand.teal.opacity(0.10)))
                .padding(.horizontal, 16)
            }
        }
    }

    private var groupedByDay: [(Date, [(word: Word, date: Date)])] {
        let cal = Calendar.current
        let items = model.historyWords.filter { filter.matches(model.status($0.word)) }
        let groups = Dictionary(grouping: items) { cal.startOfDay(for: $0.date) }
        return groups.sorted { $0.key > $1.key }.map { ($0.key, $0.value.sorted { $0.date > $1.date }) }
    }
}
