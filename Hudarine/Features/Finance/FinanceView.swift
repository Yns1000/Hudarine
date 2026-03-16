import SwiftUI
import SwiftData

enum FinanceTab: String, CaseIterable {
    case sadaqah = "Sadaqah"
    case zakat = "Zakat"
}

struct FinanceView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = FinanceViewModel()
    @AppStorage("lastFinanceTab") private var lastFinanceTab: String = FinanceTab.sadaqah.rawValue
    @State private var selectedTab: FinanceTab = .sadaqah
    @State private var showZakatOnboarding = false
    @State private var showSadaqahOnboarding = false
    @AppStorage("hasSeenZakatOnboarding") private var hasSeenZakatOnboarding = false
    @AppStorage("hasSeenSadaqahOnboarding") private var hasSeenSadaqahOnboarding = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Spacing.lg) {
                Picker("Section", selection: $selectedTab) {
                    ForEach(FinanceTab.allCases, id: \.self) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)

                if selectedTab == .zakat {
                    zakatView
                } else {
                    charitySection
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.top, Theme.Spacing.sm)
            .padding(.bottom, 120)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.Colors.background.ignoresSafeArea())
        .navigationTitle("Finance")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 8) {
                    Button {
                        if selectedTab == .zakat {
                            showZakatOnboarding = true
                        } else {
                            showSadaqahOnboarding = true
                        }
                    } label: {
                        Image(systemName: "info.circle")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Theme.Colors.primary)
                            .frame(width: 34, height: 34)
                            .background(Theme.Colors.primary.opacity(0.1))
                            .clipShape(Circle())
                    }

                    if selectedTab == .zakat {
                        refreshButton
                    }
                }
            }
            
        }
        .onAppear {
            viewModel.setup(modelContext: modelContext)
            if let restored = FinanceTab(rawValue: lastFinanceTab) {
                selectedTab = restored
            }
            if selectedTab == .sadaqah && !hasSeenSadaqahOnboarding {
                showSadaqahOnboarding = true
                hasSeenSadaqahOnboarding = true
            }
        }
        .onChange(of: selectedTab) { _, newTab in
            lastFinanceTab = newTab.rawValue
            if newTab == .zakat && !hasSeenZakatOnboarding {
                showZakatOnboarding = true
                hasSeenZakatOnboarding = true
            }
            if newTab == .sadaqah && !hasSeenSadaqahOnboarding {
                showSadaqahOnboarding = true
                hasSeenSadaqahOnboarding = true
            }
        }
        .sheet(isPresented: $showZakatOnboarding) {
            ZakatOnboardingView()
        }
        .sheet(isPresented: $showSadaqahOnboarding) {
            SadaqahOnboardingView()
        }
        .tint(Theme.Colors.primary)
    }

    private var zakatView: some View {
        VStack(spacing: Theme.Spacing.lg) {
            ZakatSummaryCard(
                netWealth: viewModel.netWealth,
                nisabThreshold: viewModel.nisabThreshold,
                isAboveNisab: viewModel.isAboveNisab,
                zakatDue: viewModel.zakatDue,
                zakatMonthly: viewModel.zakatMonthly,
                currency: viewModel.currency,
                isLoading: viewModel.metalService.isLoading
            )

            assetsSection
            debtsSection

            nisabPicker

            if viewModel.totalAssets > 0 {
                AssetsVisualizerBar(entries: viewModel.entries, viewModel: viewModel)
                    .padding(.top, -Theme.Spacing.xs)
            }

            zakatAlFitrSection
            infoFooter
        }
    }

    private var nisabPicker: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Nisab Standard")
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.textTertiary)
                .padding(.horizontal, 4)

            Picker("Nisab Standard", selection: Binding(
                get: { viewModel.selectedNisabStandard },
                set: { viewModel.saveNisabStandard($0) }
            )) {
                ForEach(MetalPriceService.NisabStandard.allCases) { standard in
                    Text(standard.rawValue).tag(standard)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private var assetsSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.Colors.success)
                Text("Assets")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.textPrimary)
            }
            .padding(.horizontal, 4)

            VStack(spacing: Theme.Spacing.sm) {
                ForEach(AssetType.allCases.filter { $0 != .debt }) { assetType in
                    AssetInputRow(
                        assetType: assetType,
                        amount: bindingForAsset(assetType),
                        currency: viewModel.currency
                    )
                }
            }
        }
    }

    private var debtsSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack {
                Image(systemName: "minus.circle.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.Colors.error)
                Text("Debts")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.textPrimary)
            }
            .padding(.horizontal, 4)

            AssetInputRow(
                assetType: .debt,
                amount: bindingForAsset(.debt),
                currency: viewModel.currency
            )
        }
    }

    private var zakatAlFitrSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack {
                Image(systemName: "person.3.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.Colors.secondary)
                Text("Zakat Al-Fitr")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.textPrimary)
            }
            .padding(.horizontal, 4)

            VStack(spacing: Theme.Spacing.md) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Household Members")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(Theme.Colors.textPrimary)
                        Text("Per person before Eid prayer")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Theme.Colors.textTertiary)
                    }

                    Spacer()

                    HStack(spacing: 12) {
                        Button {
                            if viewModel.fitrMembers > 1 {
                                viewModel.fitrMembers -= 1
                            }
                        } label: {
                            Image(systemName: "minus.circle.fill")
                                .font(.system(size: 24))
                                .foregroundStyle(viewModel.fitrMembers > 1 ? Theme.Colors.primary : Theme.Colors.textTertiary.opacity(0.3))
                        }
                        .disabled(viewModel.fitrMembers <= 1)

                        Text("\(viewModel.fitrMembers)")
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.Colors.textPrimary)
                            .frame(minWidth: 30)

                        Button {
                            viewModel.fitrMembers += 1
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 24))
                                .foregroundStyle(Theme.Colors.primary)
                        }
                    }
                }

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Amount per person")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Theme.Colors.textTertiary)
                        Text(formatCompact(viewModel.fitrPerPerson))
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.Colors.textSecondary)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Total Zakat Al-Fitr")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Theme.Colors.textTertiary)
                        Text(formatCompact(viewModel.fitrTotal))
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.Colors.secondary)
                            .contentTransition(.numericText(value: viewModel.fitrTotal))
                            .animation(.spring(response: 0.3, dampingFraction: 0.8), value: viewModel.fitrTotal)
                    }
                }
            }
            .padding(Theme.Spacing.md)
            .background {
                RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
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
                    )
            }
        }
    }

    private var charitySection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            ForEach(viewModel.authorizedCharities) { project in
                CharityCampaignCard(project: project)
            }

            VStack(alignment: .center, spacing: 8) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 24))
                    .foregroundStyle(Theme.Colors.primary.opacity(0.8))
                Text("Strictly verified organizations to distribute your donations.")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textTertiary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Theme.Spacing.lg)
        }
        .padding(.top, Theme.Spacing.sm)
    }

    private var refreshButton: some View {
        Button {
            viewModel.refreshPrices()
        } label: {
            Image(systemName: "arrow.trianglehead.2.clockwise")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.Colors.primary)
                .frame(width: 34, height: 34)
                .background(Theme.Colors.primary.opacity(0.1))
                .clipShape(Circle())
                .rotationEffect(.degrees(viewModel.metalService.isLoading ? 360 : 0))
                .animation(
                    viewModel.metalService.isLoading
                        ? .linear(duration: 1).repeatForever(autoreverses: false)
                        : .default,
                    value: viewModel.metalService.isLoading
                )
        }
    }

    private var infoFooter: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "info.circle")
                .font(.system(size: 13))
                .foregroundStyle(Theme.Colors.textTertiary)
                .padding(.top, 1)

            VStack(alignment: .leading, spacing: 4) {
                let currentNisab = formatCompact(viewModel.nisabThreshold)
                let selectedLabel = viewModel.selectedNisabStandard == .gold ? "85g of gold" : "595g of silver"

                Text("Zakat Al-Mal is 2.5% of net wealth when it exceeds the Nisab (\(selectedLabel) ≈ \(currentNisab)). Zakat Al-Fitr is due before Eid prayer for each household member.")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textTertiary)

                if let lastFetched = viewModel.metalService.lastFetched {
                    Text("Price updated \(lastFetched.formatted(.dateTime.hour().minute()))")
                        .font(Theme.Typography.caption2)
                        .foregroundStyle(Theme.Colors.textTertiary.opacity(0.5))
                }
            }
        }
        .padding(Theme.Spacing.md)
    }

    private func bindingForAsset(_ type: AssetType) -> Binding<Double> {
        Binding(
            get: { viewModel.entry(for: type)?.amount ?? 0 },
            set: { viewModel.updateAmount(for: type, amount: $0) }
        )
    }

    private func formatCompact(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencySymbol = viewModel.currency
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? "\u{20AC}0"
    }
}
