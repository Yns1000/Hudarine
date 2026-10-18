import SwiftUI

struct HadithLibraryView: View {
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Spacing.sm) {
                ForEach(HadithCollection.all) { collection in
                    NavigationLink {
                        HadithSectionsView(collection: collection)
                    } label: {
                        collectionRow(collection)
                    }
                    .buttonStyle(.plain)
                }

                creditsFooter
                    .padding(.top, Theme.Spacing.md)
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.top, Theme.Spacing.sm)
            .padding(.bottom, 110)
        }
        .background(Theme.Colors.background.ignoresSafeArea())
        .navigationTitle(String(localized: "Hadiths", bundle: LanguageManager.bundle))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    HadithGlobalSearchView()
                } label: {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.Colors.primary)
                }
            }
        }
    }

    private func collectionRow(_ collection: HadithCollection) -> some View {
        HStack(spacing: Theme.Spacing.md) {
            ZStack {
                Circle()
                    .fill(Theme.Colors.primary.opacity(0.1))
                    .frame(width: 46, height: 46)

                Image(systemName: collection.icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Theme.Colors.primary)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(collection.localizedName)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text(collection.arabicTitle)
                    .font(.system(size: 13, weight: .medium, design: .serif))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.Colors.textTertiary)
        }
        .padding(Theme.Spacing.md)
        .glassCard(radius: Theme.Radius.md, padding: 0)
    }

    private var creditsFooter: some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 8))
                    .foregroundStyle(Theme.Colors.textTertiary.opacity(0.5))

                Text("Hadiths via", bundle: LanguageManager.bundle)
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary.opacity(0.5))

                Link("hadith-api", destination: URL(string: "https://github.com/fawazahmed0/hadith-api")!)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.primary.opacity(0.6))
            }

            Text("Arabic text via sunnah.com · French translation via forhuman.free.fr", bundle: LanguageManager.bundle)
                .font(.system(size: 9, weight: .regular, design: .rounded))
                .foregroundStyle(Theme.Colors.textTertiary.opacity(0.4))
                .multilineTextAlignment(.center)
        }
    }
}

struct HadithSectionsView: View {
    let collection: HadithCollection

    @State private var sections: [HadithSectionInfo] = []
    @State private var isLoading = true
    @State private var loadFailed = false

    var body: some View {
        Group {
            if isLoading {
                GharLoadingView(String(localized: "Loading chapters…", bundle: LanguageManager.bundle))
            } else if loadFailed {
                errorState
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: Theme.Spacing.sm) {
                        ForEach(sections) { section in
                            NavigationLink {
                                HadithReaderView(collection: collection, section: section)
                            } label: {
                                sectionRow(section)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.top, Theme.Spacing.sm)
                    .padding(.bottom, 110)
                }
            }
        }
        .background(Theme.Colors.background.ignoresSafeArea())
        .navigationTitle(collection.localizedName)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await load()
        }
    }

    private func load() async {
        isLoading = true
        loadFailed = false
        do {
            sections = try await HadithLibraryService.shared.sections(for: collection)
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
            Text("Could not load chapters", bundle: LanguageManager.bundle)
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.textPrimary)
            Button(String(localized: "Retry", bundle: LanguageManager.bundle)) {
                Task { await load() }
            }
            .font(Theme.Typography.headline)
            .foregroundStyle(Theme.Colors.primary)
            Spacer()
        }
    }

    private func sectionRow(_ section: HadithSectionInfo) -> some View {
        let downloaded = HadithLibraryService.shared.isSectionDownloaded(collection: collection, section: section.number)

        return HStack(spacing: Theme.Spacing.md) {
            Text("\(section.number)")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.Colors.primary)
                .frame(width: 34, height: 34)
                .background(Theme.Colors.primary.opacity(0.08))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(section.name)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                if section.count > 0 {
                    Text("\(section.count) \(String(localized: "hadiths", bundle: LanguageManager.bundle))")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
            }

            Spacer()

            if downloaded {
                Image(systemName: "arrow.down.circle.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.Colors.success.opacity(0.7))
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.Colors.textTertiary)
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 10)
        .glassCard(radius: Theme.Radius.md, padding: 0)
    }
}
