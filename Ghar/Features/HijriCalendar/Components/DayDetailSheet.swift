import SwiftUI

struct DayDetailSheet: View {
    let day: HijriDay
    @Environment(\.dismiss) private var dismiss
    var fastingVM: FastingViewModel
    @State private var showConfirmation = false
    @State private var isScheduled: Bool
    @State private var sheetHeight: CGFloat = 340

    init(day: HijriDay, fastingVM: FastingViewModel) {
        self.day = day
        self.fastingVM = fastingVM
        _isScheduled = State(initialValue: fastingVM.isDateScheduled(day.date))
    }

    private var gregorianFormatted: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        formatter.locale = LanguageManager.locale
        return formatter.string(from: day.date)
    }

    private var hijriFormatted: String {
        "\(day.hijriDay) \(HijriCalendarViewModel.hijriMonthNames[day.hijriMonth - 1]) \(day.hijriYear)"
    }

    private var isLaylatAlQadr: Bool {
        day.hijriMonth == 9 && [21, 23, 25, 27, 29].contains(day.hijriDay)
    }

    private var isFuture: Bool {
        Calendar.current.startOfDay(for: day.date) >= Calendar.current.startOfDay(for: Date())
    }

    var body: some View {
        VStack(spacing: Theme.Spacing.lg) {
            dateHeader

            if let event = day.eventName {
                eventBanner(event)

                if isLaylatAlQadr {
                    laylatAlQadrInfo
                } else if day.isMoonDependent {
                    moonWarning
                }
            }

            if day.isWhiteDay {
                infoCard(
                    icon: "circle.fill",
                    color: Theme.Colors.accentWarm,
                    title: String(localized: "White Day", bundle: LanguageManager.bundle),
                    text: String(localized: "The 13th, 14th and 15th of each Hijri month. The Prophet ﷺ used to fast these three days every month.", bundle: LanguageManager.bundle)
                )
            }

            if day.isSunnahFastingDay {
                let isMonday = Calendar.current.component(.weekday, from: day.date) == 2
                let fastTitle = isMonday
                    ? String(localized: "Monday Fast", bundle: LanguageManager.bundle)
                    : String(localized: "Thursday Fast", bundle: LanguageManager.bundle)
                infoCard(
                    icon: "leaf.fill",
                    color: Theme.Colors.success,
                    title: fastTitle,
                    text: String(localized: "The Prophet ﷺ used to fast on Mondays and Thursdays.", bundle: LanguageManager.bundle)
                )
            }

            if isFuture && fastingVM.daysRemaining > 0 {
                scheduleButton
            }
        }
        .frame(maxWidth: .infinity)
        .padding(Theme.Spacing.lg)
        .background(
            GeometryReader { geometry in
                Color.clear
                    .onAppear { sheetHeight = geometry.size.height + 24 }
                    .onChange(of: geometry.size.height) { _, newHeight in
                        sheetHeight = newHeight + 24
                    }
            }
        )
        .presentationDetents([.height(sheetHeight)])
        .presentationDragIndicator(.visible)
    }

    private var dateHeader: some View {
        VStack(spacing: Theme.Spacing.xs) {
            Text("\(day.hijriDay)")
                .font(.system(size: 48, weight: .bold, design: .rounded))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Theme.Colors.primary, Theme.Colors.secondary],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Text(hijriFormatted)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.Colors.textPrimary)

            Text(gregorianFormatted)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.Colors.textTertiary)
        }
    }

    private func eventBanner(_ name: String) -> some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "star.fill")
                .font(.system(size: 16))
                .foregroundStyle(Theme.Colors.accentWarm)

            Text(String(localized: String.LocalizationValue(name), bundle: LanguageManager.bundle))
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.Colors.textPrimary)

            Spacer()
        }
        .padding(Theme.Spacing.md)
        .background(
            LinearGradient(
                colors: [Theme.Colors.accentWarm.opacity(0.15), Theme.Colors.accentWarm.opacity(0.05)],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .stroke(Theme.Colors.accentWarm.opacity(0.3), lineWidth: 1)
        )
    }

    private var laylatAlQadrInfo: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            HStack(spacing: Theme.Spacing.sm) {

                Text("Night of Decree", bundle: LanguageManager.bundle)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)
            }

            Text("Laylat al-Qadr is sought in the odd nights of the last 10 days of Ramadan (21, 23, 25, 27, 29). Its exact date is known only to Allah ﷻ.", bundle: LanguageManager.bundle)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.Colors.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Theme.Spacing.md)
        .background(
            LinearGradient(
                colors: [Theme.Colors.accentWarm.opacity(0.1), Theme.Colors.secondary.opacity(0.05)],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .stroke(Theme.Colors.accentWarm.opacity(0.2), lineWidth: 1)
        )
    }

    private var moonWarning: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "moon.haze.fill")
                .font(.system(size: 12))
                .foregroundStyle(Theme.Colors.accentWarm)

            Text("Estimated date (± 1-2 days), depends on moon sighting. Please refer to your local mosque.", bundle: LanguageManager.bundle)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.Colors.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Theme.Spacing.sm)
        .background(Theme.Colors.accentWarm.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))
    }

    private func infoCard(icon: String, color: Color, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: Theme.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 10))
                .foregroundStyle(color)
                .padding(.top, 4)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text(text)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
        }
        .padding(Theme.Spacing.md)
        .glassCard(radius: Theme.Radius.md, padding: 0)
    }

    private var scheduleButton: some View {
        Button {
            if isScheduled {
                fastingVM.unscheduleFast(on: day.date)
                isScheduled = false
            } else {
                fastingVM.scheduleFast(on: day.date)
                isScheduled = true
                showConfirmation = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                    showConfirmation = false
                }
            }
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        } label: {
            HStack(spacing: Theme.Spacing.sm) {
                Image(systemName: isScheduled ? "checkmark.circle.fill" : "calendar.badge.plus")
                    .font(.system(size: 16, weight: .semibold))

                Text(isScheduled
                    ? String(localized: "Fast Scheduled", bundle: LanguageManager.bundle)
                    : String(localized: "Schedule a Make-up Fast", bundle: LanguageManager.bundle))
                    .font(.system(size: 15, weight: .bold, design: .rounded))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                LinearGradient(
                    colors: isScheduled
                        ? [Theme.Colors.success, Theme.Colors.success.opacity(0.8)]
                        : [Theme.Colors.primary, Theme.Colors.secondary],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
            .shadow(color: (isScheduled ? Theme.Colors.success : Theme.Colors.primary).opacity(0.3), radius: 10, y: 5)
        }
        .buttonStyle(.plain)
        .overlay(
            Group {
                if showConfirmation {
                    Text("\(String(localized: "Scheduled for", bundle: LanguageManager.bundle)) \(gregorianFormatted) !")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.Colors.success)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
            }
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: showConfirmation),
            alignment: .bottom
        )
    }
}
