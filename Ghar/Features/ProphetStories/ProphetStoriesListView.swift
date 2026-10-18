import SwiftUI

struct ProphetStoriesListView: View {
    private let stories = ProphetStoriesStore.loadAll()
    @State private var progressTick = false

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.sm) {
                sourcesFooter
                    .padding(.bottom, Theme.Spacing.sm)

                ForEach(stories) { story in
                    NavigationLink {
                        ProphetStoryReaderView(story: story)
                    } label: {
                        storyRow(story)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.top, Theme.Spacing.md)
            .padding(.bottom, 110)
        }
        .background(Theme.Colors.background)
        .navigationTitle(Text("Prophet Stories", bundle: LanguageManager.bundle))
        .navigationBarTitleDisplayMode(.large)
        .onAppear { progressTick.toggle() }
    }

    private var sourcesFooter: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack(spacing: 6) {
                Image(systemName: "book.closed")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.Colors.textSecondary)
                Text("To go further", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.textPrimary)
            }

            Text("These stories are not exhaustive: they gather Quranic passages and authentic hadiths, chapter by chapter. To read the complete accounts, see the reference book Qisas al-Anbiya (Stories of the Prophets) by Ibn Kathir, available in French, and these resources:", bundle: LanguageManager.bundle)
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if let url = URL(string: "https://myislam.org/prophet-stories/") {
                Link(destination: url) {
                    sourceLink(String(localized: "Prophet stories on MyIslam (in English)", bundle: LanguageManager.bundle))
                }
            }
            if let url = URL(string: "https://quran.com/1:1/tafsirs/en-tafisr-ibn-kathir") {
                Link(destination: url) {
                    sourceLink(String(localized: "Quran and tafsir Ibn Kathir on Quran.com", bundle: LanguageManager.bundle))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.lg)
                .fill(Theme.Colors.surface)
        )
    }

    private func sourceLink(_ title: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "arrow.up.right.square")
                .font(.system(size: 12))
            Text(title)
                .font(Theme.Typography.caption)
                .fontWeight(.medium)
        }
        .foregroundStyle(Theme.Colors.primary)
    }

    private func storyRow(_ story: ProphetStory) -> some View {
        let furthest = ProphetStoryProgress.furthestChapter(story.id)
        let started = furthest > 0 || ProphetStoryProgress.isPinned(story.id)
        let fraction = Double(furthest + 1) / Double(max(1, story.chapters.count))

        return HStack(spacing: Theme.Spacing.md) {
            Text(story.arabicName)
                .font(.system(size: 24, weight: .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.45)
                .foregroundStyle(Theme.Colors.primary)
                .frame(width: 74, alignment: .center)
                .padding(.horizontal, 6)
                .padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: Theme.Radius.md)
                        .fill(Theme.Colors.primary.opacity(0.08))
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(story.name)
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                if started {
                    Text(String(format: String(localized: "Chapter %lld of %lld", bundle: LanguageManager.bundle), furthest + 1, story.chapters.count))
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.textSecondary)

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Theme.Colors.primary.opacity(0.12))
                            Capsule()
                                .fill(Theme.Colors.primary)
                                .frame(width: geo.size.width * fraction)
                        }
                    }
                    .frame(height: 4)
                } else {
                    Text("\(story.verseCount) verses", bundle: LanguageManager.bundle)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.textSecondary)
                }
            }

            Spacer()

            Image(systemName: started ? "bookmark.fill" : "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(started ? Theme.Colors.accentWarm : Theme.Colors.textSecondary.opacity(0.5))
        }
        .padding(Theme.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.lg)
                .fill(Theme.Colors.surface)
        )
        .id(progressTick)
    }
}
