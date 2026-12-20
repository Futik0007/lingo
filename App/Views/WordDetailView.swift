import SwiftUI

/// Dictionary page: word, translations, grammar tables and every example.
struct WordDetailView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    let word: Word

    private var examples: [Example] { ContentDB.shared.examples(for: word.id) }
    private var forms: WordForms? { WordForms.decode(word.formsJSON) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    StatusButtons(word: word)
                    meaningCard
                    if let forms { grammarCard(forms) }
                    examplesCard
                    Button {
                        model.show(word)
                        dismiss()
                    } label: {
                        Label("Widget'ta göster", systemImage: "rectangle.on.rectangle")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.bordered)
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Kelime detayı")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                }
            }
        }
    }

    // MARK: Parts

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(word.lemma.stressShown)
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundStyle(Brand.word(scheme))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                Spacer()
                Button { model.speak(word) } label: { RoundIcon(symbol: "speaker.wave.2.fill", size: 48) }
            }
            HStack(spacing: 8) {
                if !word.translit.isEmpty {
                    TranslitGlyph(size: 14)
                    Text(word.translit).font(.title3).italic().foregroundStyle(.secondary)
                }
                if let ipa = word.ipa {
                    Text("[\(ipa)]").font(.callout).foregroundStyle(.tertiary)
                }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    Chip(text: word.level.rawValue, tint: Brand.teal)
                    Chip(text: word.pos.title, tint: Brand.amber)
                    if let g = word.gender, !g.isEmpty { Chip(text: genderTitle(g), tint: Brand.coral) }
                    if let a = word.aspect, !a.isEmpty {
                        Chip(text: a == "perfective" ? "СВ · tamamlanmış" : "НСВ · tamamlanmamış", tint: Brand.coral)
                    }
                    ForEach(word.topics.prefix(3), id: \.self) { Chip(text: "\($0.emoji) \($0.title)", tint: .secondary) }
                }
            }
        }
    }

    private var meaningCard: some View {
        Card(title: "Anlam", symbol: "text.book.closed.fill") {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(orderedLanguages, id: \.self) { lang in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        LanguageMark(language: .translation(lang), symbol: .flag, size: 18)
                        Text(word.translation(lang))
                            .font(lang == model.lang ? .title3.bold() : .body)
                            .foregroundStyle(lang == model.lang ? .primary : .secondary)
                    }
                }
                if !word.partners.isEmpty && word.pos == .verb {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Image(systemName: "arrow.left.arrow.right").foregroundStyle(Brand.coral)
                        Text("Görünüş çifti: ").foregroundStyle(.secondary)
                        Text(word.partners.joined(separator: ", ")).bold()
                    }
                    .font(.subheadline)
                }
            }
        }
    }

    private var orderedLanguages: [TranslationLanguage] {
        let primary = model.lang
        return ([primary] + TranslationLanguage.allCases.filter { $0 != primary })
            .filter { !(word.lang == .en && $0 == .en) }
    }

    @ViewBuilder
    private func grammarCard(_ forms: WordForms) -> some View {
        Card(title: "Çekim", symbol: "tablecells.fill") {
            VStack(alignment: .leading, spacing: 14) {
                if let conj = forms.conj {
                    FormTable(title: word.aspect == "perfective" ? "Gelecek zaman" : "Şimdiki zaman",
                              rows: zip(["я", "ты", "он/она́", "мы", "вы", "они́"], conj.present).map { ($0, $1) })
                    FormTable(title: "Geçmiş zaman",
                              rows: zip(["он", "она́", "оно́", "они́"], conj.past).map { ($0, $1) })
                    FormTable(title: "Emir kipi",
                              rows: zip(["ты", "вы"], conj.imperative).map { ($0, $1) })
                }
                if let decl = forms.decl, let sg = decl.sg {
                    CaseTable(columns: ["Tekil", "Çoğul"], values: [sg, decl.pl ?? []])
                }
                if let decl = forms.decl, let m = decl.m {
                    CaseTable(columns: ["Er.", "Diş.", "Nötr", "Çoğ."],
                              values: [m, decl.f ?? [], decl.n ?? [], forms.decl?.pl ?? []])
                }
                if let short = forms.short, short.contains(where: { !$0.isEmpty }) {
                    FormTable(title: "Kısa biçim", rows: zip(["er.", "diş.", "nötr", "çoğ."], short).map { ($0, $1) })
                }
                if let comp = forms.comparative, !comp.isEmpty {
                    FormTable(title: "Karşılaştırma", rows: [("daha …", comp)])
                }
            }
        }
    }

    private var examplesCard: some View {
        Card(title: "Örnekler", symbol: "quote.bubble.fill") {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(examples) { ex in
                    HStack(alignment: .center, spacing: 10) {
                        ExampleText(example: ex, lang: model.lang, display: { $0.stressShown })
                        Spacer(minLength: 4)
                        Button { model.speak(ex) } label: { RoundIcon(symbol: "speaker.wave.1.fill", size: 36) }
                    }
                    .padding(.vertical, 12)
                    if ex.id != examples.last?.id { Divider() }
                }
            }
        }
    }

    private func genderTitle(_ g: String) -> String {
        switch g {
        case "m": "eril"
        case "f": "dişil"
        case "n": "nötr"
        case "pl": "çoğul"
        default: g
        }
    }
}

struct Card<Content: View>: View {
    let title: String
    let symbol: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: symbol)
                .font(.headline)
                .foregroundStyle(Brand.teal)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 22).fill(Color(.secondarySystemGroupedBackground)))
    }
}

private struct FormTable: View {
    let title: String
    let rows: [(String, String)]

    var body: some View {
        if rows.contains(where: { !$0.1.isEmpty }) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 5) {
                    ForEach(rows.filter { !$0.1.isEmpty }, id: \.0) { row in
                        GridRow {
                            Text(row.0.stressShown).foregroundStyle(.secondary)
                            Text(row.1.stressShown).fontWeight(.medium)
                        }
                    }
                }
                .font(.system(size: 16))
            }
        }
    }
}

private struct CaseTable: View {
    let columns: [String]
    let values: [[String]]
    private let cases = [("Yalın", "кто? что?"), ("İlgi", "кого? чего?"), ("Yönelme", "кому? чему?"),
                         ("Belirtme", "кого? что?"), ("Araç", "кем? чем?"), ("Bulunma", "о ком? о чём?")]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Hâl çekimi").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
            ScrollView(.horizontal, showsIndicators: false) {
                Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 6) {
                    GridRow {
                        Text("")
                        ForEach(columns, id: \.self) { Text($0).font(.caption.weight(.bold)).foregroundStyle(.secondary) }
                    }
                    ForEach(cases.indices, id: \.self) { i in
                        GridRow {
                            VStack(alignment: .leading, spacing: 0) {
                                Text(cases[i].0).font(.caption.weight(.semibold))
                                Text(cases[i].1).font(.caption2).foregroundStyle(.tertiary)
                            }
                            ForEach(values.indices, id: \.self) { c in
                                Text(i < values[c].count ? values[c][i].stressShown : "").font(.system(size: 15, weight: .medium))
                            }
                        }
                    }
                }
            }
        }
    }
}
