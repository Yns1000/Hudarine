import SwiftUI

struct QuranView: View {
    @State private var viewModel = QuranViewModel()
    private let khatamVM = KhatamViewModel.shared
    @State private var showKhatamSetup = false
    @State private var showKhatamEdit = false
    @State private var showOnboarding = false
    @AppStorage("hasSeenQuranOnboarding") private var hasSeenQuranOnboarding = false
    @FocusState private var isSearchFocused: Bool

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Spacing.md) {
                continueReadingHero
                khatamSection
                filterPicker
                searchBar
                surahList
                quranCredit
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.top, Theme.Spacing.sm)
            .padding(.bottom, 100)
        }
        .background(
            LinearGradient(
                colors: [Theme.Colors.primaryLight.opacity(0.08), Theme.Colors.background],
                startPoint: .top,
                endPoint: .center
            )
            .ignoresSafeArea()
        )
        .navigationTitle(String(localized: "Quran", bundle: LanguageManager.bundle))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                NavigationLink {
                    QuranVerseSearchView()
                } label: {
                    Image(systemName: "text.magnifyingglass")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.Colors.primary)
                        .frame(width: 34, height: 34)
                        .background(Theme.Colors.primary.opacity(0.1))
                        .clipShape(Circle())
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showOnboarding = true
                } label: {
                    Image(systemName: "info.circle")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.Colors.primary)
                        .frame(width: 34, height: 34)
                        .background(Theme.Colors.primary.opacity(0.1))
                        .clipShape(Circle())
                }
            }
        }
        .onAppear {
            viewModel.loadSurahs()
            if !hasSeenQuranOnboarding {
                showOnboarding = true
                hasSeenQuranOnboarding = true
            }
        }
        .sheet(isPresented: $showKhatamSetup) {
            KhatamSetupSheet(khatamVM: khatamVM)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showKhatamEdit) {
            KhatamSetupSheet(khatamVM: khatamVM, isEditing: true)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showOnboarding) {
            QuranOnboardingView()
        }
    }

    private var khatamSection: some View {
        KhatamProgressCard(
            khatamVM: khatamVM,
            onStartKhatam: { showKhatamSetup = true },
            onEditKhatam: { showKhatamEdit = true }
        )
    }

    @ViewBuilder
    private var continueReadingHero: some View {
        if let surahNumber = viewModel.lastReadSurahNumber,
           let surahName = viewModel.lastReadSurahName,
           let surah = viewModel.surahs.first(where: { $0.number == surahNumber }) {
            NavigationLink(value: surah) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Image(systemName: "bookmark.fill")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Theme.Colors.accentWarm)
                        Text("Continue Reading", bundle: LanguageManager.bundle)
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.Colors.accentWarm)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Theme.Colors.textTertiary)
                    }

                    Text(surahName)
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.Colors.textPrimary)

                    Text("\(String(localized: "Verse", bundle: LanguageManager.bundle)) \(viewModel.lastReadAyah)")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Theme.Colors.textSecondary)
                }
                .padding(Theme.Spacing.md)
                .background {
                    RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                        .fill(Color(UIColor.secondarySystemGroupedBackground))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [Theme.Colors.accentWarm.opacity(0.4), Theme.Colors.accentWarm.opacity(0.1)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                }
            }
            .buttonStyle(.plain)
        }
    }

    private var filterPicker: some View {
        HStack(spacing: 0) {
            ForEach(QuranViewModel.FilterMode.allCases, id: \.self) { mode in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        viewModel.filterMode = mode
                    }
                } label: {
                    Text(mode.label)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(viewModel.filterMode == mode ? .white : Theme.Colors.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background {
                            if viewModel.filterMode == mode {
                                Capsule()
                                    .fill(Theme.Colors.primary)
                            }
                        }
                }
            }
        }
        .padding(3)
        .background {
            Capsule().fill(Color(UIColor.secondarySystemGroupedBackground))
        }
    }

    private var searchBar: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Theme.Colors.textTertiary)

            TextField(String(localized: "Search Surah...", bundle: LanguageManager.bundle), text: $viewModel.searchText)
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.Colors.textPrimary)
                .autocorrectionDisabled()
                .focused($isSearchFocused)

            if !viewModel.searchText.isEmpty {
                Button {
                    viewModel.searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
            }
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 12)
        .glassCard(radius: Theme.Radius.md, padding: 0)
    }

    @ViewBuilder
    private var surahList: some View {
        if viewModel.isLoading {
            GharLoadingView(String(localized: "Loading Surahs…", bundle: LanguageManager.bundle))
        } else if let error = viewModel.errorMessage {
            VStack(spacing: Theme.Spacing.xl) {
                Spacer().frame(height: 60)
                
                ZStack {
                    Circle()
                        .fill(Theme.Colors.warning.opacity(0.1))
                        .frame(width: 80, height: 80)
                    
                    Image(systemName: "wifi.slash")
                        .font(.system(size: 32, weight: .medium))
                        .foregroundStyle(Theme.Colors.warning)
                }
                
                VStack(spacing: 8) {
                    Text("Content Unavailable", bundle: LanguageManager.bundle)
                        .font(Theme.Typography.title2)
                        .foregroundStyle(Theme.Colors.textPrimary)
                    
                    Text(error)
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.Colors.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }
                
                Button {
                    viewModel.surahs = []
                    viewModel.loadSurahs()
                } label: {
                    Text("Try Again", bundle: LanguageManager.bundle)
                        .font(Theme.Typography.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Theme.Colors.primary)
                        .clipShape(Capsule())
                        .shadow(color: Theme.Colors.primary.opacity(0.3), radius: 8, y: 4)
                }
                .padding(.horizontal, 48)
                .padding(.top, Theme.Spacing.sm)
            }
        } else {
            LazyVStack(spacing: Theme.Spacing.sm) {
                ForEach(viewModel.filteredSurahs) { surah in
                    NavigationLink(value: surah) {
                        SurahCard(
                            surah: surah,
                            isFavorite: viewModel.isFavorite(surahNumber: surah.number),
                            onToggleFavorite: {
                                viewModel.toggleFavorite(surahNumber: surah.number)
                            }
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var quranCredit: some View {
        HStack(spacing: 4) {
            Image(systemName: "heart.fill")
                .font(.system(size: 8))
                .foregroundStyle(Theme.Colors.textTertiary.opacity(0.5))

            Text("Quran data powered by", bundle: LanguageManager.bundle)
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.Colors.textTertiary.opacity(0.5))

            Link("AlQuran Cloud", destination: URL(string: "https://alquran.cloud")!)
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.Colors.primary.opacity(0.6))
        }
        .padding(.top, Theme.Spacing.sm)
    }
}

#Preview {
    NavigationStack {
        QuranView()
    }
}
