import SwiftUI

struct SunnahProgressHeader: View {
    let progress: Double
    let completedCount: Int
    let totalCount: Int
    let message: String
    let weekDays: [(date: Date, letter: String, hasActivity: Bool)]
    let isTodayCheck: (Date) -> Bool

    @State private var animatedProgress: Double = 0

    var body: some View {
        VStack(spacing: Theme.Spacing.md) {
            HStack(spacing: Theme.Spacing.lg) {
                progressRing
                statsColumn
                Spacer()
            }

            weeklyCalendar

            HStack {
                Text(message)
                    .font(Theme.Typography.callout)
                    .foregroundStyle(Theme.Colors.textSecondary)
                Spacer()
            }
        }
        .padding(Theme.Spacing.lg)
        .background(headerBackground)
        .onAppear {
            withAnimation(.easeOut(duration: 0.8).delay(0.2)) {
                animatedProgress = progress
            }
        }
        .onChange(of: progress) { _, newValue in
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                animatedProgress = newValue
            }
        }
    }

    private var progressRing: some View {
        ZStack {
            Circle()
                .stroke(Theme.Colors.primary.opacity(0.1), lineWidth: 8)
                .frame(width: 90, height: 90)

            Circle()
                .trim(from: 0, to: animatedProgress)
                .stroke(
                    AngularGradient(
                        colors: [Theme.Colors.primary, Theme.Colors.primaryLight, Theme.Colors.primary],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: 8, lineCap: .round)
                )
                .frame(width: 90, height: 90)
                .rotationEffect(.degrees(-90))

            VStack(spacing: 0) {
                Text("\(completedCount)")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .contentTransition(.numericText(value: Double(completedCount)))
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: completedCount)

                Text("/\(totalCount)")
                    .font(Theme.Typography.caption2)
                    .foregroundStyle(Theme.Colors.textTertiary)
                    .contentTransition(.numericText(value: Double(totalCount)))
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: totalCount)
            }
        }
    }

    private var statsColumn: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text(Date.now, format: .dateTime.weekday(.wide).day().month(.abbreviated))
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.textPrimary)

            Text("\(Int(progress * 100))%")
                .font(Theme.Typography.caption2)
                .foregroundStyle(Theme.Colors.primary)
                .contentTransition(.numericText(value: progress * 100))
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: progress)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Theme.Colors.primary.opacity(0.1))
                .clipShape(Capsule())
        }
    }

    private var weeklyCalendar: some View {
        HStack(spacing: 0) {
            ForEach(weekDays.indices, id: \.self) { index in
                let day = weekDays[index]
                let isToday = isTodayCheck(day.date)

                VStack(spacing: 6) {
                    Text(day.letter)
                        .font(.system(size: 11, weight: isToday ? .bold : .medium, design: .rounded))
                        .foregroundStyle(isToday ? Theme.Colors.textPrimary : Theme.Colors.textTertiary)

                    ZStack {
                        Circle()
                            .fill(dayFillColor(isToday: isToday, hasActivity: day.hasActivity))
                            .frame(width: 28, height: 28)

                        if day.hasActivity {
                            Image(systemName: "checkmark")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(isToday ? .white : Theme.Colors.primary)
                        } else if isToday {
                            Circle()
                                .strokeBorder(Theme.Colors.primary, lineWidth: 2)
                                .frame(width: 28, height: 28)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, Theme.Spacing.sm)
        .padding(.horizontal, Theme.Spacing.xs)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .fill(Theme.Colors.surfaceSecondary.opacity(0.5))
        )
    }

    private func dayFillColor(isToday: Bool, hasActivity: Bool) -> Color {
        if hasActivity && isToday { return Theme.Colors.primary }
        if hasActivity { return Theme.Colors.primary.opacity(0.15) }
        return .clear
    }

    private var headerBackground: some View {
        ZStack {
            RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous)
                .fill(.ultraThinMaterial)

            RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous)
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
                    lineWidth: 0.5
                )
        }
        .shadow(
            color: Theme.Shadow.medium.color,
            radius: Theme.Shadow.medium.radius,
            x: Theme.Shadow.medium.x,
            y: Theme.Shadow.medium.y
        )
    }
}

#Preview {
    SunnahProgressHeader(
        progress: 0.6,
        completedCount: 3,
        totalCount: 5,
        message: "You're doing amazing!",
        weekDays: [
            (Date(), "M", true),
            (Date(), "T", true),
            (Date(), "W", false),
            (Date(), "T", true),
            (Date(), "F", false),
            (Date(), "S", false),
            (Date(), "S", false),
        ],
        isTodayCheck: { _ in false }
    )
    .padding()
    .background(Theme.Colors.background)
}
