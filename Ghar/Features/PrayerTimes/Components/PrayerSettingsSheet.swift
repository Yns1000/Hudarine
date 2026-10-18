import SwiftUI

struct PrayerSettingsSheet: View {
    @Environment(PrayerTimesViewModel.self) private var viewModel
    @Environment(\.dismiss) private var dismiss
    @AppStorage("calculationMethod") private var methodRaw: String = CalculationMethod.uoif.rawValue
    @AppStorage("useLocalCalculation") private var useLocalCalculation: Bool = false
    @State private var showMosqueSearch = false

    private var selectedMethod: CalculationMethod {
        CalculationMethod(rawValue: methodRaw) ?? .uoif
    }

    private var hasMosques: Bool {
        !viewModel.savedMosques.isEmpty
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(Array(viewModel.savedMosques.enumerated()), id: \.element.id) { index, mosque in
                        mosqueRow(mosque, at: index)
                    }
                    .onDelete { offsets in
                        if let offset = offsets.first {
                            viewModel.removeMosque(at: offset)
                        }
                    }

                    Button {
                        showMosqueSearch = true
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(Theme.Colors.primary)
                            Text("Add a mosque", bundle: LanguageManager.bundle)
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(Theme.Colors.primary)
                        }
                    }
                } header: {
                    Text("My Mosques", bundle: LanguageManager.bundle)
                } footer: {
                    Text("The main mosque is used for the home screen, the widget and notifications. Swipe left to remove one.", bundle: LanguageManager.bundle)
                }

                if hasMosques {
                    Section {
                        modeToggle
                    } header: {
                        Text("Prayer Time Source", bundle: LanguageManager.bundle)
                    } footer: {
                        Text(useLocalCalculation
                             ? String(localized: "Using calculated times based on your GPS location and the selected method. These times are approximate (± a few minutes), for fasting, prefer your mosque's official times.", bundle: LanguageManager.bundle)
                             : String(localized: "Using prayer times from your connected mosque via Mawaqit.", bundle: LanguageManager.bundle))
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
                    Text("Calculation Method", bundle: LanguageManager.bundle)
                } footer: {
                    Text(hasMosques
                         ? String(localized: "Methods are available when using local calculation mode.", bundle: LanguageManager.bundle)
                         : String(localized: "Different institutions use different sun angles to determine Fajr and Isha times.", bundle: LanguageManager.bundle))
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Theme.Colors.background.ignoresSafeArea())
            .navigationTitle(String(localized: "Prayer Settings", bundle: LanguageManager.bundle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "Done", bundle: LanguageManager.bundle)) { dismiss() }
                        .foregroundStyle(Theme.Colors.primary)
                        .fontWeight(.semibold)
                }
            }
            .sheet(isPresented: $showMosqueSearch) {
                MosqueSearchView(viewModel: viewModel)
            }
        }
    }

    private func mosqueRow(_ mosque: SavedMosque, at index: Int) -> some View {
        let isMain = index == viewModel.currentMosqueIndex
        let displayName = viewModel.nameIsArabic(mosque.name)
            ? viewModel.translateArabicName(mosque.name)
            : mosque.name

        return Button {
            guard !isMain else { return }
            viewModel.switchToMosque(at: index)
        } label: {
            HStack(spacing: 12) {
                Image("mosque-location")
                    .renderingMode(.template)
                    .resizable()
                    .interpolation(.high)
                    .antialiased(true)
                    .scaledToFit()
                    .frame(width: 22, height: 22)
                    .foregroundStyle(isMain ? Theme.Colors.primary : Theme.Colors.textTertiary)

                VStack(alignment: .leading, spacing: 2) {
                    Text(displayName)
                        .font(.system(size: 16, weight: isMain ? .semibold : .regular))
                        .foregroundStyle(Theme.Colors.textPrimary)
                        .lineLimit(1)

                    if let address = mosque.localisation, !address.isEmpty {
                        Text(address)
                            .font(.system(size: 12, weight: .regular))
                            .foregroundStyle(Theme.Colors.textTertiary)
                            .lineLimit(1)
                    }
                }

                Spacer()

                if isMain {
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 10, weight: .bold))
                        Text("Main", bundle: LanguageManager.bundle)
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(Theme.Colors.primary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Theme.Colors.primary.opacity(0.12))
                    .clipShape(Capsule())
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
                title: String(localized: "Mosque", bundle: LanguageManager.bundle),
                icon: "mosque-02",
                isSelected: !useLocalCalculation
            ) {
                guard useLocalCalculation else { return }
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    useLocalCalculation = false
                }
                viewModel.switchBackToMosque()
            }

            modeButton(
                title: String(localized: "Calculated", bundle: LanguageManager.bundle),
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
                Group {
                    if icon == "mosque-02" {
                        Image(icon)
                            .renderingMode(.template)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 16, height: 16)
                    } else {
                        Image(systemName: icon)
                            .font(.system(size: 13, weight: .semibold))
                    }
                }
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
