import SwiftUI

struct QuranPlayerBar<TrailingAccessory: View>: View {
    let title: String
    let subtitle: String?
    var onPrevious: (() -> Void)?
    var onNext: (() -> Void)?
    var onPlayPause: () -> Void
    var onDismiss: () -> Void
    var onTap: (() -> Void)?
    @ViewBuilder var trailingAccessory: TrailingAccessory

    private let player = AudioPlayerManager.shared

    init(
        title: String,
        subtitle: String?,
        onPrevious: (() -> Void)? = nil,
        onNext: (() -> Void)? = nil,
        onPlayPause: @escaping () -> Void,
        onDismiss: @escaping () -> Void,
        onTap: (() -> Void)? = nil,
        @ViewBuilder trailingAccessory: () -> TrailingAccessory = { EmptyView() }
    ) {
        self.title = title
        self.subtitle = subtitle
        self.onPrevious = onPrevious
        self.onNext = onNext
        self.onPlayPause = onPlayPause
        self.onDismiss = onDismiss
        self.onTap = onTap
        self.trailingAccessory = trailingAccessory()
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: Theme.Spacing.sm) {
                infoSection

                Spacer(minLength: 4)

                trailingAccessory

                sleepTimerControl

                if let onPrevious {
                    Button(action: onPrevious) {
                        Image(systemName: "backward.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Theme.Colors.textPrimary)
                            .frame(width: 30, height: 30)
                    }
                    .buttonStyle(.plain)
                }

                Button(action: onPlayPause) {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(Theme.Colors.textPrimary)
                        .frame(width: 42, height: 42)
                        .background(Theme.Colors.primary.opacity(0.15))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)

                if let onNext {
                    Button(action: onNext) {
                        Image(systemName: "forward.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Theme.Colors.textPrimary)
                            .frame(width: 30, height: 30)
                    }
                    .buttonStyle(.plain)
                }

                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Theme.Colors.textTertiary)
                        .frame(width: 30, height: 30)
                        .background(Theme.Colors.surfaceSecondary)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, 11)

            progressLine
        }
        .background {
            RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
        }
        .overlay {
            RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                .strokeBorder(Theme.Colors.primary.opacity(0.4), lineWidth: 1.2)
        }
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
        .shadow(color: .black.opacity(0.22), radius: 22, x: 0, y: 8)
        .shadow(color: Theme.Colors.primary.opacity(0.12), radius: 10, x: 0, y: 4)
        .contentShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
        .onTapGesture {
            onTap?()
        }
    }

    private var infoSection: some View {
        HStack(spacing: 10) {
            Image("quran-01")
                .renderingMode(.template)
                .resizable()
                .interpolation(.high)
                .antialiased(true)
                .scaledToFit()
                .frame(width: 18, height: 18)
                .foregroundStyle(Theme.Colors.primary)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .lineLimit(1)

                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.Colors.textTertiary)
                        .lineLimit(1)
                }
            }
        }
    }

    private var sleepTimerControl: some View {
        Menu {
            ForEach([15, 30, 60], id: \.self) { minutes in
                Button {
                    player.setSleepTimer(minutes: minutes)
                } label: {
                    Label("\(minutes) min", systemImage: "moon.zzz")
                }
            }

            if player.sleepDeadline != nil {
                Button(role: .destructive) {
                    player.setSleepTimer(minutes: nil)
                } label: {
                    Label(String(localized: "Cancel timer", bundle: LanguageManager.bundle), systemImage: "xmark.circle")
                }
            }
        } label: {
            HStack(spacing: 3) {
                Image(systemName: player.sleepDeadline != nil ? "moon.zzz.fill" : "moon.zzz")
                    .font(.system(size: 13, weight: .semibold))

                if let remaining = player.sleepMinutesRemaining {
                    Text("\(remaining)")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                }
            }
            .foregroundStyle(player.sleepDeadline != nil ? Theme.Colors.accentWarm : Theme.Colors.textSecondary)
            .frame(minWidth: 32)
            .frame(height: 28)
            .padding(.horizontal, 4)
            .background(
                (player.sleepDeadline != nil ? Theme.Colors.accentWarm : Theme.Colors.textTertiary)
                    .opacity(0.15)
            )
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
    }

    private var progressLine: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Rectangle()
                    .fill(Theme.Colors.divider)

                Rectangle()
                    .fill(Theme.Colors.primary)
                    .frame(width: geometry.size.width * max(0, min(player.progress, 1)))
                    .animation(.linear(duration: 0.2), value: player.progress)
            }
        }
        .frame(height: 2.5)
    }
}
