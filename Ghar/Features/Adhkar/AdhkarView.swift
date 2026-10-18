import SwiftUI

struct AdhkarView: View {
    @State private var viewModel: AdhkarViewModel
    @AppStorage("adhkarRemindersEnabled") private var remindersEnabled = false

    init(timing: AdhkarTiming) {
        _viewModel = State(initialValue: AdhkarViewModel(timing: timing))
    }

    var body: some View {
        Group {
            if viewModel.isLoading {
                GharLoadingView(String(localized: "Loading duas…", bundle: LanguageManager.bundle))
            } else if viewModel.loadFailed {
                VStack(spacing: Theme.Spacing.md) {
                    Spacer()
                    Image(systemName: "wifi.exclamationmark")
                        .font(.system(size: 40))
                        .foregroundStyle(Theme.Colors.warning)
                    Text("Could not load duas", bundle: LanguageManager.bundle)
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.Colors.textPrimary)
                    Button(String(localized: "Retry", bundle: LanguageManager.bundle)) {
                        Task { await viewModel.load() }
                    }
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.primary)
                    Spacer()
                }
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: Theme.Spacing.md) {
                        progressHeader

                        if viewModel.isSessionComplete {
                            completionBanner
                        }

                        ForEach(viewModel.items) { item in
                            dhikrCard(item)
                        }
                    }
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.top, Theme.Spacing.sm)
                    .padding(.bottom, 110)
                }
            }
        }
        .task {
            await viewModel.load()
        }
        .background(Theme.Colors.background.ignoresSafeArea())
        .navigationTitle(viewModel.timing.localizedTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    remindersEnabled.toggle()
                    if remindersEnabled {
                        NotificationManager.shared.scheduleAdhkarReminders()
                    } else {
                        NotificationManager.shared.cancelAdhkarReminders()
                    }
                } label: {
                    Image(systemName: remindersEnabled ? "bell.fill" : "bell.slash")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(remindersEnabled ? Theme.Colors.accentWarm : Theme.Colors.textTertiary)
                        .frame(width: 34, height: 34)
                        .background((remindersEnabled ? Theme.Colors.accentWarm : Theme.Colors.textTertiary).opacity(0.1))
                        .clipShape(Circle())
                }
            }
        }
    }

    private var progressHeader: some View {
        VStack(spacing: 10) {
            HStack {
                if viewModel.streak > 0 {
                    HStack(spacing: 5) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Theme.Colors.accentWarm)
                        Text("\(viewModel.streak) \(String(localized: "day streak", bundle: LanguageManager.bundle))")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.Colors.accentWarm)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Theme.Colors.accentWarm.opacity(0.12))
                    .clipShape(Capsule())
                }

                Spacer()

                Text("\(viewModel.completedCount)/\(viewModel.items.count)")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textSecondary)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Theme.Colors.surfaceSecondary)
                        .frame(height: 6)

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Theme.Colors.primary, Theme.Colors.primaryLight],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geometry.size.width * viewModel.progress, height: 6)
                        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: viewModel.progress)
                }
            }
            .frame(height: 6)
        }
        .padding(Theme.Spacing.md)
        .glassCard(radius: Theme.Radius.md, padding: 0)
    }

    private var completionBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(.white)

            Text("Completed, may Allah accept it!", bundle: LanguageManager.bundle)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            Spacer()
        }
        .padding(Theme.Spacing.md)
        .background(
            LinearGradient(
                colors: [Theme.Colors.success, Theme.Colors.primary],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    private func dhikrCard(_ item: UmmahDua) -> some View {
        let done = viewModel.isDone(item)

        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                viewModel.increment(item)
            }
        } label: {
            VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                HStack {
                    Text(item.title)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.Colors.textPrimary)

                    Spacer()

                    if done {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(Theme.Colors.success)
                    } else {
                        Text("\(viewModel.count(for: item))/\(viewModel.targetCount(for: item))")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.Colors.primary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Theme.Colors.primary.opacity(0.1))
                            .clipShape(Capsule())
                            .contentTransition(.numericText())
                    }
                }

                Text(item.arabic)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .environment(\.layoutDirection, .rightToLeft)
                    .lineSpacing(8)

                Text(item.translation)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .lineSpacing(3)

                HStack {
                    Text(item.source)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.Colors.primary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Theme.Colors.primary.opacity(0.08))
                        .clipShape(Capsule())

                    Spacer()

                    if !done {
                        Text("Tap to count", bundle: LanguageManager.bundle)
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(Theme.Colors.textTertiary)
                    }
                }
            }
            .padding(Theme.Spacing.md)
            .glassCard(radius: Theme.Radius.lg, padding: 0)
            .opacity(done ? 0.55 : 1.0)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                withAnimation {
                    viewModel.reset(item)
                }
            } label: {
                Label(String(localized: "Reset counter", bundle: LanguageManager.bundle), systemImage: "arrow.counterclockwise")
            }
        }
    }
}

#Preview {
    NavigationStack {
        AdhkarView(timing: .morning)
    }
}
