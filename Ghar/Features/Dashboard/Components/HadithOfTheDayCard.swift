import SwiftUI

struct HadithOfTheDayCard: View {
    let arabic: String
    let translation: String
    let source: String
    var credit: String? = nil
    var showsChevron: Bool = false

    private func shareAsImage() {
        let card = AyahShareCard(
            arabic: arabic,
            translation: translation,
            reference: source
        )
        guard let image = ImageRendererService.render(card) else { return }
        ImageRendererService.shareBranded(image: image)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "quote.opening")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Theme.Colors.secondary)

                    Text("Hadith of the day", bundle: LanguageManager.bundle)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.Colors.textSecondary)
                }

                Spacer()

                Button {
                    shareAsImage()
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

            Text(arabic)
                .font(.system(size: 19, weight: .medium))
                .foregroundStyle(Theme.Colors.textPrimary)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .environment(\.layoutDirection, .rightToLeft)
                .lineSpacing(7)
                .lineLimit(3)

            Text(translation)
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(Theme.Colors.textSecondary)
                .lineSpacing(3)
                .lineLimit(3)

            HStack {
                Text(source)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Theme.Colors.secondary.opacity(0.1))
                    .clipShape(Capsule())

                if let credit {
                    Text(credit)
                        .font(.system(size: 9, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.Colors.textTertiary.opacity(0.6))
                }

                Spacer()

                if showsChevron {
                    HStack(spacing: 3) {
                        Text("Read", bundle: LanguageManager.bundle)
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundStyle(Theme.Colors.primary)
                }
            }
        }
        .padding(Theme.Spacing.md)
        .glassCard(radius: Theme.Radius.lg, padding: 0)
    }
}
