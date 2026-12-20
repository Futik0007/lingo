import SwiftUI
import AVFoundation
import UserNotifications

struct SlovoSettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var showLevel = false
    @State private var showPersonalization = false
    @State private var showWidgetGuide = false
    @State private var confirmReset = false
    @State private var notificationsDenied = false
    @State private var showTargetPicker = false
    @State private var showTranslationPicker = false

    var body: some View {
        @Bindable var model = model
        Form {
            // MARK: Learning
            Section("Öğrenme ayarları") {
                HStack(alignment: .top) {
                    Button { showTranslationPicker = true } label: {
                        LanguageColumn(caption: "Çeviri dili", flag: model.lang.flag, name: model.lang.title)
                    }
                    Image(systemName: "arrow.right")
                        .foregroundStyle(Brand.teal)
                        .padding(10)
                        .background(Brand.teal.opacity(0.12), in: Circle())
                        .padding(.top, 22)
                    Button { showTargetPicker = true } label: {
                        LanguageColumn(caption: "Öğreniyorum", flag: model.settings.target.flag,
                                       name: "\(model.settings.target.nativeName) (\(model.settings.target.turkishName))")
                    }
                }
                .buttonStyle(.plain)
                .padding(.vertical, 4)
                Button { showLevel = true } label: {
                    HStack {
                        Text("Seviye").foregroundStyle(.secondary)
                        Text(model.settings.level.rawValue)
                            .font(.subheadline.bold()).foregroundStyle(.white)
                            .padding(.horizontal, 9).padding(.vertical, 3)
                            .background(Brand.teal, in: Capsule())
                        Text(model.settings.level.title).foregroundStyle(.primary)
                        Spacer()
                        Text("Değiştir").foregroundStyle(Brand.teal)
                        Image(systemName: "chevron.right").font(.caption).foregroundStyle(Brand.teal)
                    }
                }
                Button { showPersonalization = true } label: {
                    HStack {
                        Image(systemName: "sparkles").foregroundStyle(Brand.coral)
                        VStack(alignment: .leading) {
                            Text("Kişiselleştirme").foregroundStyle(.primary)
                            Text("\(model.settings.goals.count) hedef, \(model.settings.interests.count) ilgi alanı")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
                    }
                }
            }

            // MARK: Appearance
            Section("Görünüm") {
                HStack(spacing: 12) {
                    ForEach(AppearanceMode.allCases, id: \.self) { mode in
                        AppearanceTile(mode: mode, selected: model.settings.appearance == mode) {
                            model.settings.appearance = mode
                        }
                    }
                }
                .padding(.vertical, 6)
            }

            // MARK: Voice
            Section("Ses") {
                NavigationLink { VoiceSettingsView() } label: {
                    HStack {
                        Image(systemName: "speaker.wave.2.fill").foregroundStyle(Brand.coral)
                        VStack(alignment: .leading) {
                            Text("Konuşma sesi")
                            Text(voiceSummary).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                if model.settings.target.hasStress {
                    Toggle("Vurgu düzeltmesi (IPA)", isOn: $model.settings.stressCorrection)
                }
                Toggle("Ses efektleri", isOn: $model.settings.soundEffects)
            }

            // MARK: Reminders
            Section {
                Toggle("Hatırlatıcılar", isOn: Binding(
                    get: { model.settings.remindersEnabled },
                    set: { on in
                        if on {
                            Task {
                                let granted = await ReminderScheduler.requestPermission()
                                notificationsDenied = !granted
                                model.settings.remindersEnabled = granted
                            }
                        } else {
                            model.settings.remindersEnabled = false
                        }
                    }))
                if notificationsDenied {
                    Text("Bildirim izni kapalı. Ayarlar › Bildirimler › Slovo'dan açabilirsin.")
                        .font(.caption).foregroundStyle(.red)
                }
                if model.settings.remindersEnabled {
                    NotificationPreview()
                    Stepper(value: $model.settings.remindersPerDay, in: 1...12) {
                        HStack {
                            Text("Günlük hatırlatma")
                            Spacer()
                            Text("\(model.settings.remindersPerDay)").foregroundStyle(.secondary)
                        }
                    }
                    DatePicker("Başlangıç", selection: minutesBinding(\.reminderStartMinutes), displayedComponents: .hourAndMinute)
                    DatePicker("Bitiş", selection: minutesBinding(\.reminderEndMinutes), displayedComponents: .hourAndMinute)
                }
            } header: {
                Text("Hatırlatıcılar")
            } footer: {
                Text("Hatırlatıcı kurduğun ve öğrenmekte olduğun kelimeler, belirlediğin saat aralığında bildirim olarak gelir.")
            }

            // MARK: Widget
            Section {
                WidgetPreview()
                    .listRowInsets(EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
                Toggle("Bayrakları göster", isOn: $model.settings.showFlags)
                if model.settings.target.hasTranslit {
                    Toggle("Okunuşu (translit) göster", isOn: $model.settings.showTranslit)
                }
                if model.settings.target.hasStress {
                    Toggle("Vurgu işaretlerini göster", isOn: $model.settings.showStressMarks)
                }
                Toggle(isOn: $model.settings.quizMode) {
                    VStack(alignment: .leading) {
                        Text("Gizli çeviri modu")
                        Text("Çeviri, dokunana kadar gizli kalır").font(.caption).foregroundStyle(.secondary)
                    }
                }
                LabeledPicker(title: "Stil", selection: $model.settings.widgetStyle, options: WidgetStyle.allCases) { $0.title }
                LabeledPicker(title: "Görünüm", selection: $model.settings.widgetAppearance, options: AppearanceMode.allCases) { $0.title }
                LabeledPicker(title: "Yenileme aralığı (saat)", selection: $model.settings.refreshHours, options: SlovoSettings.refreshOptions) { "\($0)" }
                LabeledPicker(title: "Dil sembolü", selection: $model.settings.languageSymbol, options: LanguageSymbol.allCases) { $0.title }
                LabeledPicker(title: "Yazı tipi", selection: $model.settings.boldFont, options: [false, true]) { $0 ? "Kalın" : "Normal" }
                LockScreenPreview()
            } header: {
                Text("Widget")
            }

            // MARK: Words
            Section("Kelime yönetimi") {
                NavigationLink { KnownWordsView() } label: {
                    HStack {
                        Image(systemName: "list.bullet").foregroundStyle(Brand.teal)
                        Text("Bildiğim kelimeleri yönet")
                        Spacer()
                        Text("\(model.knownWords.count)")
                            .font(.caption.bold())
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Brand.teal.opacity(0.15), in: Capsule())
                    }
                }
                NavigationLink { HistoryView() } label: {
                    Label("Geçmiş", systemImage: "clock.arrow.circlepath")
                }
                Button(role: .destructive) { confirmReset = true } label: {
                    Label("İlerlemeyi sıfırla", systemImage: "trash")
                }
            }

            BackupSection()

            #if !SLOVO_EMBEDDED
            UpdateSection()
            #endif

            // MARK: About
            Section {
                Button { showWidgetGuide = true } label: {
                    Label("Widget'ı ana ekrana ekle", systemImage: "plus.app")
                }
                LabeledContent("Kelime sayısı", value: "\(model.targetWords.count) \(model.settings.target.turkishName)")
                LabeledContent("Sürüm", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "–")
            } header: {
                Text("Hakkında")
            } footer: {
                Text("Sözlük verisi: OpenRussian.org (CC BY-SA 4.0). Vurgu, çekim tabloları ve görünüş çiftleri bu kaynaktan gelir.")
            }
        }
        .navigationTitle("Ayarlar")
        .sheet(isPresented: $showLevel) { LevelPickerView() }
        .sheet(isPresented: $showTargetPicker) { TargetLanguagePicker() }
        .sheet(isPresented: $showTranslationPicker) { TranslationLanguagePicker() }
        .sheet(isPresented: $showPersonalization) { PersonalizationView() }
        .sheet(isPresented: $showWidgetGuide) { WidgetGuideView() }
        .confirmationDialog("Tüm ilerleme silinsin mi?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Sıfırla", role: .destructive) { model.resetKnowledge() }
        } message: {
            Text("Bildiğin kelimeler, geçmiş ve hatırlatıcılar silinir. Bu işlem geri alınamaz.")
        }
    }

    private var voiceSummary: String {
        let target = model.settings.target
        let voice = model.settings.voiceID(for: target).flatMap(AVSpeechSynthesisVoice.init(identifier:))
            ?? Speaker.voices(for: target).first
        guard let voice else { return "\(target.turkishName) ses bulunamadı" }
        return "\(voice.name) (\(Speaker.qualityTitle(voice))) · \(model.settings.rate.title)"
    }

    private func minutesBinding(_ key: WritableKeyPath<SlovoSettings, Int>) -> Binding<Date> {
        Binding(
            get: { Calendar.current.startOfDay(for: .now).addingTimeInterval(TimeInterval(model.settings[keyPath: key] * 60)) },
            set: { date in
                let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                model.settings[keyPath: key] = (c.hour ?? 0) * 60 + (c.minute ?? 0)
            })
    }
}

// MARK: - Small pieces

struct LabeledPicker<T: Hashable>: View {
    let title: String
    @Binding var selection: T
    let options: [T]
    let label: (T) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline).foregroundStyle(.secondary)
            Picker(title, selection: $selection) {
                ForEach(options, id: \.self) { Text(label($0)).tag($0) }
            }
            .pickerStyle(.segmented)
        }
        .padding(.vertical, 2)
    }
}

private struct AppearanceTile: View {
    let mode: AppearanceMode
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 12)
                    .fill(fill)
                    .frame(height: 58)
                    .overlay(Image(systemName: symbol).font(.title2).foregroundStyle(mode == .dark ? .white : Brand.teal))
                Text(mode.title).font(.subheadline.weight(selected ? .semibold : .regular))
                    .foregroundStyle(selected ? .primary : .secondary)
            }
            .padding(8)
            .background(RoundedRectangle(cornerRadius: 16).fill(selected ? Brand.teal.opacity(0.10) : .clear))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(selected ? Brand.teal : .clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
    }

    private var symbol: String {
        switch mode {
        case .system: "iphone"
        case .light: "sun.max.fill"
        case .dark: "moon.fill"
        }
    }

    private var fill: Color {
        switch mode {
        case .system: Brand.teal.opacity(0.12)
        case .light: Color(white: 0.95)
        case .dark: Color(white: 0.2)
        }
    }
}

private struct NotificationPreview: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let word = model.current {
            let content = ReminderScheduler.makeContent(word: word, settings: model.settings)
            VStack(alignment: .leading, spacing: 6) {
                Text("ÖNİZLEME").font(.caption2.bold()).foregroundStyle(.secondary)
                HStack(alignment: .top, spacing: 10) {
                    RoundedRectangle(cornerRadius: 9)
                        .fill(LinearGradient(colors: [Brand.teal, Brand.tealLight], startPoint: .top, endPoint: .bottom))
                        .frame(width: 38, height: 38)
                        .overlay(Text("С").font(.system(size: 22, weight: .heavy, design: .rounded)).foregroundStyle(.white))
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(content.title).font(.subheadline.bold()).lineLimit(2)
                            Spacer()
                            Text("şimdi").font(.caption2).foregroundStyle(.secondary)
                        }
                        Text(content.body).font(.caption).foregroundStyle(.secondary).lineLimit(3)
                    }
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 18).fill(Color(.tertiarySystemFill)))
            }
            .padding(.vertical, 4)
        }
    }
}

/// Live preview of the medium widget, using the same view code as the real widget.
struct WidgetPreview: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var systemScheme

    var body: some View {
        if let word = model.current {
            let scheme = model.settings.widgetAppearance.colorScheme ?? systemScheme
            MediumCard(model: model.cardModel(for: word))
                .padding(16)
                .frame(height: 172)
                .environment(\.colorScheme, scheme)
                .background(RoundedRectangle(cornerRadius: 24).fill(Brand.cardBackground(model.settings.widgetStyle, scheme)))
                .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(.primary.opacity(0.06)))
                .shadow(color: .black.opacity(0.08), radius: 8, y: 3)
        }
    }
}

private struct LockScreenPreview: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let word = model.current {
            VStack(alignment: .leading, spacing: 8) {
                Text("Kilit ekranı").font(.subheadline).foregroundStyle(.secondary)
                ZStack(alignment: .topLeading) {
                    LinearGradient(colors: [Color(red: 0.12, green: 0.20, blue: 0.30), Color(red: 0.45, green: 0.30, blue: 0.40)],
                                   startPoint: .top, endPoint: .bottom)
                    LockRectangularCard(model: model.cardModel(for: word))
                        .foregroundStyle(.white)
                        .frame(width: 170, alignment: .leading)
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.12)))
                        .padding(14)
                }
                .frame(height: 120)
                .clipShape(RoundedRectangle(cornerRadius: 18))
            }
        }
    }
}


// MARK: - Language pickers

private struct LanguageColumn: View {
    let caption: String
    let flag: String
    let name: String

    var body: some View {
        VStack(spacing: 6) {
            Text(caption).font(.caption).foregroundStyle(.secondary)
            Text(flag).font(.system(size: 34)).frame(width: 40, height: 40).clipShape(Circle())
            Text(name).font(.subheadline.weight(.semibold)).multilineTextAlignment(.center).lineLimit(2)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }
}

struct TargetLanguagePicker: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(TargetLanguage.allCases, id: \.self) { lang in
                    let count = ContentDB.shared.words(in: lang).count
                    let selected = model.settings.target == lang
                    Button {
                        model.settings.target = lang
                        dismiss()
                    } label: {
                        HStack(spacing: 14) {
                            Text(lang.flag).font(.system(size: 30)).frame(width: 36, height: 36).clipShape(Circle())
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(lang.nativeName) (\(lang.turkishName))").font(.headline)
                                Text(count == 0 ? "Yakında" : "\(count) kelime").font(.caption)
                                    .foregroundStyle(count == 0 ? .orange : .secondary)
                            }
                            Spacer()
                            if selected { Image(systemName: "checkmark.circle.fill").foregroundStyle(Brand.teal) }
                        }
                        .padding(.vertical, 4)
                    }
                    .disabled(count == 0)
                    .listRowBackground(selected ? Brand.teal.opacity(0.10) : nil)
                }
            }
            .navigationTitle("Öğrenmek istediğim dil")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Bitti") { dismiss() } } }
        }
    }
}

struct TranslationLanguagePicker: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(TranslationLanguage.allCases, id: \.self) { lang in
                    let disabled = model.settings.target == .en && lang == .en
                    Button {
                        model.settings.translation = lang
                        dismiss()
                    } label: {
                        HStack(spacing: 14) {
                            Text(lang.flag).font(.system(size: 30)).frame(width: 36, height: 36).clipShape(Circle())
                            Text(lang.title).font(.headline)
                            Spacer()
                            if model.lang == lang { Image(systemName: "checkmark.circle.fill").foregroundStyle(Brand.teal) }
                        }
                        .padding(.vertical, 4)
                    }
                    .disabled(disabled)
                }
            }
            .navigationTitle("Çeviri dili")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Bitti") { dismiss() } } }
        }
    }
}
