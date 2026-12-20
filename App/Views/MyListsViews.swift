import SwiftUI
import WidgetKit

// MARK: - Model helpers

struct ReadyList: Identifiable, Hashable {
    let topic: Topic
    let words: [Word]
    var id: String { topic.rawValue }
}

extension AppModel {
    var myLists: [WordList] { state.lists.filter { $0.lang == settings.target } }

    /// Topic lists for the target language, interests first, at most 8 words each.
    var readyLists: [ReadyList] {
        let weights = settings.topicWeights
        let words = targetWords
        return Topic.allCases
            .map { t in ReadyList(topic: t, words: Array(words.filter { $0.topics.contains(t) }.prefix(8))) }
            .filter { $0.words.count >= 5 }
            .sorted { (weights[$0.topic] ?? 0, -$0.words.count) > (weights[$1.topic] ?? 0, -$1.words.count) }
    }

    func list(_ id: String) -> WordList? { state.lists.first { $0.id == id } }

    @discardableResult
    func createList(name: String, icon: String, wordIDs: [Int]) -> WordList {
        let list = WordList(name: name, icon: icon, lang: settings.target, wordIDs: wordIDs)
        Store.updateState { $0.lists.insert(list, at: 0) }
        refresh()
        WidgetCenterReload.all()
        return list
    }

    func updateList(_ id: String, _ change: @escaping (inout WordList) -> Void) {
        Store.updateState { s in
            if let i = s.lists.firstIndex(where: { $0.id == id }) { change(&s.lists[i]) }
        }
        refresh()
        WidgetCenterReload.all()
    }

    func deleteList(_ id: String) {
        Store.updateState { s in
            s.lists.removeAll { $0.id == id }
            s.listCursors[id] = nil
        }
        refresh()
        WidgetCenterReload.all()
    }

    /// Local search in both directions: target-language words and their TR/EN meanings.
    func search(_ query: String) -> [Word] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard q.count >= 2 else { return [] }
        let words = targetWords
        func score(_ w: Word) -> Int? {
            let bare = w.bare.lowercased(), lemma = w.lemma.withoutStress.lowercased()
            if bare == q || lemma == q { return 0 }
            if bare.hasPrefix(q) || lemma.hasPrefix(q) { return 1 }
            let meanings = (w.tr + "," + w.en).lowercased()
                .split(whereSeparator: { ",;()".contains($0) }).map { $0.trimmingCharacters(in: .whitespaces) }
            if meanings.contains(q) || meanings.contains("to " + q) { return 2 }
            if meanings.contains(where: { $0.hasPrefix(q) }) { return 3 }
            if bare.contains(q) || meanings.contains(where: { $0.contains(q) }) { return 4 }
            return nil
        }
        return words.compactMap { w in score(w).map { (w, $0) } }
            .sorted { ($0.1, $0.0.freqRank) < ($1.1, $1.0.freqRank) }
            .prefix(20).map(\.0)
    }
}

enum WidgetCenterReload {
    static func all() { WidgetCenter.shared.reloadAllTimelines() }
}

// MARK: - Home section

struct ListsSection: View {
    @Environment(AppModel.self) private var model
    @State private var preview: ReadyList?
    @State private var creating = false
    @AppStorage("listsBannerDismissed") private var bannerDismissed = false

    var body: some View {
        let lists = model.myLists
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Listelerim", symbol: "square.stack.3d.up.fill", trailing: lists.isEmpty ? nil : "\(lists.count)")
            if lists.isEmpty {
                if !bannerDismissed { banner }
                Text("Hazır bir listeyle başla").font(.subheadline).foregroundStyle(.secondary)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(model.readyLists) { ready in
                            ReadyListCard(ready: ready) { preview = ready }
                        }
                    }
                }
                Button { creating = true } label: {
                    Label("Liste oluştur", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemGroupedBackground)))
                }
            } else {
                VStack(spacing: 0) {
                    ForEach(lists) { list in
                        NavigationLink { ListDetailView(listID: list.id) } label: {
                            HStack(spacing: 12) {
                                Text(list.icon).font(.title2)
                                    .frame(width: 40, height: 40)
                                    .background(RoundedRectangle(cornerRadius: 10).fill(Brand.coral.opacity(0.12)))
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(list.name).font(.headline)
                                    Text("\(list.wordIDs.count) kelime").font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
                            }
                            .padding(12)
                        }
                        .buttonStyle(.plain)
                        Divider().padding(.leading, 64)
                    }
                    Button { creating = true } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "plus").font(.headline).foregroundStyle(.white)
                                .frame(width: 40, height: 40)
                                .background(RoundedRectangle(cornerRadius: 10).fill(Brand.teal))
                            Text("Yeni liste").font(.headline).foregroundStyle(Brand.teal)
                            Spacer()
                        }
                        .padding(12)
                    }
                }
                .background(RoundedRectangle(cornerRadius: 22).fill(Color(.secondarySystemGroupedBackground)))
            }
        }
        .sheet(item: $preview) { ReadyListPreview(ready: $0) }
        .sheet(isPresented: $creating) { CreateListView() }
    }

    private var banner: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text("YENİ").font(.caption2.weight(.heavy)).foregroundStyle(.white)
                    .padding(.horizontal, 8).padding(.vertical, 3).background(Brand.coral, in: Capsule())
                Text("Listelerim").font(.title3.bold())
                Text("Öğrenmek istediğin kelimeleri topla, widget'ta onları gör.")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            Button { bannerDismissed = true } label: {
                Image(systemName: "xmark").font(.caption.bold()).foregroundStyle(.secondary)
                    .padding(8).background(Circle().fill(.primary.opacity(0.06)))
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 22).fill(Brand.teal.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Brand.teal.opacity(0.2)))
    }
}

private struct ReadyListCard: View {
    let ready: ReadyList
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                Text(ready.topic.emoji).font(.title)
                    .frame(width: 48, height: 48)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Brand.coral.opacity(0.12)))
                Text(ready.topic.title).font(.headline).lineLimit(1)
                ForEach(ready.words.prefix(2)) { w in
                    VStack(alignment: .leading, spacing: 0) {
                        Text(w.lemma.withoutStress).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                        if !w.translit.isEmpty {
                            Text(w.translit).font(.caption2).italic().foregroundStyle(.tertiary).lineLimit(1)
                        }
                    }
                }
                Spacer(minLength: 0)
                HStack {
                    Text("\(ready.words.count) kelime").font(.caption.weight(.semibold)).foregroundStyle(Brand.teal)
                    Spacer()
                    Image(systemName: "plus").font(.caption.bold()).foregroundStyle(.white)
                        .frame(width: 26, height: 26).background(Circle().fill(Brand.teal))
                }
            }
            .frame(width: 150, height: 190, alignment: .topLeading)
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 20).fill(Color(.secondarySystemGroupedBackground)))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Ready list preview

struct ReadyListPreview: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let ready: ReadyList
    @State private var selected: Set<Int> = []

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(ready.words) { w in
                        Button {
                            if selected.contains(w.id) { selected.remove(w.id) } else { selected.insert(w.id) }
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(w.lemma.stressShown).font(.headline)
                                    if !w.translit.isEmpty { Text(w.translit).font(.caption).italic().foregroundStyle(.secondary) }
                                    Text(w.translation(model.lang)).font(.subheadline).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: selected.contains(w.id) ? "checkmark.circle.fill" : "circle")
                                    .font(.title3).foregroundStyle(selected.contains(w.id) ? Brand.teal : .secondary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                } header: {
                    HStack(spacing: 12) {
                        Text(ready.topic.emoji).font(.largeTitle)
                        VStack(alignment: .leading) {
                            Text(ready.topic.title).font(.title2.bold()).foregroundStyle(.primary)
                            Text("\(ready.words.count) kelime").font(.subheadline)
                        }
                    }
                    .textCase(nil)
                    .padding(.bottom, 8)
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    model.createList(name: ready.topic.title, icon: ready.topic.emoji,
                                     wordIDs: ready.words.map(\.id).filter(selected.contains))
                    dismiss()
                } label: {
                    Text("Listeyi ekle").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 16).fill(selected.isEmpty ? Color.gray : Brand.teal))
                        .foregroundStyle(.white)
                }
                .disabled(selected.isEmpty)
                .padding(16)
                .background(.bar)
            }
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Vazgeç") { dismiss() } } }
            .onAppear { selected = Set(ready.words.map(\.id)) }
        }
    }
}

// MARK: - Create list

struct CreateListView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var icon = "✈️"
    @State private var preview: ReadyList?

    private let icons = ["✈️", "💼", "🍲", "🏠", "❤️", "🎵", "📚", "🛍️", "⚽️", "🎬", "🌿", "🏙️", "🩺", "💬", "🧳", "☕️", "🎓", "🐾"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 12) {
                        Text(icon).font(.title)
                            .frame(width: 48, height: 48)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Brand.coral.opacity(0.12)))
                        TextField("Liste adı", text: $name).font(.title3)
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 18).strokeBorder(Brand.teal.opacity(0.4), lineWidth: 1.5))

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(Topic.allCases.prefix(10), id: \.self) { t in
                                Button { name = t.title; icon = t.emoji } label: {
                                    Text("\(t.emoji) \(t.title)").font(.subheadline)
                                        .padding(.horizontal, 12).padding(.vertical, 7)
                                        .background(Capsule().fill(Color(.secondarySystemGroupedBackground)))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Text("İkon").font(.subheadline).foregroundStyle(.secondary)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 10) {
                        ForEach(icons, id: \.self) { i in
                            Button { icon = i } label: {
                                Text(i).font(.title2)
                                    .frame(width: 46, height: 46)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(i == icon ? Brand.teal.opacity(0.15) : Color(.secondarySystemGroupedBackground)))
                                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(i == icon ? Brand.teal : .clear, lineWidth: 1.5))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Text("Hazır bir listeyle başla").font(.subheadline).foregroundStyle(.secondary)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(model.readyLists) { r in
                                Button { preview = r } label: {
                                    HStack(spacing: 10) {
                                        Text(r.topic.emoji).font(.title2)
                                        VStack(alignment: .leading) {
                                            Text(r.topic.title).font(.headline)
                                            Text("\(r.words.count) kelime").font(.caption).foregroundStyle(Brand.teal)
                                        }
                                    }
                                    .padding(12)
                                    .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemGroupedBackground)))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .safeAreaInset(edge: .bottom) {
                Button {
                    model.createList(name: name.trimmingCharacters(in: .whitespaces), icon: icon, wordIDs: [])
                    dismiss()
                } label: {
                    Text("Listeyi oluştur").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 16).fill(name.trimmingCharacters(in: .whitespaces).isEmpty ? Color.gray : Brand.teal))
                        .foregroundStyle(.white)
                }
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                .padding(16)
                .background(.bar)
            }
            .navigationTitle("Yeni liste")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Vazgeç") { dismiss() } } }
            .sheet(item: $preview, onDismiss: { if !model.myLists.isEmpty { dismiss() } }) { ReadyListPreview(ready: $0) }
        }
    }
}

// MARK: - List detail

struct ListDetailView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let listID: String
    @State private var adding = false
    @State private var renaming = false
    @State private var newName = ""
    @State private var confirmDelete = false
    @State private var showHowTo = false

    var body: some View {
        Group {
            if let list = model.list(listID) {
                List {
                    Section {
                        HStack(spacing: 12) {
                            Text(list.icon).font(.system(size: 34))
                                .frame(width: 56, height: 56)
                                .background(RoundedRectangle(cornerRadius: 14).fill(Brand.coral.opacity(0.12)))
                            VStack(alignment: .leading) {
                                Text(list.name).font(.title.bold())
                                Text("\(list.wordIDs.count) kelime").foregroundStyle(.secondary)
                            }
                        }
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())

                        VStack(alignment: .leading, spacing: 10) {
                            Label("Bu listeyi ana ekrana koy", systemImage: "rectangle.on.rectangle.angled")
                                .font(.headline)
                            Text("Widget'a uzun bas › Widget'ı Düzenle › Kelimeler › \(list.name)")
                                .font(.subheadline).foregroundStyle(.secondary)
                            Button { showHowTo = true } label: {
                                Label("Nasıl yapılır?", systemImage: "play.circle.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity).padding(.vertical, 9)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(.systemBackground)))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.vertical, 6)
                        .listRowBackground(Brand.teal.opacity(0.08))

                        Button { adding = true } label: {
                            Label("Kelime ekle", systemImage: "plus")
                                .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                                .foregroundStyle(.white)
                        }
                        .listRowBackground(Brand.teal)
                    }

                    Section {
                        ForEach(list.wordIDs.compactMap(ContentDB.shared.word)) { w in
                            Button { model.detailWord = w } label: {
                                WordRow(word: w) { StatusBadge(status: model.status(w)) }
                            }
                            .buttonStyle(.plain)
                            .listRowInsets(EdgeInsets())
                            .swipeActions {
                                Button(role: .destructive) {
                                    model.updateList(listID) { $0.wordIDs.removeAll { $0 == w.id } }
                                } label: { Label("Çıkar", systemImage: "minus.circle") }
                            }
                        }
                        .onMove { from, to in model.updateList(listID) { $0.wordIDs.move(fromOffsets: from, toOffset: to) } }
                    } footer: {
                        if list.wordIDs.isEmpty { Text("Henüz kelime yok. \"Kelime ekle\" ile başla.") }
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu {
                            Button { newName = list.name; renaming = true } label: { Label("Yeniden adlandır", systemImage: "pencil") }
                            Button(role: .destructive) { confirmDelete = true } label: { Label("Listeyi sil", systemImage: "trash") }
                        } label: { Image(systemName: "ellipsis.circle") }
                    }
                }
                .sheet(isPresented: $adding) { AddWordView(listID: listID) }
                .sheet(isPresented: $showHowTo) { WidgetGuideView(focusOnList: list.name) }
                .alert("Listeyi yeniden adlandır", isPresented: $renaming) {
                    TextField("Liste adı", text: $newName)
                    Button("Kaydet") { model.updateList(listID) { $0.name = newName } }
                    Button("Vazgeç", role: .cancel) {}
                }
                .confirmationDialog("\"\(list.name)\" silinsin mi?", isPresented: $confirmDelete, titleVisibility: .visible) {
                    Button("Listeyi sil", role: .destructive) {
                        model.deleteList(listID)
                        dismiss()
                    }
                } message: {
                    Text("Liste silinir; kelimelerin öğrenme durumu korunur.")
                }
            } else {
                ContentUnavailableView("Liste bulunamadı", systemImage: "square.stack.3d.up.slash")
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Add word

struct AddWordView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State var listID: String
    @State private var query = ""
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Hangi kelimeyi öğrenmek istiyorsun?").font(.title2.bold())
                    HStack {
                        Image(systemName: "magnifyingglass").foregroundStyle(Brand.teal)
                        TextField("Ara", text: $query).focused($focused).autocorrectionDisabled().textInputAutocapitalization(.never)
                        if !query.isEmpty { Button { query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) } }
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 16).strokeBorder(Brand.teal.opacity(0.4), lineWidth: 1.5))
                    Text("\(model.settings.target.turkishName), Türkçe ya da İngilizce yazabilirsin.")
                        .font(.caption).foregroundStyle(.secondary)

                    let results = model.search(query)
                    if query.count >= 2 && results.isEmpty {
                        Text("Sonuç yok. Kelime veritabanı büyüdükçe daha fazla kelime gelecek.")
                            .font(.subheadline).foregroundStyle(.secondary).padding(.top, 20)
                    }
                    ForEach(results) { w in ResultCard(word: w, listID: listID) }
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .safeAreaInset(edge: .bottom) {
                HStack {
                    Text("Eklenecek liste").font(.subheadline).foregroundStyle(.secondary)
                    Spacer()
                    Menu {
                        ForEach(model.myLists) { l in Button("\(l.icon) \(l.name)") { listID = l.id } }
                    } label: {
                        if let l = model.list(listID) {
                            Label("\(l.icon) \(l.name)", systemImage: "chevron.up.chevron.down").labelStyle(TrailingIconLabel())
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 12).padding(.vertical, 7)
                                .background(Capsule().fill(Color(.secondarySystemGroupedBackground)))
                        }
                    }
                }
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(.bar)
            }
            .navigationTitle("Kelime ekle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Bitti") { dismiss() } } }
            .onAppear { focused = true }
        }
    }
}

private struct ResultCard: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var scheme
    let word: Word
    let listID: String

    var body: some View {
        let inList = model.list(listID)?.wordIDs.contains(word.id) ?? false
        let example = ContentDB.shared.firstExample(for: word.id)
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(word.lemma.stressShown).font(.title3.bold()).foregroundStyle(Brand.word(scheme))
                    if !word.translit.isEmpty {
                        Text(word.translit).font(.caption).italic().foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Button { model.speak(word) } label: { RoundIcon(symbol: "speaker.wave.2.fill", size: 36) }
            }
            HStack {
                Text(word.translation(model.lang)).font(.headline)
                Spacer()
                Button {
                    model.updateList(listID) { l in
                        if inList { l.wordIDs.removeAll { $0 == word.id } } else { l.wordIDs.append(word.id) }
                    }
                    Feedback.tap()
                } label: {
                    Label(inList ? "Eklendi" : "Ekle", systemImage: inList ? "checkmark" : "plus")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 14).padding(.vertical, 7)
                        .background(Capsule().fill(inList ? Brand.known : Brand.teal))
                        .foregroundStyle(.white)
                }
            }
            if let example {
                Divider()
                VStack(alignment: .leading, spacing: 3) {
                    Label { Text(example.text.stressShown).font(.subheadline) } icon: {
                        Image(systemName: "quote.opening").font(.caption2.weight(.black)).foregroundStyle(Brand.coral)
                    }
                    Label { Text(example.translation(model.lang)).font(.subheadline).foregroundStyle(.secondary) } icon: {
                        Image(systemName: "quote.opening").font(.caption2.weight(.black)).foregroundStyle(Brand.teal)
                    }
                }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color(.secondarySystemGroupedBackground)))
    }
}
