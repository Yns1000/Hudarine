import SwiftUI

struct AsmaCard: View {
    let name: AsmaName
    let isMemorized: Bool
    let isPlayingThis: Bool
    let onPlay: () -> Void
    let onToggleMemorized: () -> Void

    var body: some View {
        VStack(spacing: Theme.Spacing.sm) {
            HStack {
                Button(action: onPlay) {
                    Image(systemName: isPlayingThis ? "stop.circle.fill" : "speaker.wave.2.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(isPlayingThis ? Theme.Colors.accentWarm : Theme.Colors.primary.opacity(0.7))
                        .frame(width: 28, height: 28)
                        .background(
                            (isPlayingThis ? Theme.Colors.accentWarm : Theme.Colors.primary)
                                .opacity(0.12)
                        )
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)

                Spacer()

                Text("#\(name.number)")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(Theme.Colors.textTertiary.opacity(0.5))

                Spacer()

                Button(action: onToggleMemorized) {
                    Image(systemName: isMemorized ? "bookmark.fill" : "bookmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(isMemorized ? Theme.Colors.accentWarm : Theme.Colors.textTertiary.opacity(0.4))
                        .frame(width: 28, height: 28)
                        .background(
                            isMemorized
                                ? Theme.Colors.accentWarm.opacity(0.12)
                                : Theme.Colors.surfaceSecondary.opacity(0.5)
                        )
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }

            Text(name.name)
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Theme.Colors.accentWarm, Theme.Colors.secondary],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .minimumScaleFactor(0.7)
                .lineLimit(1)
                .padding(.vertical, 4)

            Text(name.transliteration)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.Colors.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Text(name.en.meaning)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.Colors.textTertiary)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.8)
        }
        .padding(Theme.Spacing.md)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                    .fill(.ultraThinMaterial)

                RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: isMemorized
                                ? [Theme.Colors.accentWarm.opacity(0.4), Theme.Colors.accentWarm.opacity(0.1)]
                                : [Theme.Colors.glassBorderBright, Theme.Colors.glassBorderFaint],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: isMemorized ? 1.0 : 0.5
                    )
            }
        )
    }
}
