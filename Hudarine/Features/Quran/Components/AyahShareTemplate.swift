import SwiftUI

struct AyahShareTemplate: View {
    let arabicText: String
    let translationText: String
    let surahName: String
    let ayahNumber: Int

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "0A0E1A"), Color(hex: "151B30"), Color(hex: "0D1321")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(spacing: 40) {
                Spacer()

                Text(arabicText)
                    .font(.system(size: 42, weight: .regular, design: .serif))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineSpacing(16)
                    .environment(\.layoutDirection, .rightToLeft)
                    .padding(.horizontal, 60)

                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [.clear, Color(hex: "D4AF37"), .clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(height: 1)
                    .padding(.horizontal, 100)

                Text(translationText)
                    .font(.system(size: 22, weight: .regular))
                    .foregroundStyle(.white.opacity(0.75))
                    .multilineTextAlignment(.center)
                    .lineSpacing(6)
                    .padding(.horizontal, 60)

                Spacer()

                VStack(spacing: 8) {
                    Text("\(surahName) — Verse \(ayahNumber)")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color(hex: "D4AF37"))

                    Text("Hudarine App")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.35))
                }
                .padding(.bottom, 50)
            }
        }
        .frame(width: 1080, height: 1080)
    }
}
