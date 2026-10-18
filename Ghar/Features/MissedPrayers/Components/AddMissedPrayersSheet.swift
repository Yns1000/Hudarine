import SwiftUI

enum AddMode: String, CaseIterable {
    case days = "Days"
    case dates = "Date Range"

    var label: String {
        switch self {
        case .days: return String(localized: "Days", bundle: LanguageManager.bundle)
        case .dates: return String(localized: "Date Range", bundle: LanguageManager.bundle)
        }
    }
}

struct AddMissedPrayersSheet: View {
    @Bindable var viewModel: MissedPrayersViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var mode: AddMode = .days
    @State private var daysText = ""
    @State private var startDate = Date()
    @State private var endDate = Date()

    private var computedDays: Int {
        switch mode {
        case .days:
            return Int(daysText) ?? 0
        case .dates:
            let calendar = Calendar.current
            let components = calendar.dateComponents([.day], from: calendar.startOfDay(for: startDate), to: calendar.startOfDay(for: endDate))
            return max(0, (components.day ?? 0) + 1)
        }
    }

    private var isValid: Bool {
        computedDays > 0
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Spacing.xl) {
                    ZStack {
                        Circle()
                            .fill(Theme.Colors.accentWarm.opacity(0.1))
                            .frame(width: 100, height: 100)

                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 44, weight: .light))
                            .foregroundStyle(Theme.Colors.accentWarm)
                    }
                    .padding(.top, Theme.Spacing.lg)

                    Picker("Mode", selection: $mode) {
                        ForEach(AddMode.allCases, id: \.self) { m in
                            Text(m.label).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, Theme.Spacing.xl)

                    if mode == .days {
                        daysInputSection
                    } else {
                        dateRangeSection
                    }

                    if isValid {
                        VStack(spacing: 4) {
                            Text("\(computedDays) \(computedDays == 1 ? "day" : "days")")
                                .font(.system(size: 28, weight: .bold, design: .rounded))
                                .foregroundStyle(Theme.Colors.accentWarm)

                            Text("\(computedDays * 5) \(computedDays * 5 == 1 ? "prayer" : "prayers") will be added")
                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                .foregroundStyle(Theme.Colors.textTertiary)
                        }
                        .transition(.opacity.combined(with: .scale(scale: 0.95)))
                    }

                    womenWarning

                    Button {
                        withAnimation {
                            if mode == .days {
                                viewModel.addDays(computedDays)
                            } else {
                                viewModel.addPrayersByDateRange(startDate: startDate, endDate: endDate)
                            }
                            dismiss()
                        }
                    } label: {
                        Text("Add Prayers", bundle: LanguageManager.bundle)
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [Theme.Colors.accentWarm, Theme.Colors.secondary],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                            )
                    }
                    .disabled(!isValid)
                    .opacity(isValid ? 1 : 0.5)
                    .padding(.horizontal, Theme.Spacing.xl)
                }
                .padding(.bottom, Theme.Spacing.xxl)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.Colors.background)
            .navigationTitle(String(localized: "Add Prayers", bundle: LanguageManager.bundle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(String(localized: "Cancel", bundle: LanguageManager.bundle)) { dismiss() }
                        .foregroundStyle(Theme.Colors.primary)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button(String(localized: "OK", bundle: LanguageManager.bundle)) {
                        UIApplication.shared.sendAction(
                            #selector(UIResponder.resignFirstResponder),
                            to: nil, from: nil, for: nil
                        )
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.Colors.primary)
                }
            }
            .animation(.easeInOut(duration: 0.2), value: mode)
            .animation(.easeInOut(duration: 0.2), value: isValid)
        }
    }

    private var womenWarning: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 14))
                .foregroundStyle(Theme.Colors.accentWarm)
                .padding(.top, 1)

            Text("Women should not count menstruation days, as prayers missed during that period do not need to be made up.", bundle: LanguageManager.bundle)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.Colors.textSecondary)
        }
        .padding(Theme.Spacing.md)
        .background(Theme.Colors.accentWarm.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .strokeBorder(Theme.Colors.accentWarm.opacity(0.15), lineWidth: 0.5)
        )
        .padding(.horizontal, Theme.Spacing.xl)
    }

    private var daysInputSection: some View {
        HStack {
            Image(systemName: "calendar")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Theme.Colors.textTertiary)

            TextField(String(localized: "Number of days", bundle: LanguageManager.bundle), text: $daysText)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Theme.Colors.textPrimary)
                .keyboardType(.numberPad)
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 14)
        .glassCard(radius: Theme.Radius.md, padding: 0)
        .padding(.horizontal, Theme.Spacing.xl)
    }

    private var dateRangeSection: some View {
        VStack(spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Start Date", bundle: LanguageManager.bundle)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary)

                DatePicker("", selection: $startDate, in: ...Date(), displayedComponents: .date)
                    .datePickerStyle(.compact)
                    .labelsHidden()
                    .tint(Theme.Colors.primary)
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, 12)
            .glassCard(radius: Theme.Radius.md, padding: 0)

            VStack(alignment: .leading, spacing: 6) {
                Text("End Date", bundle: LanguageManager.bundle)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary)

                DatePicker("", selection: $endDate, in: ...Date(), displayedComponents: .date)
                    .datePickerStyle(.compact)
                    .labelsHidden()
                    .tint(Theme.Colors.primary)
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, 12)
            .glassCard(radius: Theme.Radius.md, padding: 0)
        }
        .padding(.horizontal, Theme.Spacing.xl)
    }
}
