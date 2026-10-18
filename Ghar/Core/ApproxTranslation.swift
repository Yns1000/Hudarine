import SwiftUI
#if canImport(Translation)
import Translation
#endif

struct AutoTranslatedText: View {
    let original: String
    var font: Font = Theme.Typography.body
    var color: Color = Theme.Colors.textPrimary

    var body: some View {
        if #available(iOS 18.0, *), LanguageManager.current.resolvedCode == "fr", !original.isEmpty {
            AutoTranslationEngine(original: original, font: font, color: color)
        } else {
            Text(original)
                .font(font)
                .foregroundStyle(color)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
        }
    }
}

@available(iOS 18.0, *)
@MainActor
private enum TranslationMemory {
    static var store: [Int: String] = [:]
}

@available(iOS 18.0, *)
private struct AutoTranslationEngine: View {
    let original: String
    let font: Font
    let color: Color

    @State private var configuration: TranslationSession.Configuration?
    @State private var translated: String?
    @State private var failed = false
    @State private var showOriginal = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let _ = translated {
                HStack(spacing: Theme.Spacing.sm) {
                    if !showOriginal {
                        Text("Approximate translation (Apple Translate)", bundle: LanguageManager.bundle)
                            .font(Theme.Typography.caption2)
                            .italic()
                            .foregroundStyle(Theme.Colors.textSecondary)
                    }

                    Spacer(minLength: 0)

                    Button {
                        showOriginal.toggle()
                    } label: {
                        Text(showOriginal
                             ? String(localized: "See translation", bundle: LanguageManager.bundle)
                             : String(localized: "See original", bundle: LanguageManager.bundle))
                            .font(Theme.Typography.caption2)
                            .fontWeight(.semibold)
                            .foregroundStyle(Theme.Colors.primary)
                    }
                    .buttonStyle(.plain)
                }
            } else if !failed {
                HStack(spacing: 5) {
                    ProgressView()
                        .controlSize(.mini)
                    Text("Translating", bundle: LanguageManager.bundle)
                        .font(Theme.Typography.caption2)
                        .italic()
                        .foregroundStyle(Theme.Colors.textSecondary.opacity(0.8))
                }
            }

            Text(showOriginal ? original : (translated ?? original))
                .font(font)
                .foregroundStyle(color)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
        }
        .onAppear {
            guard translated == nil, configuration == nil, !failed else { return }
            if let cached = TranslationMemory.store[original.hashValue] {
                translated = cached
                return
            }
            configuration = TranslationSession.Configuration(
                source: Locale.Language(identifier: "en"),
                target: Locale.Language(identifier: "fr")
            )
        }
        .translationTask(configuration) { session in
            do {
                let chunks = Self.chunk(original)
                var results: [String] = []
                for chunk in chunks {
                    let response = try await session.translate(chunk)
                    results.append(response.targetText)
                }
                let joined = results.joined(separator: "\n")
                TranslationMemory.store[original.hashValue] = joined
                translated = joined
            } catch {
                failed = true
                configuration = nil
            }
        }
    }

    private static func chunk(_ text: String, limit: Int = 3000) -> [String] {
        guard text.count > limit else { return [text] }
        var chunks: [String] = []
        var current = ""
        for paragraph in text.components(separatedBy: "\n") {
            if current.count + paragraph.count > limit, !current.isEmpty {
                chunks.append(current)
                current = ""
            }
            current += (current.isEmpty ? "" : "\n") + paragraph
        }
        if !current.isEmpty { chunks.append(current) }
        return chunks
    }
}
