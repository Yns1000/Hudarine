import SwiftUI

struct HadithGlobalSearchView: View {
    @State private var service = HadithSearchService.shared
    @State private var searchText = ""
    @State private var results: [HadithSearchEntry] = []
    @State private var searchTask: Task<Void, Never>?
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
        .navigationTitle(String(localized: "Search hadiths", bundle: LanguageManager.bundle))
        .navigationBarTitleDisplayMode(.inline)
        .task {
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
                String(localized: "A word, a topic, a number…", bundle: LanguageManager.bundle),
                text: $searchText
            )
            .focused($fieldFocused)
            .autocorrectionDisabled()
            .submitLabel(.search)
            .onChange(of: searchText) { _, newValue in
                debounceSearch(newValue)
            }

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
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.md)
                .fill(Theme.Colors.surface)
        )
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.top, Theme.Spacing.sm)
        .padding(.bottom, Theme.Spacing.sm)
    }

    @ViewBuilder
    private var resultsContent: some View {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.count < 2 {
            hintState
        } else if results.isEmpty {
            noResultsState
        } else {
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: Theme.Spacing.sm) {
                    resultsCountLabel
                    ForEach(Array(results.enumerated()), id: \.offset) { _, entry in
                        resultRow(entry)
                    }
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.bottom, 110)
            }
        }
    }

    private var resultsCountLabel: some View {
        Text("\(results.count) \(String(localized: "results", bundle: LanguageManager.bundle))")
            .font(.system(size: 11, weight: .semibold, design: .rounded))
            .foregroundStyle(Theme.Colors.textTertiary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 2)
    }

    private func resultRow(_ entry: HadithSearchEntry) -> some View {
        NavigationLink {
            destination(for: entry)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(collectionName(entry.c))
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.Colors.primary)
                    Text("· \(entry.displayNumber)")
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
    private func destination(for entry: HadithSearchEntry) -> some View {
        if let collection = HadithCollection.all.first(where: { $0.id == entry.c }) {
            HadithReaderView(
                collection: collection,
                section: HadithSectionInfo(number: entry.s, name: collection.localizedName, firstNumber: 0, lastNumber: 0),
                scrollTarget: entry.n
            )
        }
    }

    private var hintState: some View {
        centeredMessage(icon: "text.magnifyingglass",
                        text: String(localized: "Search across every collection at once, in Arabic or in translation.", bundle: LanguageManager.bundle))
    }

    private var noResultsState: some View {
        centeredMessage(icon: "magnifyingglass",
                        text: String(localized: "No hadith matches your search", bundle: LanguageManager.bundle))
    }

    private var preparingState: some View {
        VStack(spacing: Theme.Spacing.md) {
            ProgressView()
            Text("Preparing the search index…", bundle: LanguageManager.bundle)
                .font(Theme.Typography.callout)
                .foregroundStyle(Theme.Colors.textSecondary)
            Text("Downloaded once, then instant and offline.", bundle: LanguageManager.bundle)
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.textTertiary)
                .multilineTextAlignment(.center)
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

    // MARK: - Recherche

    private func debounceSearch(_ query: String) {
        searchTask?.cancel()
        searchTask = Task {
            try? await Task.sleep(nanoseconds: 220_000_000)
            guard !Task.isCancelled else { return }
            runSearch(query)
        }
    }

    private func runSearch(_ query: String) {
        guard service.state == .ready else { results = []; return }
        let found = service.results(for: query)
        results = found
    }

    private func collectionName(_ id: String) -> String {
        HadithCollection.all.first(where: { $0.id == id })?.localizedName ?? id
    }

    // Extrait centré autour du texte, tronqué proprement.
    private func snippet(_ text: String) -> String {
        let max = 180
        guard text.count > max else { return text }
        return String(text.prefix(max)) + "…"
    }
}
