import SwiftUI
import WidgetKit

/// Quick recall: multiple choice in both directions, then "how well do you know it?".
struct QuizCard: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var scheme
    @State private var question: QuizQuestion?
    @State private var picked: Word?

    var body: some View {
        Group {
            if let q = question {
                content(q)
            } else {
                Text("Tekrar edilecek kelime yok. Hatırlatıcı kur ya da kelimeleri \"Öğreniyorum\" olarak işaretle.")
                    .font(.subheadline).foregroundStyle(.secondary)
                    .padding(16)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 22).fill(Color(.secondarySystemGroupedBackground)))
        .onAppear { if question == nil { advance() } }
        .onChange(of: model.settings.target) { advance() }
        .onChange(of: model.settings.level) { advance() }
    }

    @ViewBuilder
    private func content(_ q: QuizQuestion) -> some View {
        let target = model.settings.target
        let lang = model.lang
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                StatusBadge(status: model.status(q.word) ?? (model.state.reminderWords.contains(q.word.id) ? .learning : nil))
                if model.state.reminderWords.contains(q.word.id) {
                    Image(systemName: "bell.fill").font(.caption).foregroundStyle(Brand.coral)
                }
                Spacer()
                HStack(spacing: 4) {
                    Text(q.direction == .meaning ? target.flag : lang.flag)
                    Image(systemName: "arrow.right").font(.caption2)
                    Text(q.direction == .meaning ? lang.flag : target.flag)
                }
                .font(.subheadline)
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(.primary.opacity(0.06), in: Capsule())
            }

            if q.direction == .meaning {
                Text(q.word.lemma.stressShown).font(.system(size: 30, weight: .bold, design: .rounded)).foregroundStyle(Brand.word(scheme))
                if !q.word.translit.isEmpty {
                    Text(q.word.translit).font(.subheadline).italic().foregroundStyle(.secondary)
                }
                Text("Ne anlama geliyor?").font(.subheadline).foregroundStyle(.secondary)
            } else {
                Text(q.word.translation(lang)).font(.system(size: 28, weight: .bold, design: .rounded))
                Text("\(target.turkishName) nasıl söylenir?").font(.subheadline).foregroundStyle(.secondary)
            }

            VStack(spacing: 8) {
                ForEach(q.options) { option in
                    optionButton(option, q)
                }
            }

            if let picked {
                let correct = picked.id == q.word.id
                HStack {
                    if correct {
                        Label("Harika!", systemImage: "sparkles").foregroundStyle(Brand.known)
                    } else {
                        Label("Doğrusu: \(q.direction == .meaning ? q.word.translation(lang) : q.word.lemma.stressShown)", systemImage: "lightbulb.fill")
                            .foregroundStyle(Brand.coral)
                    }
                    Spacer()
                    Button { advance() } label: {
                        Label("Sonraki", systemImage: "chevron.right")
                            .labelStyle(TrailingIconLabel())
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background(Brand.teal.opacity(0.12), in: Capsule())
                    }
                }
                .font(.subheadline.weight(.semibold))
                Text("Bu kelimeyi ne kadar iyi biliyorsun?").font(.caption).foregroundStyle(.secondary)
                StatusButtons(word: q.word)
            }
        }
        .padding(16)
    }

    private func optionButton(_ option: Word, _ q: QuizQuestion) -> some View {
        let lang = model.lang
        let isAnswer = option.id == q.word.id
        let isPicked = picked?.id == option.id
        let state: OptionState = picked == nil ? .idle : (isAnswer ? .correct : (isPicked ? .wrong : .dimmed))
        return Button {
            guard picked == nil else { return }
            picked = option
            let correct = isAnswer
            Store.updateState { WidgetQuizEngine.recordAnswer(&$0, wordID: q.word.id, correct: correct) }
            WidgetCenter.shared.reloadAllTimelines()
            model.refresh()
            if correct { Feedback.correct() } else { Feedback.wrong() }
            if q.direction == .meaning { model.speak(q.word) }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text(q.direction == .meaning ? option.translation(lang) : option.lemma.stressShown).font(.body.weight(.semibold))
                    if q.direction == .recall && !option.translit.isEmpty {
                        Text(option.translit).font(.caption).italic().foregroundStyle(.secondary)
                    }
                }
                Spacer()
                switch state {
                case .correct: Image(systemName: "checkmark.circle.fill").foregroundStyle(Brand.known)
                case .wrong: Image(systemName: "xmark.circle.fill").foregroundStyle(Brand.coral)
                default: EmptyView()
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 14).fill(state.fill))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(state.stroke, lineWidth: 1.5))
            .opacity(state == .dimmed ? 0.5 : 1)
        }
        .buttonStyle(.plain)
    }

    private func advance() {
        withAnimation(.snappy) {
            question = Quiz.next(state: model.state, target: model.settings.target, level: model.settings.level,
                                 previous: question)
            picked = nil
        }
    }

    private enum OptionState {
        case idle, correct, wrong, dimmed

        var fill: Color {
            switch self {
            case .correct: Brand.known.opacity(0.12)
            case .wrong: Brand.coral.opacity(0.12)
            default: Color.primary.opacity(0.04)
            }
        }

        var stroke: Color {
            switch self {
            case .correct: Brand.known
            case .wrong: Brand.coral
            default: Color.primary.opacity(0.08)
            }
        }
    }
}

struct TrailingIconLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.title
            configuration.icon
        }
    }
}
