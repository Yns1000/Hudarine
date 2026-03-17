import SwiftUI

struct FridaySpecialCard: View {
    let onReadKahf: () -> Void
    let onSunnahReminders: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))

                Text("Jumu'ah Mubarak")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.9))
                    .textCase(.uppercase)
                    .tracking(1.2)

                Spacer()

                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(.white.opacity(0.5))
            }

            Text("Blessed Friday")
                .font(.system(size: 26, weight: .bold, design: .serif))
                .foregroundStyle(.white)

            Text("Don't forget to read Surah Al-Kahf and send salawat upon the Prophet ﷺ")
                .font(.system(size: 13, weight: .regular))
                .foregroundStyle(.white.opacity(0.75))
                .lineSpacing(2)

            HStack(spacing: 10) {
                Button(action: onReadKahf) {
                    HStack(spacing: 6) {
                        Image(systemName: "book.fill")
                            .font(.system(size: 11, weight: .semibold))
                        Text("Al-Kahf")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(
                        Capsule()
                            .fill(.white.opacity(0.2))
                            .overlay(
                                Capsule()
                                    .strokeBorder(.white.opacity(0.3), lineWidth: 0.5)
                            )
                    )
                }
                .buttonStyle(.plain)

                Button(action: onSunnahReminders) {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 11, weight: .semibold))
                        Text("Sunnah")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(
                        Capsule()
                            .fill(.white.opacity(0.2))
                            .overlay(
                                Capsule()
                                    .strokeBorder(.white.opacity(0.3), lineWidth: 0.5)
                            )
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(Theme.Spacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.55, green: 0.45, blue: 0.2),
                        Color(red: 0.35, green: 0.28, blue: 0.12),
                        Color(red: 0.2, green: 0.15, blue: 0.08)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Circle()
                    .fill(Color(red: 0.8, green: 0.65, blue: 0.3))
                    .frame(width: 180, height: 180)
                    .blur(radius: 60)
                    .offset(x: 80, y: -30)
                    .opacity(0.3)

                Circle()
                    .fill(Color(red: 0.6, green: 0.5, blue: 0.2))
                    .frame(width: 120, height: 120)
                    .blur(radius: 40)
                    .offset(x: -60, y: 60)
                    .opacity(0.2)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous))
        .shadow(color: Color(red: 0.55, green: 0.45, blue: 0.2).opacity(0.3), radius: 20, x: 0, y: 10)
    }
}
