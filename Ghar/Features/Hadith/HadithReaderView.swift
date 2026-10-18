import SwiftUI

struct HadithReaderView: View {
    let collection: HadithCollection
    let section: HadithSectionInfo
    var scrollTarget: Double? = nil

    @State private var hadiths: [LibraryHadith] = []
    @State private var isLoading = true
    @State private var loadFailed = false
    @State private var searchText = ""
    @AppStorage("hadithShowTranslationOnly") private var showTranslationOnly = false

    private var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespaces).isEmpty
    }

    // Filtre local sur texte arabe (tashkîl-insensible), traduction ou numéro.
    private var filteredHadiths: [LibraryHadith] {
        guard isSearching else { return hadiths }
        let raw = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let needle = HadithSearchService.normalize(raw)
        return hadiths.filter { hadith in
            HadithSearchService.normalize(hadith.translationText).contains(needle)
                || HadithSearchService.normalize(hadith.arabicText).contains(needle)
                || hadith.displayNumber.contains(raw)
        }
    }

    var body: some View {
        Group {
            if isLoading {
                GharLoadingView(String(localized: "Loading hadiths…", bundle: LanguageManager.bundle))
            } else if loadFailed {
                errorState
            } else {
                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: Theme.Spacing.md, pinnedViews: [.sectionHeaders]) {
                            Section {
                                if filteredHadiths.isEmpty {
                                    noResultsState
                                } else {
                                    ForEach(filteredHadiths) { hadith in
                                        hadithCard(hadith)
                                            .id(hadith.number)
                                    }
                                }
                            } header: {
                                searchBar
                            }
                        }
                        .padding(.horizontal, Theme.Spacing.md)
                        .padding(.top, Theme.Spacing.sm)
                        .padding(.bottom, 110)
                    }
                    .onAppear {
                        // Le scroll auto vers un hadith précis ne s'applique pas en recherche.
                        if let target = scrollTarget, !isSearching {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                withAnimation(.easeInOut(duration: 0.4)) {
                                    proxy.scrollTo(target, anchor: .top)
                                }
                            }
                        }
                    }
                }
            }
        }
        .background(Theme.Colors.background.ignoresSafeArea())
        .navigationTitle(section.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showTranslationOnly.toggle()
                    }
                } label: {
                    Image(systemName: showTranslationOnly ? "character.book.closed" : "character.book.closed.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.Colors.primary)
                }
            }
        }
        .task {
            await load()
        }
    }

    private func load() async {
        isLoading = true
        loadFailed = false
        do {
            hadiths = try await HadithLibraryService.shared.hadiths(
                collection: collection,
                section: section.number
            )
            isLoading = false
        } catch {
            isLoading = false
            loadFailed = true
        }
    }

    private var errorState: some View {
        VStack(spacing: Theme.Spacing.md) {
            Spacer()
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 40))
                .foregroundStyle(Theme.Colors.warning)
            Text("Could not load hadiths", bundle: LanguageManager.bundle)
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.textPrimary)
            Text("Check your connection. Downloaded chapters stay available offline.", bundle: LanguageManager.bundle)
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.textTertiary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Theme.Spacing.xl)
            Button(String(localized: "Retry", bundle: LanguageManager.bundle)) {
                Task { await load() }
            }
            .font(Theme.Typography.headline)
            .foregroundStyle(Theme.Colors.primary)
            Spacer()
        }
    }

    private var searchBar: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Theme.Colors.textTertiary)

            TextField(String(localized: "Search in this book", bundle: LanguageManager.bundle), text: $searchText)
                .font(Theme.Typography.callout)
                .foregroundStyle(Theme.Colors.textPrimary)
                .autocorrectionDisabled()
                .submitLabel(.search)

            if isSearching {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 10)
        .glassCard(radius: Theme.Radius.md, padding: 0)
        .padding(.bottom, Theme.Spacing.sm)
        .background(Theme.Colors.background)
    }

    private var noResultsState: some View {
        VStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "text.magnifyingglass")
                .font(.system(size: 30))
                .foregroundStyle(Theme.Colors.textTertiary.opacity(0.6))
            Text("No hadith matches your search", bundle: LanguageManager.bundle)
                .font(Theme.Typography.callout)
                .foregroundStyle(Theme.Colors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, Theme.Spacing.xxl)
    }

    private func gradeColor(_ grade: String) -> Color {
        let lowered = grade.lowercased()
        if lowered.contains("sahih") || lowered.contains("صحيح") {
            return Theme.Colors.success
        }
        if lowered.contains("hasan") || lowered.contains("حسن") {
            return Theme.Colors.secondary
        }
        if lowered.contains("da") || lowered.contains("ضعيف") {
            return Theme.Colors.warning
        }
        return Theme.Colors.textTertiary
    }

    private func shareHadith(_ hadith: LibraryHadith) {
        let card = AyahShareCard(
            arabic: hadith.arabicText,
            translation: hadith.translationText,
            reference: "\(collection.localizedName) · \(hadith.displayNumber)"
        )
        guard let image = ImageRendererService.render(card) else { return }
        ImageRendererService.shareBranded(image: image)
    }

    private func hadithCard(_ hadith: LibraryHadith) -> some View {
        return VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack {
                Text("\(collection.localizedName) · \(hadith.displayNumber)")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.primary)

                Spacer()

                if let grade = hadith.grades.first {
                    Text(grade)
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(gradeColor(grade))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(gradeColor(grade).opacity(0.1))
                        .clipShape(Capsule())
                        .lineLimit(1)
                }

                Button {
                    shareHadith(hadith)
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textTertiary)
                        .frame(width: 28, height: 28)
                        .background(Theme.Colors.surfaceSecondary)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }

            if !showTranslationOnly {
                Text(hadith.arabicText)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .environment(\.layoutDirection, .rightToLeft)
                    .lineSpacing(8)
            }

            Text(hadith.translationText)
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(showTranslationOnly ? Theme.Colors.textPrimary : Theme.Colors.textSecondary)
                .lineSpacing(4)
        }
        .padding(Theme.Spacing.md)
        .glassCard(radius: Theme.Radius.lg, padding: 0)
    }
}
