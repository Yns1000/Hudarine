import SwiftUI

struct SurahCard: View {
    let surah: Surah
    var isFavorite: Bool = false
    var onToggleFavorite: (() -> Void)?

    var body: some View {
        HStack(spacing: 12) {
            surahNumberBadge

            VStack(alignment: .leading, spacing: 4) {
                Text(surah.englishName)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .lineLimit(1)

                Text(surah.localizedTranslation)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    revelationPill
                    Text("\(surah.numberOfAyahs) ayahs")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.Colors.textTertiary)
                        .lineLimit(1)
                }
                .fixedSize(horizontal: true, vertical: false)
            }
            .layoutPriority(1)

            Spacer(minLength: 4)

            Text(surah.name)
                .font(.system(size: 20, weight: .regular, design: .serif))
                .foregroundStyle(Theme.Colors.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            if let action = onToggleFavorite {
                Button {
                    action()
                } label: {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .font(.system(size: 16))
                        .foregroundStyle(isFavorite ? Theme.Colors.error : Theme.Colors.textTertiary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 14)
        .glassCard(radius: Theme.Radius.md, padding: 0)
    }

    private var surahNumberBadge: some View {
        ZStack {
            Diamond()
                .fill(
                    LinearGradient(
                        colors: [Theme.Colors.primary.opacity(0.15), Theme.Colors.primaryLight.opacity(0.08)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 38, height: 38)

            Diamond()
                .strokeBorder(
                    Theme.Colors.primary.opacity(0.3),
                    lineWidth: 0.8
                )
                .frame(width: 38, height: 38)

            Text("\(surah.number)")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.Colors.primary)
        }
        .frame(width: 42, height: 42)
    }

    private var revelationPill: some View {
        let isMeccan = surah.revelationType == "Meccan"
        let color = isMeccan ? Theme.Colors.accentWarm : Theme.Colors.primary
        let icon = isMeccan ? "Kaaba-02" : "mosque-02"
        let label = String(localized: isMeccan ? "Meccan" : "Medinan", bundle: LanguageManager.bundle)

        return HStack(spacing: 3) {
            Image(icon)
                .renderingMode(.template)
                .resizable()
                .interpolation(.high)
                .antialiased(true)
                .scaledToFit()
                .frame(width: 16, height: 16)
            Text(label)
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .lineLimit(1)
        }
        .foregroundStyle(color)
        .fixedSize()
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(Color(UIColor.tertiarySystemGroupedBackground))
        .overlay(
            Capsule()
                .strokeBorder(color.opacity(0.25), lineWidth: 0.5)
        )
        .clipShape(Capsule())
    }
}

struct Diamond: InsettableShape {
    var insetAmount: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let insetRect = rect.insetBy(dx: insetAmount, dy: insetAmount)
        var path = Path()
        let center = CGPoint(x: insetRect.midX, y: insetRect.midY)
        let halfWidth = insetRect.width / 2
        let halfHeight = insetRect.height / 2
        path.move(to: CGPoint(x: center.x, y: center.y - halfHeight))
        path.addLine(to: CGPoint(x: center.x + halfWidth, y: center.y))
        path.addLine(to: CGPoint(x: center.x, y: center.y + halfHeight))
        path.addLine(to: CGPoint(x: center.x - halfWidth, y: center.y))
        path.closeSubpath()
        return path
    }

    func inset(by amount: CGFloat) -> Diamond {
        var shape = self
        shape.insetAmount += amount
        return shape
    }
}
