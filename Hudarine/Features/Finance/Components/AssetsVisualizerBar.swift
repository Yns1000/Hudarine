import SwiftUI

struct AssetsVisualizerBar: View {
    let entries: [FinanceEntry]
    let viewModel: FinanceViewModel
    
    private var validAssets: [(type: AssetType, value: Double)] {
        entries
            .filter { $0.type != .debt && $0.amount > 0 }
            .map { ($0.type, viewModel.valueInCurrency(for: $0)) }
            .sorted { $0.value > $1.value }
    }
    
    private var totalValue: Double {
        validAssets.reduce(0) { $0 + $1.value }
    }

    var body: some View {
        VStack(spacing: 8) {
            GeometryReader { geo in
                HStack(spacing: 2) {
                    if validAssets.isEmpty {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Theme.Colors.surfaceSecondary.opacity(0.5))
                    } else {
                        ForEach(validAssets.indices, id: \.self) { index in
                            let asset = validAssets[index]
                            let proportion = asset.value / totalValue
                            let width = Swift.max(geo.size.width * proportion - 2, 4)
                            
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Color(hex: asset.type.tintColor))
                                .frame(width: width)
                        }
                    }
                }
            }
            .frame(height: 12)
            
            if !validAssets.isEmpty {
                HStack(spacing: Theme.Spacing.md) {
                    ForEach(validAssets.prefix(3).indices, id: \.self) { index in
                        let asset = validAssets[index]
                        let proportion = Int((asset.value / totalValue) * 100)
                        
                        HStack(spacing: 4) {
                            Circle()
                                .fill(Color(hex: asset.type.tintColor))
                                .frame(width: 6, height: 6)
                            
                            Text("\(asset.type.label) \(proportion)%")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(Theme.Colors.textTertiary)
                        }
                    }
                    if validAssets.count > 3 {
                        Text("...")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Theme.Colors.textTertiary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.horizontal, 4)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: totalValue)
    }
}
