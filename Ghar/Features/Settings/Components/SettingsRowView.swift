import SwiftUI

struct SettingsRowView: View {
    let icon: String
    let isSystemIcon: Bool
    let iconColor: Color
    let title: String
    var subtitle: String? = nil

    init(icon: String, color: Color, title: String, subtitle: String? = nil, isSystemIcon: Bool = true) {
        self.icon = icon
        self.isSystemIcon = isSystemIcon
        self.iconColor = color
        self.title = title
        self.subtitle = subtitle
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(iconColor.gradient)
                    .frame(width: 30, height: 30)

                if isSystemIcon {
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                } else {
                    Image(icon)
                        .renderingMode(.template)
                        .resizable()
                        .interpolation(.high)
                        .antialiased(true)
                        .scaledToFit()
                        .frame(width: 16, height: 16)
                        .foregroundStyle(.white)
                }
            }

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundStyle(Theme.Colors.textPrimary)

                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
            }

            Spacer()
        }
    }
}
