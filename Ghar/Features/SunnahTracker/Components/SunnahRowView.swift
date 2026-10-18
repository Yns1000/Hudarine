import SwiftUI

struct SunnahRowView: View {
    let habit: SunnahHabit
    let isCompleted: Bool
    let completionsToday: Int
    var isEditing: Bool = false
    var onToggle: () -> Void
    var onEdit: (() -> Void)?
    var onDelete: (() -> Void)?

    @State private var bounceScale: CGFloat = 1.0
    @State private var checkOpacity: Double = 0

    var body: some View {
        Button(action: isEditing ? {} : performToggle) {
            HStack(spacing: Theme.Spacing.md) {
                iconBadge
                titleSection
                Spacer()
                if isEditing {
                    editingControls
                } else {
                    trailingInfo
                    checkmarkButton
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, 14)
            .glassCard(radius: Theme.Radius.md, padding: 0)
        }
        .buttonStyle(.plain)
        .contextMenu {
            if let onEdit {
                Button(action: onEdit) {
                    Label(String(localized: "Edit", bundle: LanguageManager.bundle), systemImage: "pencil")
                }
            }
            if let onDelete {
                Button(role: .destructive, action: onDelete) {
                    Label(String(localized: "Delete", bundle: LanguageManager.bundle), systemImage: "trash")
                }
            }
        }
        .onAppear { checkOpacity = isCompleted ? 1 : 0 }
        .onChange(of: isCompleted) { _, newValue in
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                checkOpacity = newValue ? 1 : 0
            }
        }
    }

    private var iconBadge: some View {
        ZStack {
            Circle()
                .fill(
                    isCompleted
                        ? Theme.Colors.primary.opacity(0.15)
                        : Theme.Colors.surfaceSecondary
                )
                .frame(width: 42, height: 42)

            Image(systemName: "leaf.fill")
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(isCompleted ? Theme.Colors.primary : Theme.Colors.textTertiary)
                .symbolEffect(.bounce, value: isCompleted)
        }
    }

    private var titleSection: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(habit.displayTitle)
                .font(Theme.Typography.headline)
                .foregroundStyle(isCompleted ? Theme.Colors.textTertiary : Theme.Colors.textPrimary)
                .strikethrough(isCompleted, color: Theme.Colors.textTertiary)

            HStack(spacing: Theme.Spacing.xs) {
                Text(habit.frequency.label)
                    .font(Theme.Typography.caption2)
                    .foregroundStyle(Theme.Colors.primary.opacity(0.8))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Theme.Colors.primary.opacity(0.08))
                    .clipShape(Capsule())

                if habit.frequency == .weekly {
                    Text(habit.weekDayName)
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

    private var trailingInfo: some View {
        HStack(spacing: Theme.Spacing.sm) {
            if habit.frequency == .multipleTimes {
                Text("\(completionsToday)/\(habit.targetPerDay)")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(isCompleted ? Theme.Colors.primary : Theme.Colors.textSecondary)
                    .contentTransition(.numericText())
                    .animation(.spring(response: 0.3), value: completionsToday)
            }
        }
    }

    private var editingControls: some View {
        HStack(spacing: 12) {
            if let onEdit {
                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Theme.Colors.primary)
                        .frame(width: 32, height: 32)
                        .background(Theme.Colors.primary.opacity(0.1))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }
            
            if let onDelete {
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Theme.Colors.error)
                        .frame(width: 32, height: 32)
                        .background(Theme.Colors.error.opacity(0.1))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }
        }
    }
    
    private var checkmarkButton: some View {
        ZStack {
            Circle()
                .strokeBorder(
                    isCompleted ? Theme.Colors.primary : Theme.Colors.divider,
                    lineWidth: 2
                )
                .frame(width: 28, height: 28)

            Circle()
                .fill(Theme.Colors.primary)
                .frame(width: 28, height: 28)
                .opacity(checkOpacity)

            Image(systemName: "checkmark")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.white)
                .opacity(checkOpacity)
        }
        .scaleEffect(bounceScale)
    }

    private func performToggle() {
        let impactGenerator = UIImpactFeedbackGenerator(style: isCompleted ? .light : .medium)
        impactGenerator.impactOccurred()

        withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
            bounceScale = 1.25
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                bounceScale = 1.0
            }
        }

        onToggle()
    }
}
