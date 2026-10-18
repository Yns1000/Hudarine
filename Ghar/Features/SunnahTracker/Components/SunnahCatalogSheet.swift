import SwiftUI

struct SunnahCatalogSheet: View {
    @Environment(\.dismiss) private var dismiss

    let groupedCatalog: [(key: String, items: [SunnahHabitSeed])]
    var onAddSelected: ([SunnahHabitSeed]) -> Void

    @State private var selectedIds: Set<String> = []

    private var selectedCount: Int { selectedIds.count }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: Theme.Spacing.lg) {
                        headerBanner

                        ForEach(groupedCatalog, id: \.key) { section in
                            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                                HStack(spacing: Theme.Spacing.sm) {
                                    Image(systemName: sectionIcon(for: section.key))
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(Theme.Colors.primary)

                                    Text(SunnahViewModel.localizedCategory(section.key))
                                        .font(Theme.Typography.callout)
                                        .foregroundStyle(Theme.Colors.textSecondary)

                                    Spacer()

                                    Text("\(section.items.count)")
                                        .font(Theme.Typography.caption2)
                                        .foregroundStyle(Theme.Colors.textTertiary)
                                }

                                ForEach(section.items) { seed in
                                    catalogRow(seed: seed)
                                }
                            }
                        }
                    }
                    .padding(Theme.Spacing.md)
                    .padding(.bottom, 110)
                }
                .background(Theme.Colors.background.ignoresSafeArea())

                confirmFooter
            }
            .navigationTitle(String(localized: "Sunnah Library", bundle: LanguageManager.bundle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Cancel", bundle: LanguageManager.bundle)) { dismiss() }
                        .foregroundStyle(Theme.Colors.textSecondary)
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Theme.Radius.xl)
    }

    private var headerBanner: some View {
        VStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "books.vertical.fill")
                .font(.system(size: 32))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Theme.Colors.primary, Theme.Colors.primaryLight],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Text("Choose sunnahs you'd like to track", bundle: LanguageManager.bundle)
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.textPrimary)
                .multilineTextAlignment(.center)

            Text("You can always add more later", bundle: LanguageManager.bundle)
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.textTertiary)
        }
        .padding(.vertical, Theme.Spacing.md)
    }

    private func catalogRow(seed: SunnahHabitSeed) -> some View {
        let isSelected = selectedIds.contains(seed.id)

        return Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                if isSelected { selectedIds.remove(seed.id) }
                else { selectedIds.insert(seed.id) }
            }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            HStack(spacing: Theme.Spacing.md) {
                ZStack {
                    Circle()
                        .fill(isSelected ? Theme.Colors.primary.opacity(0.15) : Theme.Colors.surfaceSecondary)
                        .frame(width: 40, height: 40)

                    Image(systemName: "leaf.fill")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(isSelected ? Theme.Colors.primary : Theme.Colors.textTertiary)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(seed.displayTitle)
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.textPrimary)

                    HStack(spacing: Theme.Spacing.xs) {
                        Text(seed.parsedFrequency.label)
                            .font(Theme.Typography.caption2)
                            .foregroundStyle(Theme.Colors.primary.opacity(0.8))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Theme.Colors.primary.opacity(0.08))
                            .clipShape(Capsule())

                        if seed.parsedFrequency == .multipleTimes {
                            Text("×\(seed.targetPerDay)")
                                .font(Theme.Typography.caption2)
                                .foregroundStyle(Theme.Colors.textTertiary)
                        }

                        if seed.parsedFrequency == .weekly, let day = seed.weekDay {
                            let symbols = Calendar.current.shortWeekdaySymbols
                            if day >= 1, day <= 7 {
                                Text(symbols[day - 1])
                                    .font(Theme.Typography.caption2)
                                    .foregroundStyle(Theme.Colors.secondary)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Theme.Colors.secondary.opacity(0.1))
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }

                Spacer()

                ZStack {
                    Circle()
                        .strokeBorder(isSelected ? Theme.Colors.primary : Theme.Colors.divider, lineWidth: 2)
                        .frame(width: 26, height: 26)

                    if isSelected {
                        Circle()
                            .fill(Theme.Colors.primary)
                            .frame(width: 26, height: 26)

                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, 12)
            .glassCard(radius: Theme.Radius.md, padding: 0)
        }
        .buttonStyle(.plain)
    }

    private var confirmFooter: some View {
        VStack(spacing: 0) {
            LinearGradient(
                colors: [Theme.Colors.background.opacity(0), Theme.Colors.background],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 30)

            VStack(spacing: 0) {
                Button {
                    let allItems = groupedCatalog.flatMap(\.items)
                    let selected = allItems.filter { selectedIds.contains($0.id) }
                    onAddSelected(selected)
                    dismiss()
                } label: {
                    HStack(spacing: Theme.Spacing.sm) {
                        Image(systemName: selectedCount == 0 ? "plus.circle" : "plus.circle.fill")
                            .font(.system(size: 18, weight: .medium))

                        Text(selectedCount == 0 ? String(localized: "Select sunnahs", bundle: LanguageManager.bundle) : "\(String(localized: "Add", bundle: LanguageManager.bundle)) \(selectedCount)")
                            .font(Theme.Typography.headline)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                            .fill(
                                selectedCount == 0
                                    ? Theme.Colors.textTertiary
                                    : Theme.Colors.primary
                            )
                    )
                    .shadow(
                        color: selectedCount > 0 ? Theme.Colors.primary.opacity(0.3) : .clear,
                        radius: 12, x: 0, y: 6
                    )
                }
                .disabled(selectedCount == 0)
                .animation(.spring(response: 0.3), value: selectedCount)
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.bottom, Theme.Spacing.lg)
            }
            .background(Theme.Colors.background)
        }
    }

    private func sectionIcon(for category: String) -> String {
        switch category {
        case "Morning": return "sunrise.fill"
        case "Prayer": return "figure.mind.and.body"
        case "Dhikr": return "hand.raised.fill"
        case "Behaviour": return "heart.fill"
        case "Night": return "moon.stars.fill"
        case "Weekly": return "calendar"
        default: return "circle.fill"
        }
    }
}
