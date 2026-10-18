import SwiftUI

struct MosqueDistanceBanner: View {
    let distance: String
    let onChangeMosque: () -> Void
    let onDismiss: () -> Void

    @State private var appeared = false

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Theme.Colors.warning.opacity(0.15))
                    .frame(width: 36, height: 36)

                Image(systemName: "location.slash.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.Colors.warning)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("You're \(distance) away", bundle: LanguageManager.bundle)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("Consider changing your main mosque", bundle: LanguageManager.bundle)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.Colors.textSecondary)
            }

            Spacer()

            Button(action: onChangeMosque) {
                Text("Change", bundle: LanguageManager.bundle)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Theme.Colors.warning)
                    .clipShape(Capsule())
            }

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Theme.Colors.textTertiary)
                    .frame(width: 24, height: 24)
                    .background(Theme.Colors.textTertiary.opacity(0.1))
                    .clipShape(Circle())
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                        .strokeBorder(Theme.Colors.warning.opacity(0.3), lineWidth: 1)
                )
        )
        .shadow(color: Theme.Colors.warning.opacity(0.08), radius: 12, x: 0, y: 4)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : -8)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                appeared = true
            }
        }
    }
}
