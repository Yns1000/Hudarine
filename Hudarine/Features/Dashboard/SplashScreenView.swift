import SwiftUI

struct SplashScreenView: View {
    @State private var isActive = false
    @State private var logoScale = 0.8
    @State private var textOffset: CGFloat = 20
    @State private var opacity = 0.0
    @State private var start = UnitPoint(x: -0.5, y: -0.2)
    @State private var end = UnitPoint(x: 1.5, y: 1.2)
    
    @Binding var isPresented: Bool

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Theme.Colors.primaryDark,
                    Theme.Colors.primary,
                    Theme.Colors.accent,
                    Theme.Colors.primaryDark
                ],
                startPoint: start,
                endPoint: end
            )
            .ignoresSafeArea()
            .onAppear {
                withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) {
                    start = UnitPoint(x: 1, y: 0)
                    end = UnitPoint(x: 0, y: 1)
                }
            }
            
            Rectangle()
                .fill(.ultraThinMaterial)
                .opacity(0.4)
                .ignoresSafeArea()
            
            VStack {
                ZStack {
                    Ellipse()
                        .fill(RadialGradient(colors: [Theme.Colors.accent.opacity(0.8), Color.clear], center: .center, startRadius: 0, endRadius: 80))
                        .frame(width: 180, height: 60)
                        .blur(radius: 15)
                        .offset(y: 65)
                        .scaleEffect(logoScale)
                        .opacity(0.9)
                    
                    HudaIconView(style: .dark, isLogoOnly: true, customColor: .white)
                        .frame(width: 140, height: 140)
                        .shadow(color: .white.opacity(0.4), radius: 25, x: 0, y: 0)
                        .scaleEffect(logoScale)
                }
                
                Text("Hudarine")
                    .font(Theme.Typography.display)
                    .foregroundStyle(Color.white)
                    .tracking(2)
                    .padding(.top, Theme.Spacing.lg)
                    .opacity(opacity)
                    .offset(y: textOffset)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.8, dampingFraction: 0.6)) {
                self.logoScale = 1.0
            }
            
            withAnimation(.easeOut(duration: 0.8).delay(0.3)) {
                self.opacity = 1.0
                self.textOffset = 0
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) {
                withAnimation(.easeInOut(duration: 0.6)) {
                    self.isPresented = false
                }
            }
        }
    }
}

#Preview {
    SplashScreenView(isPresented: .constant(true))
}
