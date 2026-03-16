import SwiftUI

struct DuaAssistantView: View {
    var body: some View {
        VStack(spacing: Theme.Spacing.lg) {
            Spacer()

            Image("dua")
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: 80, height: 80)
                .foregroundStyle(Theme.Colors.primary.opacity(0.3))

            VStack(spacing: Theme.Spacing.xs) {
                Text("Coming Soon")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("A curated collection of authentic duas\nfor every moment of your day.")
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
            }

            HStack(spacing: 6) {
                Image(systemName: "bell.badge.fill")
                    .font(.system(size: 12, weight: .semibold))
                Text("You'll be notified when it's ready")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
            }
            .foregroundStyle(Theme.Colors.primary)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(Theme.Colors.primary.opacity(0.1))
            )

            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .background(Theme.Colors.background)
        .navigationTitle("Dua Assistant")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        DuaAssistantView()
    }
}
