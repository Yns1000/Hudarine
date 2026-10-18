import SwiftUI
import SwiftData

struct SunnahTrackerView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: SunnahViewModel?
    @State private var showCatalog = false
    @State private var showAddSheet = false
    @State private var habitToEdit: SunnahHabit?
    @State private var isEditing = false
    @State private var habitToDelete: SunnahHabit?
    @State private var showOnboarding = false
    @AppStorage("hasSeenSunnahOnboarding") private var hasSeenSunnahOnboarding = false

    var body: some View {
        Group {
            if let viewModel {
                if viewModel.habits.isEmpty {
                    emptyState(viewModel: viewModel)
                } else {
                    contentView(viewModel: viewModel)
                }
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(
            LinearGradient(
                colors: [Theme.Colors.primaryLight.opacity(0.08), Theme.Colors.background],
                startPoint: .top,
                endPoint: .center
            )
            .ignoresSafeArea()
        )
        .navigationTitle(String(localized: "Sunnah Tracker", bundle: LanguageManager.bundle))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 8) {
                    Button {
                        showOnboarding = true
                    } label: {
                        Image(systemName: "info.circle")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Theme.Colors.primary)
                            .frame(width: 34, height: 34)
                            .background(Theme.Colors.primary.opacity(0.1))
                            .clipShape(Circle())
                    }

                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            isEditing.toggle()
                        }
                    } label: {
                        Image(systemName: isEditing ? "checkmark.circle.fill" : "pencil")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(isEditing ? Theme.Colors.primary : Theme.Colors.textSecondary)
                            .frame(width: 34, height: 34)
                            .background(isEditing ? Theme.Colors.primary.opacity(0.15) : Theme.Colors.surfaceSecondary)
                            .clipShape(Circle())
                    }

                    Menu {
                        Button {
                            showCatalog = true
                        } label: {
                            Label(String(localized: "Browse Library", bundle: LanguageManager.bundle), systemImage: "books.vertical")
                        }

                        Button {
                            showAddSheet = true
                        } label: {
                            Label(String(localized: "Create Custom", bundle: LanguageManager.bundle), systemImage: "plus")
                        }
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Theme.Colors.primary)
                            .frame(width: 34, height: 34)
                            .background(Theme.Colors.primary.opacity(0.1))
                            .clipShape(Circle())
                    }
                }
            }
        }
        .sheet(isPresented: $showCatalog) {
            if let viewModel {
                SunnahCatalogSheet(
                    groupedCatalog: viewModel.groupedCatalog,
                    onAddSelected: { seeds in viewModel.addMultipleFromCatalog(seeds) }
                )
            }
        }
        .sheet(isPresented: $showAddSheet) {
            if let viewModel {
                AddSunnahSheet(
                    onAdd: { en, icon, cat, freq, target, day, remind, hour, minute, slots in
                        viewModel.addCustomHabit(
                            titleEn: en, iconName: icon, category: cat,
                            frequency: freq, targetPerDay: target, weekDay: day,
                            reminderEnabled: remind, reminderHour: hour, reminderMinute: minute,
                            scheduledTimes: slots
                        )
                    },
                    requestNotificationPermission: { await viewModel.requestNotificationPermission() }
                )
            }
        }
        .sheet(item: $habitToEdit) { habit in
            if let viewModel {
                SunnahEditSheet(
                    habit: habit,
                    onSave: { viewModel.saveEditedHabit(habit) },
                    onDelete: { viewModel.deleteHabit(habit) },
                    requestNotificationPermission: { await viewModel.requestNotificationPermission() }
                )
            }
        }
        .sheet(isPresented: $showOnboarding) {
            SunnahOnboardingView()
        }
        .onAppear {
            if viewModel == nil {
                viewModel = SunnahViewModel(modelContext: modelContext)
            }
            if !hasSeenSunnahOnboarding {
                showOnboarding = true
                hasSeenSunnahOnboarding = true
            }
        }
        .tint(Theme.Colors.primary)
        .alert(String(localized: "Delete Sunnah?", bundle: LanguageManager.bundle), isPresented: Binding(
            get: { habitToDelete != nil },
            set: { if !$0 { habitToDelete = nil } }
        )) {
            Button(String(localized: "Delete", bundle: LanguageManager.bundle), role: .destructive) {
                if let habit = habitToDelete {
                    viewModel?.deleteHabit(habit)
                }
                habitToDelete = nil
            }
            Button(String(localized: "Cancel", bundle: LanguageManager.bundle), role: .cancel) { habitToDelete = nil }
        } message: {
            Text("This will permanently remove this sunnah and all its history.", bundle: LanguageManager.bundle)
        }
    }

    private func emptyState(viewModel: SunnahViewModel) -> some View {
        VStack(spacing: Theme.Spacing.lg) {
            Spacer()

            VStack(spacing: Theme.Spacing.md) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Theme.Colors.primary, Theme.Colors.primaryLight],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                Text("Track Your Sunnahs", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.title)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("Choose from our curated library of prophetic habits or create your own.", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Theme.Spacing.xl)
            }

            Button {
                showCatalog = true
            } label: {
                HStack {
                    Image(systemName: "books.vertical.fill")
                    Text("Browse Sunnah Library", bundle: LanguageManager.bundle)
                }
                .font(Theme.Typography.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                        .fill(Theme.Colors.primary)
                )
                .shadow(color: Theme.Colors.primary.opacity(0.3), radius: 12, x: 0, y: 6)
            }
            .padding(.horizontal, Theme.Spacing.xl)

            Button {
                showAddSheet = true
            } label: {
                Text("or create a custom one", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.callout)
                    .foregroundStyle(Theme.Colors.primary)
            }

            Spacer()
            Spacer()
        }
    }

    private func contentView(viewModel: SunnahViewModel) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Spacing.lg) {
                SunnahProgressHeader(
                    progress: viewModel.dailyProgress,
                    completedCount: viewModel.completedCount,
                    totalCount: viewModel.totalCount,
                    message: viewModel.motivationalMessage,
                    weekDays: viewModel.weekDays,
                    isTodayCheck: viewModel.isToday
                )

                ForEach(viewModel.groupedHabits, id: \.key) { section in
                    VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                        HStack {
                            Image(systemName: sectionIcon(for: section.key))
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Theme.Colors.primary)

                            Text(SunnahViewModel.localizedCategory(section.key))
                                .font(Theme.Typography.callout)
                                .foregroundStyle(Theme.Colors.textSecondary)

                            Rectangle()
                                .fill(Theme.Colors.divider)
                                .frame(height: 0.5)
                        }
                        .padding(.top, Theme.Spacing.xs)

                        ForEach(section.habits) { habit in
                            SunnahRowView(
                                habit: habit,
                                isCompleted: viewModel.isCompletedToday(habit),
                                completionsToday: viewModel.completionsToday(habit),
                                isEditing: isEditing,
                                onToggle: { viewModel.toggleHabit(habit) },
                                onEdit: { habitToEdit = habit },
                                onDelete: { habitToDelete = habit }
                            )
                        }
                    }
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.top, Theme.Spacing.sm)
            .padding(.bottom, 100)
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

#Preview {
    NavigationStack {
        SunnahTrackerView()
    }
    .modelContainer(for: SunnahHabit.self, inMemory: true)
}
