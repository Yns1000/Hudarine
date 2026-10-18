import SwiftUI

struct TajweedGuideSheet: View {
    @State private var expandedRule: TajweedRule?

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Spacing.sm) {
                    ForEach(TajweedRule.allCases, id: \.self) { rule in
                        ruleRow(rule)
                    }
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.top, Theme.Spacing.md)
                .padding(.bottom, Theme.Spacing.xxl)
            }
            .background(Theme.Colors.background)
            .navigationTitle(String(localized: "Tajweed Guide", bundle: LanguageManager.bundle))
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func ruleRow(_ rule: TajweedRule) -> some View {
        let isExpanded = expandedRule == rule
        
        return VStack(spacing: 0) {
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    expandedRule = isExpanded ? nil : rule
                }
            } label: {
                HStack(spacing: Theme.Spacing.md) {
                    Circle()
                        .fill(rule.color)
                        .frame(width: 24, height: 24)
                        .shadow(color: rule.color.opacity(0.4), radius: 4, x: 0, y: 2)

                    Text(rule.displayName)
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.textPrimary)

                    Spacer()

                    Text(rule.rawValue.uppercased())
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(Theme.Colors.textTertiary)
                    
                    Image(systemName: "chevron.right")
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .foregroundStyle(Theme.Colors.textTertiary)
                        .font(.system(size: 14, weight: .semibold))
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.vertical, 16)
                .contentShape(Rectangle())
            }

            if isExpanded {
                Text(rule.ruleDescription)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .lineSpacing(5)
                    .multilineTextAlignment(.leading)
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.bottom, 16)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .background {
            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
        }
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .strokeBorder(isExpanded ? rule.color.opacity(0.3) : Color.clear, lineWidth: 1)
        )
    }
}
