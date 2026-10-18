import SwiftUI

public enum GharIconThemeStyle: String, CaseIterable {
    case dark = "Dark Mode"
    case light = "Light Mode"
    case tinted = "Tinted"
}

struct LaurelBranchShape: Shape {
    static func pointOnCurve(_ t: CGFloat, start: CGPoint, control: CGPoint, end: CGPoint) -> CGPoint {
        let u = 1 - t
        return CGPoint(
            x: u * u * start.x + 2 * u * t * control.x + t * t * end.x,
            y: u * u * start.y + 2 * u * t * control.y + t * t * end.y
        )
    }

    static func tangentOnCurve(_ t: CGFloat, start: CGPoint, control: CGPoint, end: CGPoint) -> CGFloat {
        let dx = 2 * (1 - t) * (control.x - start.x) + 2 * t * (end.x - control.x)
        let dy = 2 * (1 - t) * (control.y - start.y) + 2 * t * (end.y - control.y)
        return atan2(dy, dx)
    }

    static func geometry(in rect: CGRect) -> (start: CGPoint, control: CGPoint, end: CGPoint) {
        let w = rect.width
        let y = rect.midY
        let start = CGPoint(x: rect.minX, y: y + w * 0.02)
        let end = CGPoint(x: rect.maxX, y: y - w * 0.04)
        let control = CGPoint(x: rect.midX, y: y - w * 0.10)
        return (start, control, end)
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let (start, control, end) = Self.geometry(in: rect)
        let w = rect.width

        let positions: [CGFloat] = [0.10, 0.30, 0.50, 0.70, 0.87]
        for (index, t) in positions.enumerated() {
            let point = Self.pointOnCurve(t, start: start, control: control, end: end)
            let tangent = Self.tangentOnCurve(t, start: start, control: control, end: end)

            let scale = 1.0 - CGFloat(index) * 0.13
            let leafLength = w * 0.16 * scale
            let leafWidth = leafLength * 0.36

            for side in [-1.0, 1.0] {
                let angle = tangent + CGFloat(side) * (.pi * 0.30)
                let tip = CGPoint(
                    x: point.x + cos(angle) * leafLength * 0.5,
                    y: point.y + sin(angle) * leafLength * 0.5
                )
                let transform = CGAffineTransform(translationX: tip.x, y: tip.y).rotated(by: angle)
                path.addEllipse(
                    in: CGRect(x: -leafLength / 2, y: -leafWidth / 2, width: leafLength, height: leafWidth),
                    transform: transform
                )
            }
        }

        let tipTangent = Self.tangentOnCurve(1.0, start: start, control: control, end: end)
        let tipLength = w * 0.14
        let tipPoint = CGPoint(
            x: end.x + cos(tipTangent) * tipLength * 0.35,
            y: end.y + sin(tipTangent) * tipLength * 0.35
        )
        let tipTransform = CGAffineTransform(translationX: tipPoint.x, y: tipPoint.y).rotated(by: tipTangent)
        path.addEllipse(
            in: CGRect(x: -tipLength / 2, y: -tipLength * 0.18, width: tipLength, height: tipLength * 0.36),
            transform: tipTransform
        )

        return path
    }
}

struct LaurelStemShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let (start, control, end) = LaurelBranchShape.geometry(in: rect)
        path.move(to: start)
        path.addQuadCurve(to: end, control: control)
        return path
    }
}

struct GharIconView: View {
    var style: GharIconThemeStyle

    var renderBackground: Bool = true
    var isLogoOnly: Bool = false
    var customColor: Color? = nil

    private var accentStyle: AnyShapeStyle {
        customColor.map { AnyShapeStyle($0) } ??
        (style == .tinted
            ? AnyShapeStyle(Color.black)
            : AnyShapeStyle(
                LinearGradient(
                    colors: [
                        style == .light ? Theme.Colors.primary : Color(hex: "E4B981"),
                        style == .light ? Theme.Colors.primaryLight : Color(hex: "DFAF73")
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            ))
    }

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
                let branchRect = CGRect(x: w * 0.20, y: h * 0.60, width: w * 0.60, height: h * 0.24)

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
                        .position(x: w / 2, y: h / 2)
                        .opacity(0.5)
                }

                Text("غار")
                    .font(.system(size: w * 0.34, weight: .bold, design: .serif))
                    .foregroundStyle(customColor ?? (style == .tinted ? .black : (style == .light ? Theme.Colors.primaryDark : Color(hex: "F7E3BD"))))
                    .shadow(
                        color: style == .tinted ? .clear : (customColor ?? (style == .light ? Color.white : Color.black)).opacity(0.35),
                        radius: style == .tinted ? 0 : 5,
                        y: style == .tinted ? 0 : 2
                    )
                    .position(x: w / 2, y: h * 0.42)

                LaurelStemShape()
                    .stroke(accentStyle, style: StrokeStyle(lineWidth: max(1, w * 0.014), lineCap: .round))
                    .frame(width: branchRect.width, height: branchRect.height)
                    .position(x: branchRect.midX, y: branchRect.midY)

                LaurelBranchShape()
                    .fill(accentStyle)
                    .frame(width: branchRect.width, height: branchRect.height)
                    .position(x: branchRect.midX, y: branchRect.midY)
            }
        }
        .aspectRatio(1.0, contentMode: .fit)
    }
}

#Preview {
    VStack {
        GharIconView(style: .dark)
            .frame(width: 150)
            .clipShape(RoundedRectangle(cornerRadius: 30))

        GharIconView(style: .light)
            .frame(width: 150)
            .clipShape(RoundedRectangle(cornerRadius: 30))

        GharIconView(style: .tinted)
            .frame(width: 150)
            .clipShape(RoundedRectangle(cornerRadius: 30))
            .background(Color.gray.opacity(0.2))
    }
}
