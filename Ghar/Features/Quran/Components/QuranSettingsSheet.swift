import SwiftUI

struct QuranSettingsSheet: View {
    @Bindable var settings: QuranSettingsManager

    var availableReciters: [QuranEdition]
    var availableTranslations: [QuranEdition]

    var onReciterChanged: (() -> Void)?
    var onTranslationChanged: (() -> Void)?
    var onTajweedChanged: (() -> Void)?

    private var currentReciterName: String {
        availableReciters.first { $0.identifier == settings.selectedReciter }?.englishName ?? "Select"
    }

    private var currentTranslationName: String {
        availableTranslations.first { $0.identifier == settings.selectedTranslation }?.englishName ?? "Select"
    }

    private var currentTranslationLang: String {
        guard let edition = availableTranslations.first(where: { $0.identifier == settings.selectedTranslation }) else { return "" }
        return Self.languageFlags[edition.language] ?? edition.language.uppercased()
    }

    static let languageFlags: [String: String] = [
        "ar": "🇸🇦", "en": "🇬🇧", "fr": "🇫🇷", "tr": "🇹🇷", "ur": "🇵🇰",
        "id": "🇮🇩", "bn": "🇧🇩", "de": "🇩🇪", "es": "🇪🇸", "ru": "🇷🇺",
        "fa": "🇮🇷", "nl": "🇳🇱", "it": "🇮🇹", "pt": "🇧🇷", "zh": "🇨🇳",
        "ja": "🇯🇵", "ko": "🇰🇷", "ms": "🇲🇾", "ha": "🇳🇬", "sw": "🇹🇿",
        "hi": "🇮🇳", "ta": "🇮🇳", "ml": "🇮🇳", "th": "🇹🇭", "pl": "🇵🇱",
        "ku": "🇮🇶", "az": "🇦🇿", "bs": "🇧🇦", "sq": "🇦🇱", "so": "🇸🇴",
        "cs": "🇨🇿", "tg": "🇹🇯", "tt": "🇷🇺", "ug": "🇨🇳", "uz": "🇺🇿",
        "am": "🇪🇹", "ro": "🇷🇴", "bg": "🇧🇬", "no": "🇳🇴", "sv": "🇸🇪",
        "dv": "🇲🇻", "my": "🇲🇲", "ps": "🇦🇫"
    ]

    static func languageDisplayName(_ code: String) -> String {
        let locale = Locale(identifier: "en")
        return locale.localizedString(forLanguageCode: code)?.capitalized ?? code.uppercased()
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Spacing.lg) {
                    typographySection
                    displaySection
                    reciterRow
                    translationRow
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.top, Theme.Spacing.md)
                .padding(.bottom, Theme.Spacing.xxl)
            }
            .background(Theme.Colors.background)
            .navigationTitle(String(localized: "Settings", bundle: LanguageManager.bundle))
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: String.self) { dest in
                if dest == "reciter" {
                    ReciterPickerView(
                        availableReciters: availableReciters,
                        settings: settings,
                        onReciterChanged: onReciterChanged
                    )
                } else if dest == "translation" {
                    TranslationPickerView(
                        availableTranslations: availableTranslations,
                        settings: settings,
                        onTranslationChanged: onTranslationChanged
                    )
                }
            }
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button(String(localized: "OK", bundle: LanguageManager.bundle)) {
                        UIApplication.shared.sendAction(
                            #selector(UIResponder.resignFirstResponder),
                            to: nil, from: nil, for: nil
                        )
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.Colors.primary)
                }
            }
        }
    }

    private var typographySection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            sectionHeader(title: "Typography", icon: "textformat.size")

            VStack(spacing: Theme.Spacing.sm) {
                HStack {
                    Text("Arabic Font Size", bundle: LanguageManager.bundle)
                        .font(Theme.Typography.callout)
                        .foregroundStyle(Theme.Colors.textPrimary)
                    Spacer()
                    Text("\(Int(settings.arabicFontSize))")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.Colors.primary)
                }

                Slider(value: $settings.arabicFontSize, in: 18...48, step: 2)
                    .tint(Theme.Colors.primary)

                Text("بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ")
                    .font(.system(size: settings.arabicFontSize, weight: .regular, design: .serif))
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
            }
            .padding(Theme.Spacing.md)
            .glassCard(radius: Theme.Radius.md, padding: 0)
        }
    }

    private var displaySection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            sectionHeader(title: "Display", icon: "eye")

            VStack(spacing: 0) {
                toggleRow(
                    title: String(localized: "Show Translation", bundle: LanguageManager.bundle),
                    icon: "text.bubble",
                    isOn: Binding(
                        get: { settings.showTranslation },
                        set: { settings.showTranslation = $0 }
                    )
                )

                Rectangle()
                    .fill(Theme.Colors.divider)
                    .frame(height: 0.5)
                    .padding(.horizontal, Theme.Spacing.md)

                toggleRow(
                    title: String(localized: "Tajweed Colors", bundle: LanguageManager.bundle),
                    icon: "paintpalette",
                    isOn: Binding(
                        get: { settings.enableTajweed },
                        set: {
                            settings.enableTajweed = $0
                            onTajweedChanged?()
                        }
                    )
                )
            }
            .glassCard(radius: Theme.Radius.md, padding: 0)
        }
    }

    private var reciterRow: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            sectionHeader(title: "Reciter", icon: "waveform")

            NavigationLink(value: "reciter") {
                HStack {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Theme.Colors.primary)
                        .frame(width: 28)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(currentReciterName)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(Theme.Colors.textPrimary)
                            .lineLimit(1)

                        if !availableReciters.isEmpty {
                            Text("\(availableReciters.count) available")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(Theme.Colors.textTertiary)
                        }
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .glassCard(radius: Theme.Radius.md, padding: 0)
        }
    }

    private var translationRow: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            sectionHeader(title: "Translation", icon: "globe")

            NavigationLink(value: "translation") {
                HStack {
                    Text(currentTranslationLang)
                        .font(.system(size: 18))
                        .frame(width: 28)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(currentTranslationName)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(Theme.Colors.textPrimary)
                            .lineLimit(1)

                        if !availableTranslations.isEmpty {
                            Text("\(availableTranslations.count) available")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(Theme.Colors.textTertiary)
                        }
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .glassCard(radius: Theme.Radius.md, padding: 0)
        }
    }

    private func sectionHeader(title: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.Colors.primary)
            Text(title)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.Colors.textSecondary)
        }
    }

    private func toggleRow(title: String, icon: String, isOn: Binding<Bool>) -> some View {
        HStack {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(Theme.Colors.primary)
                .frame(width: 28)
            Text(title)
                .font(Theme.Typography.callout)
                .foregroundStyle(Theme.Colors.textPrimary)
            Spacer()
            Toggle("", isOn: isOn)
                .tint(Theme.Colors.primary)
                .labelsHidden()
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 10)
    }
}

struct ReciterPickerView: View {
    let availableReciters: [QuranEdition]
    @Bindable var settings: QuranSettingsManager
    var onReciterChanged: (() -> Void)?
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""

    private var filtered: [QuranEdition] {
        if search.isEmpty { return availableReciters }
        let q = search.lowercased()
        return availableReciters.filter {
            $0.englishName.lowercased().contains(q) ||
            $0.name.lowercased().contains(q) ||
            $0.language.lowercased().contains(q)
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                searchField

                Rectangle()
                    .fill(Theme.Colors.divider)
                    .frame(height: 0.5)
                    .padding(.horizontal, Theme.Spacing.md)

                if filtered.isEmpty {
                    Text("No results", bundle: LanguageManager.bundle)
                        .font(Theme.Typography.callout)
                        .foregroundStyle(Theme.Colors.textTertiary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Theme.Spacing.xl)
                } else {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(filtered.enumerated()), id: \.element.id) { idx, reciter in
                            Button {
                                settings.selectedReciter = reciter.identifier
                                onReciterChanged?()
                                dismiss()
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(reciter.englishName)
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundStyle(Theme.Colors.textPrimary)
                                        if reciter.name != reciter.englishName {
                                            Text(reciter.name)
                                                .font(.system(size: 12))
                                                .foregroundStyle(Theme.Colors.textTertiary)
                                                .lineLimit(1)
                                        }
                                    }
                                    Spacer()
                                    if settings.selectedReciter == reciter.identifier {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(Theme.Colors.primary)
                                            .font(.system(size: 18))
                                    }
                                }
                                .padding(.horizontal, Theme.Spacing.md)
                                .padding(.vertical, 10)
                            }

                            if idx < filtered.count - 1 {
                                Rectangle()
                                    .fill(Theme.Colors.divider)
                                    .frame(height: 0.5)
                                    .padding(.horizontal, Theme.Spacing.md)
                            }
                        }
                    }
                }
            }
            .glassCard(radius: Theme.Radius.md, padding: 0)
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.top, Theme.Spacing.sm)
        }
        .background(Theme.Colors.background)
        .navigationTitle(String(localized: "Reciter", bundle: LanguageManager.bundle))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var searchField: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Theme.Colors.textTertiary)

            TextField(String(localized: "Search reciter…", bundle: LanguageManager.bundle), text: $search)
                .font(.system(size: 14))
                .foregroundStyle(Theme.Colors.textPrimary)
                .autocorrectionDisabled()

            if !search.isEmpty {
                Button {
                    search = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
            }
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 10)
    }
}

struct TranslationPickerView: View {
    let availableTranslations: [QuranEdition]
    @Bindable var settings: QuranSettingsManager
    var onTranslationChanged: (() -> Void)?
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var expandedLanguages: Set<String> = []

    private var filtered: [QuranEdition] {
        if search.isEmpty { return availableTranslations }
        let q = search.lowercased()
        return availableTranslations.filter {
            $0.englishName.lowercased().contains(q) ||
            $0.name.lowercased().contains(q) ||
            $0.language.lowercased().contains(q) ||
            QuranSettingsSheet.languageDisplayName($0.language).lowercased().contains(q)
        }
    }

    private var grouped: [(language: String, displayName: String, editions: [QuranEdition])] {
        let dict = Dictionary(grouping: filtered) { $0.language }
        let priority = ["en", "ar", "fr", "tr", "ur", "id", "bn", "de", "es", "ru"]
        return dict
            .map { (language: $0.key, displayName: QuranSettingsSheet.languageDisplayName($0.key), editions: $0.value) }
            .sorted { lhs, rhs in
                let li = priority.firstIndex(of: lhs.language) ?? Int.max
                let ri = priority.firstIndex(of: rhs.language) ?? Int.max
                if li != ri { return li < ri }
                return lhs.displayName < rhs.displayName
            }
    }

    private var selectedLanguage: String? {
        availableTranslations.first { $0.identifier == settings.selectedTranslation }?.language
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                searchField

                Rectangle()
                    .fill(Theme.Colors.divider)
                    .frame(height: 0.5)
                    .padding(.horizontal, Theme.Spacing.md)

                let groups = grouped
                if groups.isEmpty {
                    Text("No results", bundle: LanguageManager.bundle)
                        .font(Theme.Typography.callout)
                        .foregroundStyle(Theme.Colors.textTertiary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Theme.Spacing.xl)
                } else {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(groups.enumerated()), id: \.element.language) { groupIdx, group in
                            let isExpanded = !search.isEmpty || expandedLanguages.contains(group.language) || group.language == selectedLanguage

                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                    if expandedLanguages.contains(group.language) {
                                        expandedLanguages.remove(group.language)
                                    } else {
                                        expandedLanguages.insert(group.language)
                                    }
                                }
                            } label: {
                                HStack(spacing: 8) {
                                    Text(QuranSettingsSheet.languageFlags[group.language] ?? "🌐")
                                        .font(.system(size: 18))

                                    Text(group.displayName)
                                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                                        .foregroundStyle(Theme.Colors.textPrimary)

                                    Spacer()

                                    Text("\(group.editions.count)")
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .foregroundStyle(Theme.Colors.textTertiary)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(
                                            Capsule()
                                                .fill(Theme.Colors.surfaceSecondary)
                                        )

                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(Theme.Colors.textTertiary)
                                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                                }
                                .padding(.horizontal, Theme.Spacing.md)
                                .padding(.vertical, 10)
                                .background(Theme.Colors.surfaceSecondary.opacity(0.3))
                            }

                            if isExpanded {
                                ForEach(Array(group.editions.enumerated()), id: \.element.id) { edIdx, translation in
                                    Button {
                                        settings.selectedTranslation = translation.identifier
                                        onTranslationChanged?()
                                        dismiss()
                                    } label: {
                                        HStack {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(translation.englishName)
                                                    .font(.system(size: 14, weight: .medium))
                                                    .foregroundStyle(Theme.Colors.textPrimary)
                                                if translation.name != translation.englishName {
                                                    Text(translation.name)
                                                        .font(.system(size: 12))
                                                        .foregroundStyle(Theme.Colors.textTertiary)
                                                        .lineLimit(1)
                                                }
                                            }
                                            Spacer()
                                            if settings.selectedTranslation == translation.identifier {
                                                Image(systemName: "checkmark.circle.fill")
                                                    .foregroundStyle(Theme.Colors.primary)
                                                    .font(.system(size: 18))
                                            }
                                        }
                                        .padding(.leading, Theme.Spacing.md + 12)
                                        .padding(.trailing, Theme.Spacing.md)
                                        .padding(.vertical, 10)
                                    }

                                    if edIdx < group.editions.count - 1 {
                                        Rectangle()
                                            .fill(Theme.Colors.divider)
                                            .frame(height: 0.5)
                                            .padding(.leading, Theme.Spacing.md + 28)
                                            .padding(.trailing, Theme.Spacing.md)
                                    }
                                }
                            }

                            if groupIdx < groups.count - 1 {
                                Rectangle()
                                    .fill(Theme.Colors.divider)
                                    .frame(height: 0.5)
                            }
                        }
                    }
                }
            }
            .glassCard(radius: Theme.Radius.md, padding: 0)
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.top, Theme.Spacing.sm)
        }
        .background(Theme.Colors.background)
        .navigationTitle(String(localized: "Translation", bundle: LanguageManager.bundle))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var searchField: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Theme.Colors.textTertiary)

            TextField(String(localized: "Search language or translator…", bundle: LanguageManager.bundle), text: $search)
                .font(.system(size: 14))
                .foregroundStyle(Theme.Colors.textPrimary)
                .autocorrectionDisabled()

            if !search.isEmpty {
                Button {
                    search = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
            }
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 10)
    }
}
