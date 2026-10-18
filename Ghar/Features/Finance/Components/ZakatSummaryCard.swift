import SwiftUI

struct ZakatSummaryCard: View {
    let netWealth: Double
    let nisabThreshold: Double
    let isAboveNisab: Bool
    let zakatDue: Double
    let zakatMonthly: Double
    let currency: String
    let isLoading: Bool

    var body: some View {
        VStack(spacing: 0) {
            topSection
            bottomSection
        }
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous))
        .background(cardBackground)
    }

    private var topSection: some View {
        VStack(spacing: Theme.Spacing.md) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Zakat Al-Mal", bundle: LanguageManager.bundle)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .textCase(.uppercase)
                        .tracking(1.2)
                        .foregroundStyle(Theme.Colors.textTertiary)

                    Text("Based on current gold price", bundle: LanguageManager.bundle)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.textTertiary.opacity(0.7))
                }

                Spacer()

                nisabBadge
            }

            VStack(spacing: 6) {
                Text(formatAmount(netWealth))
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .contentTransition(.numericText(value: netWealth))
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: netWealth)

                Text("Net Wealth", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Theme.Spacing.sm)

            if nisabThreshold > 0 {
                progressBar
            }
        }
        .padding(Theme.Spacing.lg)
    }

    private var progressBar: some View {
        VStack(spacing: 6) {
            let progress = max(0.0, min(netWealth / max(nisabThreshold, 1), 1.0))
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(Theme.Colors.surfaceSecondary)
                    .frame(height: 6)

                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: isAboveNisab
                                ? [Theme.Colors.accentWarm, Theme.Colors.secondary]
                                : [Theme.Colors.primary, Theme.Colors.primaryLight],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(height: 6)
                    .scaleEffect(x: progress, y: 1, anchor: .leading)
                    .animation(.spring(response: 0.6, dampingFraction: 0.8), value: progress)
            }

            HStack {
                Text("\(currency)0")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary)
                Spacer()
                Text("Nisab \(formatCompact(nisabThreshold))")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(isAboveNisab ? Theme.Colors.accentWarm : Theme.Colors.textTertiary)
            }
        }
    }

    private var bottomSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Annual Zakat", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textTertiary)

                Text(isAboveNisab ? String(localized: "2.5%% of net wealth", bundle: LanguageManager.bundle) : String(localized: "Nisab not reached", bundle: LanguageManager.bundle))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Theme.Colors.textTertiary.opacity(0.7))
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(formatAmount(zakatDue))
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(isAboveNisab ? Theme.Colors.accentWarm : Theme.Colors.textTertiary)
                    .contentTransition(.numericText(value: zakatDue))
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: zakatDue)

                if isAboveNisab {
                    Text("\(formatAmount(zakatMonthly)) / month")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.Colors.accentWarm.opacity(0.7))
                }
            }
        }
        .padding(.horizontal, Theme.Spacing.lg)
        .padding(.vertical, Theme.Spacing.md)
        .background(
            isAboveNisab
                ? Theme.Colors.accentWarm.opacity(0.06)
                : Theme.Colors.surfaceSecondary.opacity(0.3)
        )
    }

    private var nisabBadge: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(isAboveNisab ? Theme.Colors.accentWarm : Theme.Colors.success)
                .frame(width: 7, height: 7)

            Text(isAboveNisab ? "Nisab ✓" : String(localized: "Below Nisab", bundle: LanguageManager.bundle))
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(isAboveNisab ? Theme.Colors.accentWarm : Theme.Colors.success)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(
            (isAboveNisab ? Theme.Colors.accentWarm : Theme.Colors.success).opacity(0.1)
        )
        .clipShape(Capsule())
    }

    private func formatAmount(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencySymbol = currency
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        return formatter.string(from: NSNumber(value: value)) ?? "\(currency)0.00"
    }

    private func formatCompact(_ value: Double) -> String {
        if value >= 1000 {
            return String(format: "%@%.0fk", currency, value / 1000)
        }
        return String(format: "%@%.0f", currency, value)
    }

    @Environment(\.colorScheme) private var colorScheme

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous)
            .fill(Color(UIColor.secondarySystemGroupedBackground))
            .shadow(
                color: colorScheme == .light
                    ? .black.opacity(0.08)
                    : .black.opacity(0.25),
                radius: colorScheme == .light ? 10 : 8,
                x: 0,
                y: colorScheme == .light ? 4 : 2
            )
    }
}
