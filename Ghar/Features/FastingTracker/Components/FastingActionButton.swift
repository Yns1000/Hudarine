import SwiftUI

struct FastingActionButton: View {
    let title: String
    let icon: String
    let gradientColors: [Color]
    let isDisabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 22, weight: .semibold))

                Text(title)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                    .fill(
                        isDisabled
                        ? LinearGradient(
                            colors: [Theme.Colors.surfaceSecondary, Theme.Colors.surfaceSecondary],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        : LinearGradient(
                            colors: gradientColors,
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            )
            .shadow(color: isDisabled ? .clear : (gradientColors.first ?? Theme.Colors.primary).opacity(0.3), radius: 8, y: 4)
        }
        .disabled(isDisabled)
    }
}
