import SwiftUI

struct GuidesListView: View {
    private let guides = PracticalGuidesStore.loadAll()

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.sm) {
                ForEach(guides) { guide in
                    NavigationLink {
                        GuidePlayerView(guide: guide)
                    } label: {
                        guideRow(guide)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.top, Theme.Spacing.md)
            .padding(.bottom, 110)
        }
        .background(Theme.Colors.background)
        .navigationTitle(Text("Guides", bundle: LanguageManager.bundle))
        .navigationBarTitleDisplayMode(.large)
    }

    private func guideRow(_ guide: PracticalGuide) -> some View {
        HStack(spacing: Theme.Spacing.md) {
            Group {
                if guide.systemIcon {
                    Image(systemName: guide.icon)
                        .font(.system(size: 22, weight: .medium))
                } else {
                    Image(guide.icon)
                        .resizable()
                        .renderingMode(.template)
                        .scaledToFit()
                        .frame(width: 26, height: 26)
                }
            }
            .foregroundStyle(Theme.Colors.primary)
            .frame(width: 54, height: 54)
            .background(Circle().fill(Theme.Colors.primary.opacity(0.08)))

            VStack(alignment: .leading, spacing: 3) {
                Text(guide.name.value)
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.textPrimary)

                HStack(spacing: 6) {
                    Text(guide.arabicName)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Theme.Colors.textSecondary)
                    Text("·")
                        .foregroundStyle(Theme.Colors.textSecondary.opacity(0.5))
                    Text(String(format: String(localized: "%lld steps", bundle: LanguageManager.bundle), guide.steps.count))
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.textSecondary)
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.Colors.textSecondary.opacity(0.5))
        }
        .padding(Theme.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.lg)
                .fill(Theme.Colors.surface)
        )
    }
}
