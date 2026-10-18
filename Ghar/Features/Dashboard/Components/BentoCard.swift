import SwiftUI

struct BentoCard<Destination: View>: View {
    let icon: String
    let iconColor: Color
    let title: String
    let value: String
    let subtitle: String
    let progress: Double?
    let destination: Destination

    init(
        icon: String,
        iconColor: Color,
        title: String,
        value: String,
        subtitle: String,
        progress: Double? = nil,
        @ViewBuilder destination: () -> Destination
    ) {
        self.icon = icon
        self.iconColor = iconColor
        self.title = title
        self.value = value
        self.subtitle = subtitle
        self.progress = progress
        self.destination = destination()
    }

    var body: some View {
        NavigationLink {
            destination
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    Image(systemName: icon)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(iconColor)
                        .frame(width: 28, height: 28)
                        .background(
                            Circle()
                                .fill(iconColor.opacity(0.12))
                        )

                    Spacer()

                    if let progress = progress, progress > 0 {
                        Text("\(Int(progress * 100))%")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(iconColor)
                    }
                }

                Spacer(minLength: 0)

                VStack(alignment: .leading, spacing: 2) {
                    Text(value)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.Colors.textPrimary)
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)

                    Text(title)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.Colors.textTertiary)
                        .lineLimit(1)
                }

                if let progress = progress {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Theme.Colors.surfaceSecondary)
                                .frame(height: 2.5)

                            Capsule()
                                .fill(iconColor)
                                .frame(width: max(geo.size.width * min(max(progress, 0), 1), 3), height: 2.5)
                        }
                    }
                    .frame(height: 2.5)
                }
            }
            .padding(11)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .frame(height: 110)
            .premiumCard()
        }
        .buttonStyle(.plain)
    }
}
