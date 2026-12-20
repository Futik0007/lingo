import SwiftUI
import AVFoundation

struct LevelPickerView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(CEFRLevel.allCases, id: \.self) { level in
                        let selected = model.settings.level == level
                        let count = model.targetWords.filter { $0.level == level }.count
                        Button { model.settings.level = level } label: {
                            HStack(spacing: 14) {
                                Text(level.rawValue)
                                    .font(.headline.bold())
                                    .foregroundStyle(.white)
                                    .frame(width: 46, height: 46)
                                    .background(Circle().fill(selected ? Brand.teal : Color.gray.opacity(0.6)))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(level.title).font(.headline)
                                    Text(level.detail).font(.subheadline).foregroundStyle(.secondary)
                                    Text(count == 0 ? "Henüz kelime yok" : "\(count) kelime")
                                        .font(.caption).foregroundStyle(count == 0 ? .orange : .secondary)
                                }
                                Spacer()
                                if selected { Image(systemName: "checkmark.circle.fill").foregroundStyle(Brand.teal) }
                            }
                            .padding(14)
                            .background(RoundedRectangle(cornerRadius: 18).fill(selected ? Brand.teal.opacity(0.10) : Color(.secondarySystemGroupedBackground)))
                            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(selected ? Brand.teal : .clear, lineWidth: 1.5))
                        }
                        .buttonStyle(.plain)
                    }
                    Text("Önce kendi seviyenin kelimeleri gelir, arada bir üst seviyeden bir kelime ve tekrar için alt seviyeler. Seviye değişince quiz de baştan başlar.")
                        .font(.footnote).foregroundStyle(.secondary).padding(.top, 6)
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Seviye seç")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Bitti") { dismiss() } } }
        }
    }
}

struct PersonalizationView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var tab = 0
    @State private var goals: [Goal] = []
    @State private var interests: [Topic] = []

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("", selection: $tab) {
                    Text("Hedefler").tag(0)
                    Text("İlgi alanları").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(16)
                ScrollView {
                    if tab == 0 { goalsList } else { interestsGrid }
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Kişiselleştirme")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Vazgeç") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Bitti") {
                        model.settings.goals = goals
                        model.settings.interests = interests
                        dismiss()
                    }
                    .disabled(interests.count < 3 || goals.isEmpty)
                }
            }
            .onAppear {
                goals = model.settings.goals
                interests = model.settings.interests
            }
        }
    }

    private var goalsList: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Bu dili neden öğreniyorsun?").font(.title2.bold())
            Text("En fazla 3 neden seç").font(.subheadline).foregroundStyle(Brand.teal)
            ForEach(Goal.allCases, id: \.self) { goal in
                let on = goals.contains(goal)
                Button {
                    if on { goals.removeAll { $0 == goal } } else if goals.count < 3 { goals.append(goal) }
                } label: {
                    HStack(spacing: 12) {
                        Text(goal.emoji).font(.title)
                        VStack(alignment: .leading) {
                            Text(goal.title).font(.headline)
                            Text(goal.subtitle).font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: on ? "checkmark.circle.fill" : "circle").foregroundStyle(on ? Brand.teal : .secondary)
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 16).fill(on ? Brand.teal.opacity(0.10) : Color(.secondarySystemGroupedBackground)))
                    .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(on ? Brand.teal : .clear, lineWidth: 1.5))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 24)
    }

    private var interestsGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("İlgi alanların neler?").font(.title2.bold())
            Text("Sana uygun kelimeler için en az 3 alan seç (\(interests.count) seçili)")
                .font(.subheadline).foregroundStyle(interests.count < 3 ? .orange : Brand.teal)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing: 10) {
                ForEach(Topic.allCases, id: \.self) { topic in
                    let on = interests.contains(topic)
                    let count = model.targetWords.filter { $0.topics.contains(topic) }.count
                    Button {
                        if on { interests.removeAll { $0 == topic } } else { interests.append(topic) }
                    } label: {
                        HStack(spacing: 8) {
                            Text(topic.emoji)
                            VStack(alignment: .leading, spacing: 0) {
                                Text(topic.title).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
                                Text("\(count) kelime").font(.caption2).foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                            if on { Image(systemName: "checkmark.circle.fill").foregroundStyle(Brand.teal) }
                        }
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 14).fill(on ? Brand.teal.opacity(0.10) : Color(.secondarySystemGroupedBackground)))
                        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(on ? Brand.teal : .clear, lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 24)
    }
}

struct VoiceSettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var voices: [AVSpeechSynthesisVoice] = []

    var body: some View {
        @Bindable var model = model
        Form {
            if !voices.contains(where: { $0.quality != .default }) {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Geliştirilmiş ses yok", systemImage: "speaker.badge.exclamationmark.fill")
                            .font(.headline).foregroundStyle(Brand.coral)
                        Text("Daha doğal bir ses için: Ayarlar › Erişilebilirlik › Seslendirilen İçerik › Sesler › \(model.settings.target.turkishName) yolundan \"Geliştirilmiş\" veya \"Premium\" bir ses indir. Sonra buraya dön.")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
            Section("Kullanılabilir sesler") {
                ForEach(voices, id: \.identifier) { voice in
                    let selected = (model.settings.voiceID(for: model.settings.target) ?? voices.first?.identifier) == voice.identifier
                    HStack {
                        VStack(alignment: .leading) {
                            Text(voice.name)
                            Text("\(Locale.current.localizedString(forIdentifier: voice.language) ?? voice.language) · \(Speaker.qualityTitle(voice))")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if selected { Image(systemName: "checkmark").foregroundStyle(Brand.teal) }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        model.settings.voiceByLanguage[model.settings.target.rawValue] = voice.identifier
                        preview()
                    }
                }
                if voices.isEmpty { Text("\(model.settings.target.turkishName) ses bulunamadı").foregroundStyle(.secondary) }
            }
            Section("Konuşma ayarları") {
                LabeledPicker(title: "Hız", selection: $model.settings.rate, options: SpeechRate.allCases) { $0.title }
                LabeledPicker(title: "Ton", selection: $model.settings.pitch, options: SpeechPitch.allCases) { $0.title }
                Toggle("İkinci dokunuşta yavaş oku", isOn: $model.settings.slowerOnSecondTap)
                Button { preview() } label: { Label("Dinle", systemImage: "play.circle.fill") }
            }
            if model.settings.target.hasStress { Section {
                Toggle("Vurgu düzeltmesi (IPA)", isOn: $model.settings.stressCorrection)
                if let castle = word("замок") {
                    HStack {
                        Button("за́мок (şato)") { Task { await Speaker.shared.speak(example: Example(id: -1, wordID: castle.id, order: 0, text: "за́мок", translit: "", tr: "", en: "", ipa: [IPASpan(start: 0, length: 5, ipa: "ˈzamək")])) } }
                        Spacer()
                        Button("замо́к (kilit)") { Task { await Speaker.shared.speak(example: Example(id: -2, wordID: castle.id, order: 0, text: "замо́к", translit: "", tr: "", en: "", ipa: [IPASpan(start: 0, length: 5, ipa: "zɐˈmok")])) } }
                    }
                    .buttonStyle(.bordered)
                }
            } footer: {
                Text("Kelimelerin çoğunu ses kendi doğal telaffuzuyla okur. Açıkken yalnızca vurgusu karışabilen kelimeler (за́мок/замо́к gibi) ve sesin yanlış vurguladığı kelimeler IPA ile okunur.")
            } }
        }
        .navigationTitle("Ses")
        .onAppear { voices = Speaker.voices(for: model.settings.target) }
    }

    private func word(_ bare: String) -> Word? { ContentDB.shared.words.first { $0.bare == bare } ?? ContentDB.shared.words.first }

    private func preview() {
        if let w = model.current { model.speak(w) }
    }
}

struct WidgetGuideView: View {
    @Environment(\.dismiss) private var dismiss
    var focusOnList: String? = nil

    var body: some View {
        NavigationStack {
            List {
                if let focusOnList {
                    Section("Listeni widget'a koy") {
                        step(1, "Ana ekrandaki Slovo widget'ına **basılı tut**.")
                        step(2, "**Widget'ı Düzenle**'ye dokun.")
                        step(3, "**Kelimeler** satırından **\(focusOnList)** listesini seç.")
                    }
                }
                Section("Ana ekran") {
                    step(1, "Ana ekranda boş bir yere basılı tut.")
                    step(2, "Sol üstteki **Düzenle**'ye, sonra **Widget Ekle**'ye dokun.")
                    step(3, "**Slovo**'yu ara, Küçük, Orta veya Büyük boyutu seç.")
                    step(4, "**Widget Ekle**'ye dokun ve istediğin yere yerleştir.")
                }
                Section("Kilit ekranı") {
                    step(1, "Kilit ekranına basılı tut, **Özelleştir › Kilit Ekranı**'nı seç.")
                    step(2, "Saatin altındaki alana dokun ve **Slovo**'yu ekle.")
                }
                Section("İpuçları") {
                    Label("Hoparlöre dokun: uygulama açılmadan okunur. İki kez dokunursan yavaş okur.", systemImage: "speaker.wave.2.fill")
                    Label("Büyük widget'ta kelimeyi doğrudan işaretleyebilirsin.", systemImage: "checkmark.circle")
                    Label("Kitap simgesi kelimenin detay sayfasını açar.", systemImage: "character.book.closed.fill")
                }
            }
            .navigationTitle("Widget ekle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Tamam") { dismiss() } } }
        }
    }

    private func step(_ n: Int, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(n)")
                .font(.headline).foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(Circle().fill(Brand.teal))
            Text(text)
        }
    }
}
