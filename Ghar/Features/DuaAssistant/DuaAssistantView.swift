import SwiftUI

struct DuaLibraryView: View {
    @State private var searchText = ""
    @State private var favorites: [UmmahDua] = UmmahAPIService.shared.favoriteDuas()
    @State private var categories: [UmmahDuaCategory] = []
    @State private var searchResults: [UmmahDua] = []
    @State private var isLoadingCategories = true
    @State private var isSearching = false
    @State private var loadFailed = false
    @State private var showOnboarding = false
    @AppStorage("hasSeenDuaOnboarding") private var hasSeenDuaOnboarding = false

    private var isSearchActive: Bool {
        !searchText.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Spacing.lg) {
                searchBar

                if isSearchActive {
                    searchSection
                } else {
                    adhkarHeader

                    if !favorites.isEmpty {
                        favoritesSection
                    }

                    categoriesSection

                    creditsFooter
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.top, Theme.Spacing.sm)
            .padding(.bottom, 110)
        }
        .background(Theme.Colors.background.ignoresSafeArea())
        .navigationTitle(String(localized: "Duas", bundle: LanguageManager.bundle))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showOnboarding = true
                } label: {
                    Image(systemName: "info.circle")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.Colors.primary)
                }
            }
        }
        .sheet(isPresented: $showOnboarding) {
            DuaOnboardingView()
        }
        .task {
            await loadCategories()
        }
        .onAppear {
            favorites = UmmahAPIService.shared.favoriteDuas()
            if !hasSeenDuaOnboarding {
                showOnboarding = true
                hasSeenDuaOnboarding = true
            }
        }
    }

    private func loadCategories() async {
        isLoadingCategories = true
        loadFailed = false
        do {
            categories = try await UmmahAPIService.shared.categories()
            isLoadingCategories = false
        } catch {
            isLoadingCategories = false
            loadFailed = true
        }
    }

    private func runSearch() {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return }
        isSearching = true
        Task { @MainActor in
            searchResults = (try? await UmmahAPIService.shared.search(query)) ?? []
            isSearching = false
        }
    }

    private var searchBar: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Theme.Colors.textTertiary)

            TextField(String(localized: "Search duas…", bundle: LanguageManager.bundle), text: $searchText)
                .textFieldStyle(.plain)
                .font(Theme.Typography.body)
                .onSubmit { runSearch() }

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                    searchResults = []
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .fill(Theme.Colors.surfaceSecondary)
        )
    }

    private var adhkarHeader: some View {
        HStack(spacing: 12) {
            NavigationLink {
                AdhkarView(timing: .morning)
            } label: {
                adhkarCard(
                    icon: "sun.and.horizon.fill",
                    title: String(localized: "Morning Adhkar", bundle: LanguageManager.bundle),
                    colors: [Theme.Colors.accentWarm, Theme.Colors.secondary]
                )
            }
            .buttonStyle(.plain)

            NavigationLink {
                AdhkarView(timing: .evening)
            } label: {
                adhkarCard(
                    icon: "moon.haze.fill",
                    title: String(localized: "Evening Adhkar", bundle: LanguageManager.bundle),
                    colors: [Theme.Colors.primary, Theme.Colors.primaryDark]
                )
            }
            .buttonStyle(.plain)
        }
    }

    private func adhkarCard(icon: String, title: String, colors: [Color]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(.white)
                .frame(height: 26)

            Text(title)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(Theme.Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 88)
        .background(
            LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        .shadow(color: colors[0].opacity(0.25), radius: 10, x: 0, y: 5)
    }

    private var favoritesSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack(spacing: 6) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.Colors.error)
                Text("Favorites", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.title2)
                    .foregroundStyle(Theme.Colors.textPrimary)
            }

            VStack(spacing: Theme.Spacing.sm) {
                ForEach(favorites) { dua in
                    DuaCardView(dua: dua) {
                        favorites = UmmahAPIService.shared.favoriteDuas()
                    }
                }
            }
        }
    }

    private var categoriesSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Categories", bundle: LanguageManager.bundle)
                .font(Theme.Typography.title2)
                .foregroundStyle(Theme.Colors.textPrimary)

            if isLoadingCategories {
                GharLoadingView(String(localized: "Loading duas…", bundle: LanguageManager.bundle))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Theme.Spacing.xl)
            } else if loadFailed {
                VStack(spacing: Theme.Spacing.sm) {
                    Image(systemName: "wifi.exclamationmark")
                        .font(.system(size: 32))
                        .foregroundStyle(Theme.Colors.warning)
                    Text("Could not load duas", bundle: LanguageManager.bundle)
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.textPrimary)
                    Button(String(localized: "Retry", bundle: LanguageManager.bundle)) {
                        Task { await loadCategories() }
                    }
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.primary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, Theme.Spacing.lg)
            } else {
                VStack(spacing: Theme.Spacing.sm) {
                    ForEach(categories) { category in
                        NavigationLink {
                            DuaCategoryDetailView(category: category) {
                                favorites = UmmahAPIService.shared.favoriteDuas()
                            }
                        } label: {
                            categoryRow(category)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func categoryRow(_ category: UmmahDuaCategory) -> some View {
        HStack(spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(category.name)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .lineLimit(1)

                Text(category.description)
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary)
                    .lineLimit(1)
            }

            Spacer()

            Text("\(category.count)")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.Colors.primary)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Theme.Colors.primary.opacity(0.08))
                .clipShape(Capsule())

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.Colors.textTertiary)
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 12)
        .glassCard(radius: Theme.Radius.md, padding: 0)
    }

    private var searchSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            if isSearching {
                GharLoadingView(String(localized: "Searching…", bundle: LanguageManager.bundle))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Theme.Spacing.xl)
            } else if searchResults.isEmpty {
                VStack(spacing: Theme.Spacing.md) {
                    Spacer().frame(height: 40)
                    Image(systemName: "text.magnifyingglass")
                        .font(.system(size: 36))
                        .foregroundStyle(Theme.Colors.textTertiary)
                    Text("Press return to search", bundle: LanguageManager.bundle)
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.textSecondary)
                }
                .frame(maxWidth: .infinity)
            } else {
                ForEach(searchResults) { dua in
                    DuaCardView(dua: dua) {
                        favorites = UmmahAPIService.shared.favoriteDuas()
                    }
                }
            }
        }
    }

    private var creditsFooter: some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 8))
                    .foregroundStyle(Theme.Colors.textTertiary.opacity(0.5))

                Text("Duas via", bundle: LanguageManager.bundle)
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary.opacity(0.5))

                Link("UmmahAPI", destination: URL(string: "https://ummahapi.com")!)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.primary.opacity(0.6))
            }

            Text("Translations in English, French coming soon", bundle: LanguageManager.bundle)
                .font(.system(size: 9, weight: .regular, design: .rounded))
                .foregroundStyle(Theme.Colors.textTertiary.opacity(0.4))
        }
        .padding(.top, Theme.Spacing.sm)
    }
}

struct DuaCategoryDetailView: View {
    let category: UmmahDuaCategory
    var onFavoritesChanged: () -> Void = {}

    @State private var duas: [UmmahDua] = []
    @State private var isLoading = true
    @State private var loadFailed = false

    var body: some View {
        Group {
            if isLoading {
                GharLoadingView(String(localized: "Loading duas…", bundle: LanguageManager.bundle))
            } else if loadFailed {
                VStack(spacing: Theme.Spacing.md) {
                    Spacer()
                    Image(systemName: "wifi.exclamationmark")
                        .font(.system(size: 40))
                        .foregroundStyle(Theme.Colors.warning)
                    Text("Could not load duas", bundle: LanguageManager.bundle)
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.textPrimary)
                    Button(String(localized: "Retry", bundle: LanguageManager.bundle)) {
                        Task { await load() }
                    }
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.primary)
                    Spacer()
                }
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: Theme.Spacing.sm) {
                        ForEach(duas) { dua in
                            DuaCardView(dua: dua, onFavoritesChanged: onFavoritesChanged)
                        }
                    }
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.top, Theme.Spacing.sm)
                    .padding(.bottom, 110)
                }
            }
        }
        .background(Theme.Colors.background.ignoresSafeArea())
        .navigationTitle(category.name)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await load()
        }
    }

    private func load() async {
        isLoading = true
        loadFailed = false
        do {
            duas = try await UmmahAPIService.shared.duas(category: category.id)
            isLoading = false
        } catch {
            isLoading = false
            loadFailed = true
        }
    }
}

struct DuaCardView: View {
    let dua: UmmahDua
    var onFavoritesChanged: () -> Void = {}

    @State private var showTransliteration = false
    @State private var isFavorite = false

    private var shareText: String {
        "\(dua.arabic)\n\n\(dua.translation)\n\n, \(dua.source)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack {
                Text(dua.title)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Spacer()

                if let repeatCount = dua.repeatCount, repeatCount > 1 {
                    Text("×\(repeatCount)")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.Colors.accentWarm)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Theme.Colors.accentWarm.opacity(0.12))
                        .clipShape(Capsule())
                }

                Button {
                    UmmahAPIService.shared.toggleFavorite(dua)
                    isFavorite = UmmahAPIService.shared.isFavorite(dua)
                    onFavoritesChanged()
                } label: {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(isFavorite ? Theme.Colors.error : Theme.Colors.textTertiary)
                }
                .buttonStyle(.plain)
            }

            Text(dua.arabic)
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(Theme.Colors.textPrimary)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .environment(\.layoutDirection, .rightToLeft)
                .lineSpacing(8)

            if showTransliteration {
                Text(dua.transliteration)
                    .font(.system(size: 13, weight: .regular, design: .serif))
                    .italic()
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .transition(.opacity)
            }

            AutoTranslatedText(original: dua.translation,
                               font: .system(size: 14, weight: .regular),
                               color: Theme.Colors.textSecondary)

            HStack {
                Text(dua.source)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.primary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Theme.Colors.primary.opacity(0.08))
                    .clipShape(Capsule())
                    .lineLimit(1)

                Spacer()

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showTransliteration.toggle()
                    }
                } label: {
                    Image(systemName: "character.phonetic")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(showTransliteration ? Theme.Colors.primary : Theme.Colors.textTertiary)
                        .frame(width: 30, height: 30)
                        .background(showTransliteration ? Theme.Colors.primary.opacity(0.1) : Theme.Colors.surfaceSecondary)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)

                ShareLink(item: shareText) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textTertiary)
                        .frame(width: 30, height: 30)
                        .background(Theme.Colors.surfaceSecondary)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(Theme.Spacing.md)
        .glassCard(radius: Theme.Radius.lg, padding: 0)
        .onAppear {
            isFavorite = UmmahAPIService.shared.isFavorite(dua)
        }
    }
}

#Preview {
    NavigationStack {
        DuaLibraryView()
    }
}
