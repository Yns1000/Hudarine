import SwiftUI

struct CompassDial: View {
    let heading: Double
    let qiblaDirection: Double
    let isAligned: Bool

    private var qiblaRotation: Double {
        let rot = (qiblaDirection - heading).truncatingRemainder(dividingBy: 360)
        return rot < 0 ? rot + 360 : rot
    }

    private var alignmentAccuracy: Double {
        let diff = min(qiblaRotation, 360 - qiblaRotation)
        return max(0, 1.0 - (diff / 30.0))
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(Color(UIColor.secondarySystemGroupedBackground))
                .frame(width: 300, height: 300)
                .shadow(
                    color: isAligned ? Theme.Colors.accentWarm.opacity(0.6) : Theme.Colors.primary.opacity(0.15),
                    radius: isAligned ? 40 : 20,
                    x: 0,
                    y: isAligned ? 0 : 10
                )
                .animation(.easeInOut(duration: 0.5), value: isAligned)

            Circle()
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Theme.Colors.glassBorderBright,
                            Theme.Colors.glassBorderFaint,
                            Theme.Colors.glassBorderMid,
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
                .frame(width: 280, height: 280)

            dialMarkings
                .rotationEffect(.degrees(-heading))
            
            qiblaIndicator
                .rotationEffect(.degrees(qiblaRotation))
            
            Circle()
                .fill(isAligned ? Theme.Colors.accentWarm : Theme.Colors.primary)
                .frame(width: 12, height: 12)
                .overlay(Circle().stroke(Color.white, lineWidth: 2))
                .shadow(color: .black.opacity(0.2), radius: 3)
                .animation(.easeInOut(duration: 0.3), value: isAligned)
        }
        .frame(width: 320, height: 320)
        .scaleEffect(isAligned ? 1.05 : 1.0)
        .animation(.spring(response: 0.4, dampingFraction: 0.6), value: isAligned)
    }

    private var dialMarkings: some View {
        ZStack {
            ForEach(0..<72) { tick in
                let angle = Double(tick) * 5.0
                let isCardinal = tick % 18 == 0
                
                Rectangle()
                    .fill(isCardinal ? Theme.Colors.textPrimary : Theme.Colors.textTertiary.opacity(0.5))
                    .frame(width: isCardinal ? 3 : 1.5, height: isCardinal ? 16 : 8)
                    .offset(y: -130)
                    .rotationEffect(.degrees(angle))
            }
            
            Text(String(localized: "N", bundle: LanguageManager.bundle)).font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.Colors.primary)
                .offset(y: -100)
            
            Text(String(localized: "E", bundle: LanguageManager.bundle)).font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.Colors.textSecondary)
                .offset(x: 100)
            
            Text(String(localized: "S", bundle: LanguageManager.bundle)).font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.Colors.textSecondary)
                .offset(y: 100)
            
            Text(String(localized: "W", bundle: LanguageManager.bundle)).font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.Colors.textSecondary)
                .offset(x: -100)
            
            ZStack {
                Image("Kaaba-02")
                    .renderingMode(.template)
                    .resizable()
                    .interpolation(.high)
                    .antialiased(true)
                    .scaledToFit()
                    .frame(width: 24, height: 24)
                    .foregroundStyle(isAligned ? Theme.Colors.accentWarm : Theme.Colors.textSecondary)
            }
            .shadow(color: isAligned ? Theme.Colors.accentWarm.opacity(0.9) : .clear, radius: isAligned ? 8 : 0)
            .offset(y: -130)
            .rotationEffect(.degrees(qiblaDirection))
            .animation(.easeInOut(duration: 0.3), value: isAligned)
        }
    }

    private var qiblaIndicator: some View {
        ZStack {
            let arrowHeight = 35 + (15 * alignmentAccuracy)
            
            QiblaArrowShape(arrowHeight: arrowHeight)
                .fill(
                    LinearGradient(
                        colors: isAligned 
                            ? [Theme.Colors.accentWarm, Theme.Colors.secondary] 
                            : [
                                Theme.Colors.primary.opacity(0.4 + (0.6 * alignmentAccuracy)),
                                Theme.Colors.primaryDark.opacity(0.4 + (0.6 * alignmentAccuracy))
                              ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            .shadow(
                color: (isAligned ? Theme.Colors.accentWarm : Theme.Colors.primary)
                    .opacity(0.2 + (0.6 * alignmentAccuracy)),
                radius: 4 + (8 * alignmentAccuracy)
            )
            .animation(.interactiveSpring(response: 0.3, dampingFraction: 0.7), value: alignmentAccuracy)
        }
    }
}

struct QiblaArrowShape: Shape {
    var arrowHeight: Double
    
    var animatableData: Double {
        get { arrowHeight }
        set { arrowHeight = newValue }
    }
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let midX = rect.midX
        let topY = rect.midY - 80
        
        path.move(to: CGPoint(x: midX, y: topY))
        path.addLine(to: CGPoint(x: midX - 12, y: topY + arrowHeight))
        path.addLine(to: CGPoint(x: midX, y: topY + (arrowHeight * 0.8)))
        path.addLine(to: CGPoint(x: midX + 12, y: topY + arrowHeight))
        path.closeSubpath()
        return path
    }
}
