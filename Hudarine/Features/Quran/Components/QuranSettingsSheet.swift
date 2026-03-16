import SwiftUI

struct QuranSettingsSheet: View {
    @Bindable var settings: QuranSettingsManager

    var availableReciters: [QuranEdition]
    var availableTranslations: [QuranEdition]

    var onReciterChanged: (() -> Void)?
    var onTranslationChanged: (() -> Void)?
    var onTajweedChanged: (() -> Void)?

    @State private var reciterSearch = ""
    @State private var translationSearch = ""

    private var filteredReciters: [QuranEdition] {
        if reciterSearch.isEmpty { return availableReciters }
        let query = reciterSearch.lowercased()
        return availableReciters.filter {
            $0.englishName.lowercased().contains(query) ||
            $0.name.lowercased().contains(query) ||
            $0.language.lowercased().contains(query)
        }
    }

    private var filteredTranslations: [QuranEdition] {
        if translationSearch.isEmpty { return availableTranslations }
        let query = translationSearch.lowercased()
        return availableTranslations.filter {
            $0.englishName.lowercased().contains(query) ||
            $0.name.lowercased().contains(query) ||
            $0.language.lowercased().contains(query)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Spacing.lg) {
                    typographySection
                    displaySection
                    audioSection
                    translationSection
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.top, Theme.Spacing.md)
                .padding(.bottom, Theme.Spacing.xxl)
            }
            .background(Theme.Colors.background)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("OK") {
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
                    Text("Arabic Font Size")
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
                    title: "Show Translation",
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
                    title: "Tajweed Colors",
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

    private var audioSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            sectionHeader(title: "Reciter", icon: "waveform")

            if availableReciters.isEmpty {
                HStack {
                    ProgressView().controlSize(.small).tint(Theme.Colors.primary)
                    Text("Loading reciters…")
                        .font(Theme.Typography.callout)
                        .foregroundStyle(Theme.Colors.textSecondary)
                }
                .padding(Theme.Spacing.md)
                .glassCard(radius: Theme.Radius.md, padding: 0)
            } else {
                VStack(spacing: 0) {
                    searchField(text: $reciterSearch, placeholder: "Search reciter…")

                    Rectangle()
                        .fill(Theme.Colors.divider)
                        .frame(height: 0.5)
                        .padding(.horizontal, Theme.Spacing.md)

                    let reciters = filteredReciters
                    if reciters.isEmpty {
                        Text("No results")
                            .font(Theme.Typography.callout)
                            .foregroundStyle(Theme.Colors.textTertiary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, Theme.Spacing.lg)
                    } else {
                        ForEach(Array(reciters.enumerated()), id: \.element.id) { idx, reciter in
                            Button {
                                settings.selectedReciter = reciter.identifier
                                onReciterChanged?()
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(reciter.englishName)
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundStyle(Theme.Colors.textPrimary)
                                        Text(reciter.name)
                                            .font(.system(size: 12))
                                            .foregroundStyle(Theme.Colors.textTertiary)
                                            .lineLimit(1)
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

                            if idx < reciters.count - 1 {
                                Rectangle()
                                    .fill(Theme.Colors.divider)
                                    .frame(height: 0.5)
                                    .padding(.horizontal, Theme.Spacing.md)
                            }
                        }
                    }
                }
                .glassCard(radius: Theme.Radius.md, padding: 0)
            }
        }
    }

    private var translationSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            sectionHeader(title: "Translation", icon: "globe")

            if availableTranslations.isEmpty {
                HStack {
                    ProgressView().controlSize(.small).tint(Theme.Colors.primary)
                    Text("Loading translations…")
                        .font(Theme.Typography.callout)
                        .foregroundStyle(Theme.Colors.textSecondary)
                }
                .padding(Theme.Spacing.md)
                .glassCard(radius: Theme.Radius.md, padding: 0)
            } else {
                VStack(spacing: 0) {
                    searchField(text: $translationSearch, placeholder: "Search translation…")

                    Rectangle()
                        .fill(Theme.Colors.divider)
                        .frame(height: 0.5)
                        .padding(.horizontal, Theme.Spacing.md)

                    let translations = filteredTranslations
                    if translations.isEmpty {
                        Text("No results")
                            .font(Theme.Typography.callout)
                            .foregroundStyle(Theme.Colors.textTertiary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, Theme.Spacing.lg)
                    } else {
                        ForEach(Array(translations.enumerated()), id: \.element.id) { idx, translation in
                            Button {
                                settings.selectedTranslation = translation.identifier
                                onTranslationChanged?()
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(translation.englishName)
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundStyle(Theme.Colors.textPrimary)
                                        Text(translation.language.uppercased())
                                            .font(.system(size: 10, weight: .bold, design: .rounded))
                                            .foregroundStyle(Theme.Colors.textTertiary)
                                    }
                                    Spacer()
                                    if settings.selectedTranslation == translation.identifier {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(Theme.Colors.primary)
                                            .font(.system(size: 18))
                                    }
                                }
                                .padding(.horizontal, Theme.Spacing.md)
                                .padding(.vertical, 10)
                            }

                            if idx < translations.count - 1 {
                                Rectangle()
                                    .fill(Theme.Colors.divider)
                                    .frame(height: 0.5)
                                    .padding(.horizontal, Theme.Spacing.md)
                            }
                        }
                    }
                }
                .glassCard(radius: Theme.Radius.md, padding: 0)
            }
        }
    }

    private func searchField(text: Binding<String>, placeholder: String) -> some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Theme.Colors.textTertiary)

            TextField(placeholder, text: text)
                .font(.system(size: 14))
                .foregroundStyle(Theme.Colors.textPrimary)
                .autocorrectionDisabled()

            if !text.wrappedValue.isEmpty {
                Button {
                    text.wrappedValue = ""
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
