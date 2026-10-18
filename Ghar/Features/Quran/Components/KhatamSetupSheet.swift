import SwiftUI

struct KhatamSetupSheet: View {
    let khatamVM: KhatamViewModel
    var isEditing: Bool = false
    @Environment(\.dismiss) private var dismiss

    @State private var selectedPreset: Int? = 30
    @State private var customDays: Int = 60

    private var presets: [(label: String, days: Int, icon: String)] {
        [
            (String(localized: "30 Days", bundle: LanguageManager.bundle), 30, "bolt.fill"),
            (String(localized: "60 Days", bundle: LanguageManager.bundle), 60, "book.fill"),
            (String(localized: "90 Days", bundle: LanguageManager.bundle), 90, "leaf.fill"),
            (String(localized: "1 Year", bundle: LanguageManager.bundle), 365, "calendar"),
        ]
    }

    var body: some View {
        VStack(spacing: Theme.Spacing.lg) {
            VStack(spacing: 4) {
                Text(isEditing
                    ? String(localized: "Edit Khatam", bundle: LanguageManager.bundle)
                    : String(localized: "Start a Khatam", bundle: LanguageManager.bundle))
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text(isEditing
                     ? String(localized: "Adjust your target duration", bundle: LanguageManager.bundle)
                     : String(localized: "Choose how long you'd like to complete the Quran", bundle: LanguageManager.bundle))
                    .font(.system(size: 14, weight: .regular))
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }

            if isEditing, let plan = khatamVM.activePlan {
                currentProgressBanner(plan)
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Theme.Spacing.sm) {
                ForEach(presets, id: \.days) { preset in
                    presetButton(preset)
                }
            }

            dailyTargetPreview

            Button {
                let days = selectedPreset ?? customDays
                if isEditing {
                    khatamVM.updatePlan(durationDays: days)
                } else {
                    khatamVM.createPlan(durationDays: days)
                }
                dismiss()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: isEditing ? "arrow.triangle.2.circlepath" : "checkmark.circle.fill")
                        .font(.system(size: 16, weight: .bold))
                    Text(isEditing
                        ? String(localized: "Update Plan", bundle: LanguageManager.bundle)
                        : String(localized: "Start Journey", bundle: LanguageManager.bundle))
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                        .fill(Theme.Colors.primary)
                )
                .shadow(color: Theme.Colors.primary.opacity(0.3), radius: 12, x: 0, y: 6)
            }

            if isEditing {
                HStack(spacing: Theme.Spacing.md) {
                    Button {
                        khatamVM.resetProgress()
                        dismiss()
                    } label: {
                        Text("Reset Progress", bundle: LanguageManager.bundle)
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.Colors.warning)
                    }

                    Text("•")
                        .foregroundStyle(Theme.Colors.textTertiary)

                    Button {
                        khatamVM.deletePlan()
                        dismiss()
                    } label: {
                        Text("Delete Plan", bundle: LanguageManager.bundle)
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.Colors.error)
                    }
                }
                .padding(.top, Theme.Spacing.xs)
            }
        }
        .padding(.horizontal, Theme.Spacing.lg)
        .padding(.top, Theme.Spacing.lg)
        .padding(.bottom, Theme.Spacing.xl)
        .onAppear {
            if isEditing, let plan = khatamVM.activePlan {
                let remaining = plan.daysRemaining
                let closest = presets.min(by: { abs($0.days - remaining) < abs($1.days - remaining) })
                if let closest, abs(closest.days - remaining) <= 5 {
                    selectedPreset = closest.days
                } else {
                    selectedPreset = nil
                    customDays = max(remaining, 7)
                }
            }
        }
    }

    private func currentProgressBanner(_ plan: KhatamPlan) -> some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "chart.bar.fill")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.Colors.primary)

            Text("\(plan.ayahsRead) \(String(localized: "ayahs read", bundle: LanguageManager.bundle))")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.Colors.textPrimary)

            Text("•")
                .foregroundStyle(Theme.Colors.textTertiary)

            Text("\(plan.percentComplete)% \(String(localized: "complete", bundle: LanguageManager.bundle))")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.Colors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Theme.Colors.primary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))
    }

    private func presetButton(_ preset: (label: String, days: Int, icon: String)) -> some View {
        let isSelected = selectedPreset == preset.days

        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                selectedPreset = preset.days
            }
        } label: {
            VStack(spacing: 6) {
                Image(systemName: preset.icon)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(isSelected ? Theme.Colors.primary : Theme.Colors.textSecondary)

                Text(preset.label)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(isSelected ? Theme.Colors.textPrimary : Theme.Colors.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                        .fill(Color(UIColor.secondarySystemGroupedBackground))
                    if isSelected {
                        RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                            .fill(Theme.Colors.primary.opacity(0.1))
                    }
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                    .strokeBorder(
                        isSelected ? Theme.Colors.primary.opacity(0.4) : Theme.Colors.glassBorderMid,
                        lineWidth: isSelected ? 1.5 : 0.5
                    )
            }
        }
    }

    private var dailyTargetPreview: some View {
        let days = selectedPreset ?? customDays
        let remainingAyahs = isEditing ? (khatamVM.activePlan?.remainingAyahs ?? KhatamPlan.totalAyahs) : KhatamPlan.totalAyahs
        let daily = max(Int(ceil(Double(remainingAyahs) / Double(days))), 1)

        return HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "target")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.Colors.primary)

            Text("~\(daily) \(String(localized: "ayahs/day", bundle: LanguageManager.bundle))")
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.Colors.textPrimary)

            Text("•")
                .foregroundStyle(Theme.Colors.textTertiary)

            Text("\(remainingAyahs) \(String(localized: "ayahs remaining", bundle: LanguageManager.bundle))")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.Colors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Theme.Colors.surfaceSecondary)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))
    }
}
