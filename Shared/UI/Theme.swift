import SwiftUI

/// Slovo's own palette: deep teal + warm coral, with amber for transliteration hints.
enum Brand {
    static let teal = Color(red: 0.06, green: 0.43, blue: 0.42)
    static let tealLight = Color(red: 0.30, green: 0.72, blue: 0.69)
    static let coral = Color(red: 1.00, green: 0.48, blue: 0.35)
    static let amber = Color(red: 0.86, green: 0.58, blue: 0.13)
    static let learning = Color(red: 0.23, green: 0.47, blue: 0.85)
    static let almost = Color(red: 0.85, green: 0.58, blue: 0.10)
    static let known = Color(red: 0.20, green: 0.62, blue: 0.38)

    /// Accent for Russian text: teal in light mode, a lighter teal in dark mode.
    static func word(_ scheme: ColorScheme) -> Color { scheme == .dark ? tealLight : teal }

    static func status(_ s: WordStatus) -> Color {
        switch s {
        case .learning: learning
        case .almost: almost
        case .known: known
        }
    }

    static func cardBackground(_ style: WidgetStyle, _ scheme: ColorScheme) -> some ShapeStyle {
        switch (style, scheme) {
        case (.cool, .dark):
            return AnyShapeStyle(LinearGradient(
                colors: [Color(red: 0.05, green: 0.17, blue: 0.18), Color(red: 0.13, green: 0.11, blue: 0.13)],
                startPoint: .topLeading, endPoint: .bottomTrailing))
        case (.cool, _):
            return AnyShapeStyle(LinearGradient(
                colors: [Color(red: 0.90, green: 0.97, blue: 0.96), Color(red: 1.0, green: 0.95, blue: 0.92)],
                startPoint: .topLeading, endPoint: .bottomTrailing))
        case (.minimal, .dark):
            return AnyShapeStyle(Color(white: 0.11))
        case (.minimal, _):
            return AnyShapeStyle(Color(white: 0.98))
        }
    }
}

extension AppearanceMode {
    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

/// Flag in a circle, or a language code pill, depending on settings.
struct LanguageMark: View {
    enum Language { case target(TargetLanguage), translation(TranslationLanguage) }

    let language: Language
    let symbol: LanguageSymbol
    var size: CGFloat = 18

    var body: some View {
        switch symbol {
        case .flag:
            Text(flag)
                .font(.system(size: size * 1.35))
                .frame(width: size, height: size)
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(.primary.opacity(0.08), lineWidth: 0.5))
        case .code:
            Text(code)
                .font(.system(size: size * 0.5, weight: .heavy, design: .rounded))
                .foregroundStyle(.secondary)
                .frame(width: size + 6, height: size * 0.8)
                .background(.primary.opacity(0.08), in: Capsule())
        }
    }

    private var flag: String {
        switch language {
        case .target(let t): t.flag
        case .translation(let t): t.flag
        }
    }

    private var code: String {
        switch language {
        case .target(let t): t.code
        case .translation(let t): t.code
        }
    }
}

/// Small "transliteration" glyph, used before Latin-script readings.
struct TranslitGlyph: View {
    var size: CGFloat = 11
    var body: some View {
        Image(systemName: "character.textbox")
            .font(.system(size: size, weight: .semibold))
            .foregroundStyle(Brand.amber)
    }
}

/// Round tinted icon used for every widget/app action.
struct RoundIcon: View {
    let symbol: String
    var tint: Color = Brand.coral
    var size: CGFloat = 30
    var minimal = false

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.44, weight: .bold))
            .foregroundStyle(minimal ? Color.primary.opacity(0.75) : tint)
            .frame(width: size, height: size)
            .background(Circle().fill(minimal ? Color.primary.opacity(0.07) : tint.opacity(0.16)))
            .overlay(Circle().strokeBorder(minimal ? .clear : tint.opacity(0.25), lineWidth: 0.6))
    }
}
