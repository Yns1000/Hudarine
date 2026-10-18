import SwiftUI

struct QuranVerseSearchView: View {
    @State private var service = QuranSearchService.shared
    @State private var searchText = ""
    @State private var results: [QuranSearchEntry] = []
    @State private var searchTask: Task<Void, Never>?
    @State private var surahs: [Surah] = []
    @FocusState private var fieldFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            searchBar

            Group {
                switch service.state {
                case .loading where results.isEmpty:
                    preparingState
                case .failed:
                    failedState
                default:
                    resultsContent
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Theme.Colors.background.ignoresSafeArea())
        .navigationTitle(String(localized: "Search in the Quran", bundle: LanguageManager.bundle))
        .navigationBarTitleDisplayMode(.inline)
        .task {
            surahs = (try? await QuranService.shared.fetchSurahs()) ?? QuranService.shared.cachedSurahs
            await service.prepareIfNeeded()
            runSearch(searchText)
        }
        .onAppear { fieldFocused = true }
    }

    private var searchBar: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.Colors.textTertiary)

            TextField(
                String(localized: "A word, or a reference like 2:255", bundle: LanguageManager.bundle),
                text: $searchText
            )
            .focused($fieldFocused)
            .autocorrectionDisabled()
            .submitLabel(.search)
            .onChange(of: searchText) { _, newValue in debounceSearch(newValue) }

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                    results = []
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.md).fill(Theme.Colors.surface))
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, Theme.Spacing.sm)
    }

    @ViewBuilder
    private var resultsContent: some View {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.count < 2 {
            centeredMessage(icon: "text.magnifyingglass",
                            text: String(localized: "Search the whole Quran by a word or a verse reference.", bundle: LanguageManager.bundle))
        } else if results.isEmpty {
            centeredMessage(icon: "magnifyingglass",
                            text: String(localized: "No verse matches your search", bundle: LanguageManager.bundle))
        } else {
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: Theme.Spacing.sm) {
                    Text("\(results.count) \(String(localized: "results", bundle: LanguageManager.bundle))")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.Colors.textTertiary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    ForEach(results) { entry in
                        resultRow(entry)
                    }
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.bottom, 110)
            }
        }
    }

    private func resultRow(_ entry: QuranSearchEntry) -> some View {
        NavigationLink {
            destination(for: entry)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(surahName(entry.s))
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.Colors.primary)
                    Text("· \(entry.s):\(entry.a)")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.Colors.textTertiary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textTertiary.opacity(0.5))
                }

                Text(snippet(entry.t))
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(Theme.Spacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard(radius: Theme.Radius.md, padding: 0)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func destination(for entry: QuranSearchEntry) -> some View {
        if let surah = surahs.first(where: { $0.number == entry.s }) {
            SurahReaderView(surah: surah, initialAyah: entry.a)
        }
    }

    private var preparingState: some View {
        VStack(spacing: Theme.Spacing.md) {
            ProgressView()
            Text("Preparing the search…", bundle: LanguageManager.bundle)
                .font(Theme.Typography.callout)
                .foregroundStyle(Theme.Colors.textSecondary)
        }
        .padding(.horizontal, Theme.Spacing.xl)
    }

    private var failedState: some View {
        VStack(spacing: Theme.Spacing.md) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 36))
                .foregroundStyle(Theme.Colors.warning)
            Text("Could not load the search index", bundle: LanguageManager.bundle)
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.textPrimary)
            Button(String(localized: "Retry", bundle: LanguageManager.bundle)) {
                Task {
                    await service.prepareIfNeeded()
                    runSearch(searchText)
                }
            }
            .font(Theme.Typography.headline)
            .foregroundStyle(Theme.Colors.primary)
        }
        .padding(.horizontal, Theme.Spacing.xl)
    }

    private func centeredMessage(icon: String, text: String) -> some View {
        VStack(spacing: Theme.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 30))
                .foregroundStyle(Theme.Colors.textTertiary.opacity(0.6))
            Text(text)
                .font(Theme.Typography.callout)
                .foregroundStyle(Theme.Colors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, Theme.Spacing.xl)
    }

    private func debounceSearch(_ query: String) {
        searchTask?.cancel()
        searchTask = Task {
            try? await Task.sleep(nanoseconds: 200_000_000)
            guard !Task.isCancelled else { return }
            runSearch(query)
        }
    }

    private func runSearch(_ query: String) {
        guard service.state == .ready else { results = []; return }
        results = service.results(for: query)
    }

    private func surahName(_ number: Int) -> String {
        surahs.first(where: { $0.number == number })?.localizedTranslation
            ?? surahs.first(where: { $0.number == number })?.englishName
            ?? "\(number)"
    }

    private func snippet(_ text: String) -> String {
        let max = 200
        guard text.count > max else { return text }
        return String(text.prefix(max)) + "…"
    }
}
