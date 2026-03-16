import SwiftUI

struct AssetInputRow: View {
    let assetType: AssetType
    @Binding var amount: Double
    let currency: String

    @State private var textValue: String = ""
    @FocusState private var isFocused: Bool

    private var tint: Color { Color(hex: assetType.tintColor) }
    private var isMetal: Bool { assetType == .gold || assetType == .silver }

    var body: some View {
        HStack(spacing: Theme.Spacing.md) {
            iconBadge
            labelColumn
            Spacer(minLength: 8)
            inputField
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 12)
        .background(rowBackground)
        .onAppear {
            textValue = amount > 0 ? String(format: "%.2f", amount) : ""
        }
    }

    private var iconBadge: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(tint.opacity(0.12))

            Image(systemName: assetType.icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(tint)
        }
        .frame(width: 42, height: 42)
    }

    private var labelColumn: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(assetType.label)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Theme.Colors.textPrimary)

            if assetType == .debt {
                Text("Subtracted from total")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Theme.Colors.error.opacity(0.7))
            } else if isMetal {
                Text("Enter in grams")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }
        }
    }

    private var inputField: some View {
        HStack(spacing: 2) {
            if !isMetal {
                Text(currency)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }

            TextField("0", text: $textValue)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.Colors.textPrimary)
                .frame(minWidth: 60, maxWidth: 90)
                .focused($isFocused)
                .submitLabel(.done)
                .onChange(of: textValue) { _, newValue in
                    let sanitized = newValue.replacingOccurrences(of: ",", with: ".")
                    if let parsed = Double(sanitized) {
                        amount = parsed
                    } else if newValue.isEmpty {
                        amount = 0
                    }
                }

            if isMetal {
                Text("g")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(isFocused ? tint.opacity(0.06) : Theme.Colors.surfaceSecondary.opacity(0.6))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(isFocused ? tint.opacity(0.3) : .clear, lineWidth: 1.5)
        )
        .animation(.easeInOut(duration: 0.2), value: isFocused)
    }

    private var rowBackground: some View {
        ZStack {
            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .fill(.ultraThinMaterial)

            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Theme.Colors.glassBorderBright,
                            Theme.Colors.glassBorderFaint,
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.5
                )
        }
    }
}
