import SwiftUI

struct GharLoadingView: View {
    let message: String
    @State private var rotation: Double = 0
    @State private var pulse = false

    init(_ message: String = "") {
        self.message = message.isEmpty ? String(localized: "Loading…", bundle: LanguageManager.bundle) : message
    }

    var body: some View {
        VStack(spacing: 16) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Theme.Colors.primary.opacity(0.06))
                    .frame(width: 64, height: 64)
                    .scaleEffect(pulse ? 1.15 : 1.0)

                Circle()
                    .trim(from: 0, to: 0.65)
                    .stroke(
                        AngularGradient(
                            colors: [Theme.Colors.primary.opacity(0), Theme.Colors.primary],
                            center: .center
                        ),
                        style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
                    )
                    .frame(width: 30, height: 30)
                    .rotationEffect(.degrees(rotation))
            }

            Text(message)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.Colors.textTertiary)

            Spacer()
        }
        .frame(maxWidth: .infinity)
        .onAppear {
            withAnimation(.linear(duration: 0.8).repeatForever(autoreverses: false)) {
                rotation = 360
            }
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}
