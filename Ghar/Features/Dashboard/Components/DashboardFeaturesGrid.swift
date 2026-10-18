import SwiftUI

struct DashboardFeaturesGrid: View {
    let viewModel: DashboardViewModel
    @Binding var selectedTab: Tab
    @State private var showReorderSheet = false

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16),
    ]

    var body: some View {
        VStack(spacing: Theme.Spacing.md) {
            HStack {
                Text("All Features", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.title2)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Spacer()

                Button {
                    showReorderSheet = true
                } label: {
                    Text("Edit", bundle: LanguageManager.bundle)
                        .font(Theme.Typography.callout)
                        .foregroundStyle(Theme.Colors.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Theme.Colors.primary.opacity(0.1))
                        .clipShape(Capsule())
                }
            }

            LazyVGrid(columns: columns, spacing: Theme.Spacing.md) {
                ForEach(viewModel.features) { feature in
                    featureCell(feature)
                }
            }
        }
        .sheet(isPresented: $showReorderSheet) {
            FeatureReorderSheet(viewModel: viewModel)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
    }

    @ViewBuilder
    private func featureCell(_ feature: DashboardViewModel.Feature) -> some View {
        if feature.isComingSoon {
            NavigationLink(value: feature.destination) {
                featureCard(feature)
                    .overlay(alignment: .topTrailing) {
                        Text("Soon", bundle: LanguageManager.bundle)
                            .font(.system(size: 8, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(
                                Capsule()
                                    .fill(Theme.Colors.accentWarm.gradient)
                            )
                            .offset(x: -8, y: 8)
                    }
            }
            .buttonStyle(.plain)
        } else {
            NavigationLink(value: feature.destination) {
                featureCard(feature)
            }
            .buttonStyle(.plain)
        }
    }

    private func featureCard(_ feature: DashboardViewModel.Feature) -> some View {
        FeatureCard(
            title: feature.title,
            subtitle: feature.subtitle,
            icon: feature.icon,
            isSystemIcon: feature.isSystemIcon,
            color: feature.color
        )
    }

}

struct FeatureReorderSheet: View {
    let viewModel: DashboardViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(viewModel.features) { feature in
                    HStack(spacing: 12) {
                        Group {
                            if feature.isSystemIcon {
                                Image(systemName: feature.icon)
                                    .font(.system(size: 15, weight: .semibold))
                            } else {
                                Image(feature.icon)
                                    .renderingMode(.template)
                                    .resizable()
                                    .scaledToFit()
                            }
                        }
                        .foregroundStyle(Theme.Colors.primary)
                        .frame(width: 24, height: 24)

                        Text(feature.title)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(Theme.Colors.textPrimary)
                    }
                }
                .onMove { source, destination in
                    viewModel.moveFeature(fromOffsets: source, toOffset: destination)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Theme.Colors.background.ignoresSafeArea())
            .environment(\.editMode, .constant(.active))
            .navigationTitle(String(localized: "Reorder Features", bundle: LanguageManager.bundle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "Done", bundle: LanguageManager.bundle)) { dismiss() }
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.Colors.primary)
                }
            }
        }
    }
}
