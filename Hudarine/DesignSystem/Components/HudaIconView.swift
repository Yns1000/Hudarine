import SwiftUI

public enum HudaIconThemeStyle: String, CaseIterable {
    case dark = "Dark Mode"
    case light = "Light Mode"
    case tinted = "Tinted"
}

struct HudaIconView: View {
    var style: HudaIconThemeStyle
    
    var renderBackground: Bool = true
    var isLogoOnly: Bool = false
    var customColor: Color? = nil
    
    var body: some View {
        ZStack {
            
            if renderBackground && !isLogoOnly {
                if style == .dark {
                    LinearGradient(
                        colors: [Theme.Colors.primaryDark, Theme.Colors.primary],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                } else if style == .light {
                    LinearGradient(
                        colors: [Color(hex: "F2D9A7"), Color(hex: "F9FAEB")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                } else {
                    Color.clear
                }
            }
            
            GeometryReader { geometry in
                let w = geometry.size.width
                let h = geometry.size.height
                
                if style != .tinted && !isLogoOnly {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    (style == .light ? Color(hex: "DFAF73") : Theme.Colors.primaryLight),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: w * 0.1,
                                endRadius: w * 0.5
                            )
                        )
                        .frame(width: w, height: h)
                        .position(x: w / 2, y: h * 0.4)
                }
                
                Path { path in
                    path.move(to: CGPoint(x: w * 0.45, y: h * 0.35))
                    path.addLine(to: CGPoint(x: w * 0.55, y: h * 0.35))
                    path.addLine(to: CGPoint(x: w * 0.95, y: h))
                    path.addLine(to: CGPoint(x: w * 0.05, y: h))
                    path.closeSubpath()
                }
                .fill(
                    customColor.map { cc in
                        AnyShapeStyle(
                            LinearGradient(
                                colors: [cc, cc.opacity(0.2)],
                                startPoint: .bottom,
                                endPoint: .top
                            )
                        )
                    } ??
                    (style == .tinted
                        ? AnyShapeStyle(Color.black)
                        : AnyShapeStyle(
                            LinearGradient(
                                colors: [
                                    (style == .light ? Theme.Colors.primary : Color(hex: "E4B981")).opacity(0.8),
                                    (style == .light ? Theme.Colors.primaryLight : Color(hex: "DFAF73")).opacity(isLogoOnly ? 0.3 : 0.0)
                                ],
                                startPoint: .bottom,
                                endPoint: .top
                            )
                        ))
                )
                
                Text("هدى")
                    .font(.custom("KufiMubarak", size: w * 0.25).weight(.bold))
                    .font(.system(size: w * 0.25, weight: .bold, design: .serif))
                    .foregroundStyle(customColor ?? (style == .tinted ? .black : (style == .light ? Theme.Colors.primaryDark : Color(hex: "F7E3BD"))))
                    .shadow(color: style == .tinted ? .clear : (customColor ?? (style == .light ? Color.white : Color.black)).opacity(0.4), radius: style == .tinted ? 0 : 5, y: style == .tinted ? 0 : 2)
                    .position(x: w / 2, y: h * 0.20)
            }
        }
        .aspectRatio(1.0, contentMode: .fit)
    }
}

#Preview {
    VStack {
        HudaIconView(style: .dark)
            .frame(width: 150)
            .clipShape(RoundedRectangle(cornerRadius: 30))
        
        HudaIconView(style: .light)
            .frame(width: 150)
            .clipShape(RoundedRectangle(cornerRadius: 30))
        
        HudaIconView(style: .tinted)
            .frame(width: 150)
            .clipShape(RoundedRectangle(cornerRadius: 30))
            .background(Color.gray.opacity(0.2))
    }
}
