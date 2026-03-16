import SwiftUI
import UIKit

enum Theme {

    enum Colors {
        static var primary: Color { AppTheme.current.color }
        static var primaryLight: Color { AppTheme.current.lightColor }
        static var primaryDark: Color { AppTheme.current.deepColor }

        static let secondary = Color(uiColor: UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark ? UIColor(hex: "E4B981") : UIColor(hex: "DFAF73")
        })
        static let secondaryLight = Color(uiColor: UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark ? UIColor(hex: "F7E3BD") : UIColor(hex: "F2D9A7")
        })

        static var accent: Color { AppTheme.current.lightColor }
        static let accentWarm = Color(uiColor: UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark ? UIColor(hex: "E4B981") : UIColor(hex: "DFAF73")
        })

        static let background = Color(uiColor: UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark ? UIColor(hex: "0A0D0B") : UIColor(hex: "F9FAEB").withAlphaComponent(0.8)
        })
        static let surface = Color(uiColor: UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark ? UIColor(hex: "171D19") : .white
        })
        static let surfaceSecondary = Color(uiColor: UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark ? UIColor(hex: "232B25") : UIColor(hex: "F3F4F1")
        })

        static let textPrimary = Color(uiColor: UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark ? UIColor(hex: "F5F9F6") : UIColor(hex: "1A231E")
        })
        static let textSecondary = Color(uiColor: UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark ? UIColor(hex: "A3B3A8") : UIColor(hex: "4A5850")
        })
        static let textTertiary = Color(uiColor: UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark ? UIColor(hex: "6A756D") : UIColor(hex: "95A39A")
        })

        static let divider = Color(uiColor: UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark ? UIColor(hex: "232B25") : UIColor(hex: "E8EDE9")
        })

        static let success = Color(uiColor: UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark ? UIColor(hex: "52AE81") : UIColor(hex: "43936C")
        })
        static let warning = Color(uiColor: UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark ? UIColor(hex: "E8C391") : UIColor(hex: "DFAF73")
        })
        static let error = Color(uiColor: UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark ? UIColor(hex: "D97474") : UIColor(hex: "D15B5B")
        })

        static var gradientStart: Color { AppTheme.current.color }
        static var gradientEnd: Color { AppTheme.current.deepColor }

        static let glassBorderBright = Color(uiColor: UIColor { tc in
            tc.userInterfaceStyle == .dark
                ? UIColor.white.withAlphaComponent(0.10)
                : UIColor.black.withAlphaComponent(0.08)
        })
        static let glassBorderFaint = Color(uiColor: UIColor { tc in
            tc.userInterfaceStyle == .dark
                ? UIColor.white.withAlphaComponent(0.03)
                : UIColor.black.withAlphaComponent(0.02)
        })
        static let glassBorderMid = Color(uiColor: UIColor { tc in
            tc.userInterfaceStyle == .dark
                ? UIColor.white.withAlphaComponent(0.05)
                : UIColor.black.withAlphaComponent(0.05)
        })
    }

    enum Typography {
        static let display = Font.system(size: 42, weight: .bold, design: .serif)
        static let largeTitle = Font.system(size: 32, weight: .bold, design: .rounded)
        static let title = Font.system(size: 24, weight: .semibold, design: .rounded)
        static let title2 = Font.system(size: 20, weight: .semibold, design: .rounded)
        static let headline = Font.system(size: 17, weight: .semibold, design: .rounded)
        static let subheadline = Font.system(size: 15, weight: .regular, design: .default)
        static let body = Font.system(size: 16, weight: .regular, design: .default)
        static let callout = Font.system(size: 15, weight: .medium, design: .default)
        static let caption = Font.system(size: 13, weight: .regular, design: .default)
        static let caption2 = Font.system(size: 11, weight: .medium, design: .default)
    }

    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
        static let xxl: CGFloat = 40
        static let huge: CGFloat = 56
    }

    enum Radius {
        static let sm: CGFloat = 10
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
        static let capsule: CGFloat = 999
    }

    enum Shadow {
        static let soft = ShadowStyle(color: .black.opacity(0.04), radius: 10, x: 0, y: 4)
        static let medium = ShadowStyle(color: .black.opacity(0.08), radius: 20, x: 0, y: 8)
        static let floating = ShadowStyle(color: .black.opacity(0.12), radius: 30, x: 0, y: 15)
        static var colored: ShadowStyle { ShadowStyle(color: Colors.primary.opacity(0.15), radius: 16, x: 0, y: 8) }
    }
}

struct ShadowStyle {
    let color: Color
    let radius: CGFloat
    let x: CGFloat
    let y: CGFloat
}

extension UIColor {
    convenience init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)

        let r, g, b, a: UInt64
        switch hex.count {
        case 6:
            (r, g, b, a) = (int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF, 255)
        case 8:
            (r, g, b, a) = (int >> 24 & 0xFF, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (r, g, b, a) = (0, 0, 0, 255)
        }

        self.init(
            red: CGFloat(r) / 255,
            green: CGFloat(g) / 255,
            blue: CGFloat(b) / 255,
            alpha: CGFloat(a) / 255
        )
    }
}

extension Color {
    init(hex: String) {
        self.init(uiColor: UIColor(hex: hex))
    }
}
