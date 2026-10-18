import SwiftUI

struct HijriCalendarView: View {
    @State private var viewModel = HijriCalendarViewModel()
    @State private var fastingVM = FastingViewModel()
    @State private var selectedDay: HijriDay?
    @State private var showOnboarding = false
    @AppStorage("lastCalendarMode") private var lastCalendarMode: String = CalendarMode.hijri.rawValue
    @AppStorage("hasSeenHijriCalendarOnboarding") private var hasSeenHijriCalendarOnboarding = false

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Spacing.lg) {
                modePicker

                monthHeader

                subtitleView

                weekdayHeaders

                calendarGrid

                legend

                moonDisclaimer

                if !upcomingEvents.isEmpty {
                    eventsSection
                }

                if !upcomingScheduledFasts.isEmpty {
                    scheduledFastsSection
                }

                apiCredit
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.bottom, 100)
        }
        .background(
            LinearGradient(
                colors: [Theme.Colors.primaryLight.opacity(0.15), Theme.Colors.background],
                startPoint: .top,
                endPoint: .center
            )
            .ignoresSafeArea()
        )
        .navigationTitle(String(localized: "Calendar", bundle: LanguageManager.bundle))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    showOnboarding = true
                } label: {
                    Image(systemName: "info.circle")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.Colors.primary)
                        .frame(width: 34, height: 34)
                        .background(Theme.Colors.primary.opacity(0.1))
                        .clipShape(Circle())
                }
            }

            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        viewModel.goToToday()
                    }
                } label: {
                    Text("Today", bundle: LanguageManager.bundle)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.Colors.primary)
                }
            }
        }
        .onAppear {
            if !hasSeenHijriCalendarOnboarding {
                showOnboarding = true
                hasSeenHijriCalendarOnboarding = true
            }
            if let restored = CalendarMode(rawValue: lastCalendarMode), restored != viewModel.calendarMode {
                viewModel.switchMode(restored)
            }
        }
        .sheet(isPresented: $showOnboarding) {
            HijriCalendarOnboardingView()
        }
        .task {
            await viewModel.loadEvents()
        }
        .sheet(item: $selectedDay) { day in
            DayDetailSheet(day: day, fastingVM: fastingVM)
        }
    }

    private var modePicker: some View {
        Picker("Mode", selection: Binding(
            get: { viewModel.calendarMode },
            set: { newMode in
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    viewModel.switchMode(newMode)
                    selectedDay = nil
                    lastCalendarMode = newMode.rawValue
                }
            }
        )) {
            ForEach(CalendarMode.allCases, id: \.self) { mode in
                Text(mode.label).tag(mode)
            }
        }
        .pickerStyle(.segmented)
        .padding(.top, Theme.Spacing.sm)
    }

    private var monthHeader: some View {
        HStack {
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    viewModel.previousMonth()
                    selectedDay = nil
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.Colors.primary)
                    .frame(width: 36, height: 36)
                    .background(Theme.Colors.primary.opacity(0.1))
                    .clipShape(Circle())
            }

            Spacer()

            Text(viewModel.monthYearTitle)
                .font(.system(size: 20, weight: .bold, design: .serif))
                .foregroundStyle(Theme.Colors.textPrimary)

            Spacer()

            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    viewModel.nextMonth()
                    selectedDay = nil
                }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.Colors.primary)
                    .frame(width: 36, height: 36)
                    .background(Theme.Colors.primary.opacity(0.1))
                    .clipShape(Circle())
            }
        }
        .padding(.top, Theme.Spacing.xs)
    }

    private var subtitleView: some View {
        Text(viewModel.subtitle)
            .font(.system(size: 13, weight: .medium, design: .rounded))
            .foregroundStyle(Theme.Colors.textTertiary)
    }

    private var weekdayHeaders: some View {
        HStack(spacing: 4) {
            ForEach(HijriCalendarViewModel.weekdayHeaders, id: \.self) { header in
                Text(header)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.top, Theme.Spacing.sm)
    }

    private var calendarGrid: some View {
        LazyVGrid(columns: columns, spacing: 4) {
            ForEach(0..<viewModel.firstWeekdayOffset, id: \.self) { _ in
                Color.clear
                    .frame(height: 44)
            }

            ForEach(viewModel.days) { day in
                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                        selectedDay = day
                    }
                } label: {
                    HijriDayCell(
                        day: day,
                        isSelected: selectedDay == day,
                        isScheduledFast: fastingVM.isDateScheduled(day.date),
                        mode: viewModel.calendarMode
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(Theme.Spacing.sm)
        .glassCard(radius: Theme.Radius.lg, padding: 0)
    }

    private var legend: some View {
        HStack(spacing: Theme.Spacing.md) {
            legendItem(color: Theme.Colors.accentWarm, label: String(localized: "White Days", bundle: LanguageManager.bundle))
            legendItem(color: Theme.Colors.success, label: String(localized: "Mon/Thu", bundle: LanguageManager.bundle))
            legendItem(color: Theme.Colors.secondary, label: String(localized: "Event", bundle: LanguageManager.bundle), isStar: true)
            if fastingVM.daysRemaining > 0 {
                legendItem(color: Theme.Colors.primary, label: String(localized: "Scheduled", bundle: LanguageManager.bundle))
            }
        }
        .padding(.horizontal, Theme.Spacing.sm)
    }

    private func legendItem(color: Color, label: String, isStar: Bool = false) -> some View {
        HStack(spacing: 4) {
            if isStar {
                Image(systemName: "star.fill")
                    .font(.system(size: 5))
                    .foregroundStyle(color)
            } else {
                Circle()
                    .fill(color)
                    .frame(width: 6, height: 6)
            }
            Text(label)
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.Colors.textTertiary)
        }
    }

    private var moonDisclaimer: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.sm) {
            Image(systemName: "moon.haze.fill")
                .font(.system(size: 14))
                .foregroundStyle(Theme.Colors.accentWarm.opacity(0.7))
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 4) {
                Text("Estimated Dates", bundle: LanguageManager.bundle)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textSecondary)

                Text("Dates marked with ~ are based on astronomical calculations and may vary by 1-2 days depending on moon sighting. Laylat al-Qadr is sought in the odd nights of the last 10 days of Ramadan. Please refer to your local mosque.", bundle: LanguageManager.bundle)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(Theme.Spacing.md)
        .background(Theme.Colors.accentWarm.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .stroke(Theme.Colors.accentWarm.opacity(0.15), lineWidth: 1)
        )
    }

    private var upcomingEvents: [(HijriDay, String)] {
        viewModel.days
            .filter { $0.eventName != nil && Calendar.current.startOfDay(for: $0.date) >= Calendar.current.startOfDay(for: Date()) }
            .compactMap { day in
                guard let name = day.eventName else { return nil }
                return (day, name)
            }
    }

    private var eventsSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Events", bundle: LanguageManager.bundle)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.Colors.textPrimary)
                .padding(.leading, 4)

            ForEach(upcomingEvents, id: \.0.id) { day, name in
                Button {
                    selectedDay = day
                } label: {
                    HStack(spacing: Theme.Spacing.sm) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.Colors.accentWarm)

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 4) {
                                Text(String(localized: String.LocalizationValue(name), bundle: LanguageManager.bundle))
                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Theme.Colors.textPrimary)

                                if day.isMoonDependent {
                                    Text("~")
                                        .font(.system(size: 12, weight: .bold, design: .rounded))
                                        .foregroundStyle(Theme.Colors.accentWarm)
                                }
                            }

                            Text("\(day.hijriDay) \(HijriCalendarViewModel.hijriMonthNames[day.hijriMonth - 1])")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(Theme.Colors.textTertiary)
                        }

                        Spacer()

                        VStack(alignment: .trailing, spacing: 2) {
                            Text(formattedGregorian(day.date))
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(Theme.Colors.textTertiary)

                            if day.hijriMonth == 9 && [21, 23, 25, 27, 29].contains(day.hijriDay) {
                                Text(String(localized: "odd nights", bundle: LanguageManager.bundle))
                                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Theme.Colors.accentWarm.opacity(0.8))
                            } else if day.isMoonDependent {
                                Text(String(localized: "± 1-2 days", bundle: LanguageManager.bundle))
                                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Theme.Colors.accentWarm.opacity(0.8))
                            }
                        }
                    }
                    .padding(Theme.Spacing.md)
                    .glassCard(radius: Theme.Radius.md, padding: 0)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var upcomingScheduledFasts: [Date] {
        fastingVM.scheduledFasts
            .filter { Calendar.current.startOfDay(for: $0) >= Calendar.current.startOfDay(for: Date()) }
            .sorted()
    }

    private var scheduledFastsSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text(String(localized: "Scheduled Fasts", bundle: LanguageManager.bundle))
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.Colors.textPrimary)
                .padding(.leading, 4)

            ForEach(upcomingScheduledFasts, id: \.self) { date in
                HStack(spacing: Theme.Spacing.sm) {
                    Image(systemName: "calendar.badge.clock")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.Colors.primary)

                    Text(formattedGregorian(date))
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.Colors.textPrimary)

                    Spacer()

                    Button {
                        withAnimation {
                            fastingVM.unscheduleFast(on: date)
                        }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(Theme.Colors.textTertiary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(Theme.Spacing.md)
                .glassCard(radius: Theme.Radius.md, padding: 0)
            }
        }
    }

    private var apiCredit: some View {
        HStack(spacing: 4) {
            Image(systemName: "heart.fill")
                .font(.system(size: 8))
                .foregroundStyle(Theme.Colors.textTertiary.opacity(0.5))

            Text(String(localized: "Islamic events powered by", bundle: LanguageManager.bundle))
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.Colors.textTertiary.opacity(0.5))

            Link("Al Adhan API", destination: URL(string: "https://aladhan.com")!)
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.Colors.primary.opacity(0.6))
        }
        .padding(.top, Theme.Spacing.sm)
    }

    private func formattedGregorian(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d MMM yyyy"
        formatter.locale = LanguageManager.locale
        return formatter.string(from: date)
    }
}
