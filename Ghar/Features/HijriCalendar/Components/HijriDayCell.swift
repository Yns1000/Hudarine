import SwiftUI

struct HijriDayCell: View {
    let day: HijriDay
    let isSelected: Bool
    let isScheduledFast: Bool
    let mode: CalendarMode

    private var displayDay: Int {
        mode == .gregorian ? (day.gregorianDay ?? day.hijriDay) : day.hijriDay
    }

    private var secondaryDay: String? {
        if mode == .gregorian {
            return "\(day.hijriDay)"
        }
        let gDay = Calendar.current.component(.day, from: day.date)
        return "\(gDay)"
    }

    var body: some View {
        VStack(spacing: 1) {
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    Text("\(displayDay)")
                        .font(.system(size: 14, weight: day.isToday ? .bold : .medium, design: .rounded))
                        .foregroundStyle(textColor)

                    if day.isMoonDependent {
                        Text("~")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .foregroundStyle(isSelected ? Color.white.opacity(0.8) : Theme.Colors.accentWarm)
                            .baselineOffset(4)
                    }
                }

                if let sec = secondaryDay {
                    Text(sec)
                        .font(.system(size: 8, weight: .medium, design: .rounded))
                        .foregroundStyle(isSelected ? Color.white.opacity(0.6) : Theme.Colors.textTertiary)
                }
            }

            HStack(spacing: 2) {
                if day.isWhiteDay {
                    Circle()
                        .fill(isSelected ? Color.white.opacity(0.7) : Theme.Colors.accentWarm)
                        .frame(width: 3, height: 3)
                }
                if day.isSunnahFastingDay {
                    Circle()
                        .fill(isSelected ? Color.white.opacity(0.7) : Theme.Colors.success)
                        .frame(width: 3, height: 3)
                }
                if day.eventName != nil {
                    Image(systemName: "star.fill")
                        .font(.system(size: 4))
                        .foregroundStyle(isSelected ? Color.white.opacity(0.7) : Theme.Colors.secondary)
                }
                if isScheduledFast {
                    Circle()
                        .fill(isSelected ? Color.white.opacity(0.7) : Theme.Colors.primary)
                        .frame(width: 3, height: 3)
                }
            }
            .frame(height: 5)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 44)
        .background(backgroundView)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous)
                .stroke(borderColor, lineWidth: borderWidth)
        )
    }

    private var textColor: Color {
        if isSelected {
            return .white
        }
        if day.isToday {
            return Theme.Colors.primary
        }
        return Theme.Colors.textPrimary
    }

    @ViewBuilder
    private var backgroundView: some View {
        if isSelected {
            LinearGradient(
                colors: [Theme.Colors.primary, Theme.Colors.secondary],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else if day.isToday {
            Theme.Colors.primary.opacity(0.1)
        } else {
            Color.clear
        }
    }

    private var borderColor: Color {
        if day.isToday && !isSelected {
            return Theme.Colors.primary.opacity(0.3)
        }
        return Color.clear
    }

    private var borderWidth: CGFloat {
        day.isToday && !isSelected ? 1.5 : 0
    }
}
