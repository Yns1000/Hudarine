import SwiftUI

struct AyahShareCard: View {
    let arabic: String
    let translation: String
    let reference: String

    var body: some View {
        VStack(spacing: 26) {
            Text("غار")
                .font(.system(size: 30, weight: .medium, design: .serif))
                .foregroundStyle(Color(red: 0.89, green: 0.73, blue: 0.51))

            Text(arabic)
                .font(.system(size: 30, weight: .medium))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .lineSpacing(14)
                .environment(\.layoutDirection, .rightToLeft)
                .fixedSize(horizontal: false, vertical: true)

            Rectangle()
                .fill(Color(red: 0.89, green: 0.73, blue: 0.51).opacity(0.5))
                .frame(width: 56, height: 1)

            Text(translation)
                .font(.system(size: 17, weight: .regular, design: .serif))
                .foregroundStyle(.white.opacity(0.85))
                .multilineTextAlignment(.center)
                .lineSpacing(6)
                .fixedSize(horizontal: false, vertical: true)

            Text(reference.uppercased())
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .tracking(2.2)
                .foregroundStyle(Color(red: 0.89, green: 0.73, blue: 0.51).opacity(0.9))
        }
        .padding(.horizontal, 40)
        .padding(.vertical, 52)
        .frame(width: 480)
        .background(
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.09, green: 0.16, blue: 0.13),
                        Color(red: 0.05, green: 0.1, blue: 0.08),
                        Color(red: 0.03, green: 0.06, blue: 0.05)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Circle()
                    .fill(Color(red: 0.89, green: 0.73, blue: 0.51))
                    .frame(width: 260, height: 260)
                    .blur(radius: 110)
                    .offset(x: 130, y: -140)
                    .opacity(0.16)

                Circle()
                    .fill(Color(red: 0.2, green: 0.45, blue: 0.35))
                    .frame(width: 220, height: 220)
                    .blur(radius: 90)
                    .offset(x: -120, y: 160)
                    .opacity(0.25)
            }
        )
    }
}
