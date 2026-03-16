import SwiftUI

struct PrayerSettingsSheet: View {
    @Environment(PrayerTimesViewModel.self) private var viewModel
    @Environment(\.dismiss) private var dismiss
    @AppStorage("calculationMethod") private var methodRaw: String = CalculationMethod.uoif.rawValue
    @AppStorage("useLocalCalculation") private var useLocalCalculation: Bool = false

    private var selectedMethod: CalculationMethod {
        CalculationMethod(rawValue: methodRaw) ?? .uoif
    }

    private var hasMosques: Bool {
        !viewModel.savedMosques.isEmpty
    }

    var body: some View {
        NavigationStack {
            List {
                if hasMosques {
                    Section {
                        modeToggle
                    } header: {
                        Text("Prayer Time Source")
                    } footer: {
                        Text(useLocalCalculation
                             ? "Using calculated times based on your GPS location and the selected method."
                             : "Using prayer times from your connected mosque via Mawaqit.")
                    }
                }

                Section {
                    ForEach(CalculationMethod.allCases) { method in
                        Button {
                            withAnimation {
                                methodRaw = method.rawValue
                            }
                            if !hasMosques || useLocalCalculation {
                                viewModel.recalculateLocalPrayers()
                            }
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(method.displayName)
                                        .font(.system(size: 16, weight: .regular))
                                        .foregroundStyle(methodListDisabled ? Theme.Colors.textTertiary : Theme.Colors.textPrimary)

                                    Text("Fajr \(String(format: "%.1f", method.fajrAngle))° · Isha \(method.ishaFixedMinutes != nil ? "\(method.ishaFixedMinutes!)min" : "\(String(format: "%.1f", method.ishaAngle))°")")
                                        .font(.system(size: 12, weight: .regular))
                                        .foregroundStyle(Theme.Colors.textTertiary)
                                }

                                Spacer()

                                if selectedMethod == method {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(methodListDisabled ? Theme.Colors.textTertiary : Theme.Colors.primary)
                                }
                            }
                        }
                        .disabled(methodListDisabled)
                    }
                } header: {
                    Text("Calculation Method")
                } footer: {
                    Text(hasMosques
                         ? "Methods are available when using local calculation mode."
                         : "Different institutions use different sun angles to determine Fajr and Isha times.")
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Theme.Colors.background.ignoresSafeArea())
            .navigationTitle("Prayer Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(Theme.Colors.primary)
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private var methodListDisabled: Bool {
        hasMosques && !useLocalCalculation
    }

    private var modeToggle: some View {
        HStack(spacing: 0) {
            modeButton(
                title: "Mosque",
                icon: "building.2.fill",
                isSelected: !useLocalCalculation
            ) {
                guard useLocalCalculation else { return }
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    useLocalCalculation = false
                }
                viewModel.switchBackToMosque()
            }

            modeButton(
                title: "Local",
                icon: "location.fill",
                isSelected: useLocalCalculation
            ) {
                guard !useLocalCalculation else { return }
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    useLocalCalculation = true
                }
                viewModel.recalculateLocalPrayers()
            }
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .fill(Theme.Colors.surfaceSecondary)
        )
        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
        .listRowBackground(Color.clear)
    }

    private func modeButton(title: String, icon: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                Text(title)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(isSelected ? .white : Theme.Colors.textSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous)
                    .fill(isSelected ? Theme.Colors.primary : Color.clear)
            )
        }
        .buttonStyle(.plain)
    }
}
