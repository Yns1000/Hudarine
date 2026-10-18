import SwiftUI

struct SplashScreenView: View {
    @Binding var isPresented: Bool

    @State private var wordOpacity = 0.0
    @State private var wordScale = 0.92
    @State private var stemProgress: CGFloat = 0
    @State private var leavesOpacity = 0.0
    @State private var captionOpacity = 0.0
    @State private var glowOpacity = 0.0

    private let gold = Color(hex: "DFAF73")
    private let cream = Color(hex: "F7E3BD")

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "0C2019"), Theme.Colors.primaryDark, Theme.Colors.primary],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            Circle()
                .fill(
                    RadialGradient(
                        colors: [Theme.Colors.primaryLight.opacity(0.35), Color.clear],
                        center: .center,
                        startRadius: 10,
                        endRadius: 220
                    )
                )
                .frame(width: 440, height: 440)
                .opacity(glowOpacity)

            VStack(spacing: 28) {
                Text("غار")
                    .font(.system(size: 88, weight: .bold, design: .serif))
                    .foregroundStyle(cream)
                    .shadow(color: .black.opacity(0.3), radius: 12, y: 4)
                    .opacity(wordOpacity)
                    .scaleEffect(wordScale)

                ZStack {
                    LaurelStemShape()
                        .trim(from: 0, to: stemProgress)
                        .stroke(gold, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))

                    LaurelBranchShape()
                        .fill(gold)
                        .opacity(leavesOpacity)
                }
                .frame(width: 170, height: 58)

                Text("GHAR")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .tracking(9)
                    .foregroundStyle(.white.opacity(0.6))
                    .opacity(captionOpacity)
                    .padding(.top, 2)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.7)) {
                wordOpacity = 1.0
                wordScale = 1.0
                glowOpacity = 1.0
            }

            withAnimation(.easeInOut(duration: 0.9).delay(0.35)) {
                stemProgress = 1.0
            }

            withAnimation(.easeOut(duration: 0.7).delay(0.95)) {
                leavesOpacity = 1.0
            }

            withAnimation(.easeOut(duration: 0.6).delay(1.25)) {
                captionOpacity = 1.0
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
                withAnimation(.easeInOut(duration: 0.5)) {
                    isPresented = false
                }
            }
        }
    }
}

#Preview {
    SplashScreenView(isPresented: .constant(true))
}
