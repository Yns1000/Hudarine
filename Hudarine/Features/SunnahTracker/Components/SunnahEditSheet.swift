import SwiftUI

struct SunnahEditSheet: View {
    @Environment(\.dismiss) private var dismiss

    let habit: SunnahHabit
    var onSave: () -> Void
    var onDelete: () -> Void
    var requestNotificationPermission: () async -> Bool

    @State private var titleEn: String
    @State private var selectedIcon: String
    @State private var iconSearch: String = ""
    @State private var showAllIcons = false
    @State private var selectedCategory: String
    @State private var selectedFrequency: SunnahFrequency
    @State private var targetPerDay: Int
    @State private var weekDay: Int
    @State private var reminderEnabled: Bool
    @State private var reminderTime: Date
    @State private var timeSlots: [ScheduledTimeSlot]
    @State private var showDeleteConfirmation = false
    @State private var customCategoryText = ""
    @State private var isAddingCustomCategory = false
    @State private var addedCustomCategories: [String] = []

    private let popularIcons: [String] = [
        "star.fill", "heart.fill", "book.fill", "moon.fill",
        "sun.max.fill", "hands.sparkles.fill", "hand.raised.fill", "leaf.fill",
        "figure.mind.and.body", "flame.fill", "drop.fill", "brain.fill",
        "person.2.fill", "bell.fill", "clock.fill", "checkmark.seal.fill",
    ]

    private let allIcons: [String] = [
        "star.fill", "moon.fill", "moon.stars.fill", "sun.max.fill", "sparkles",
        "hands.sparkles.fill", "hand.raised.fill", "figure.mind.and.body",
        "leaf.fill", "drop.fill", "flame.fill", "wind", "snowflake",
        "heart.fill", "heart.circle.fill", "brain.fill",
        "figure.walk", "figure.run",
        "book.fill", "book.closed.fill", "text.book.closed.fill", "bookmark.fill",
        "graduationcap.fill", "pencil", "doc.text.fill", "list.clipboard.fill",
        "cup.and.saucer.fill", "fork.knife",
        "person.fill", "person.2.fill", "person.3.fill",
        "face.smiling.fill", "hand.thumbsup.fill", "hand.wave.fill",
        "mouth.fill", "bubble.left.fill", "ear.fill",
        "eye.fill", "mic.fill",
        "clock.fill", "alarm.fill", "calendar", "timer",
        "hourglass", "sunrise.fill", "sunset.fill",
        "gift.fill", "bag.fill", "banknote.fill",
        "house.fill", "bed.double.fill",
        "lightbulb.fill",
        "checkmark.seal.fill", "checkmark.circle.fill", "shield.fill",
        "lock.fill", "key.fill", "bell.fill", "flag.fill",
        "tag.fill", "pin.fill", "mappin.and.ellipse",
        "arrow.trianglehead.2.clockwise", "arrow.up.heart.fill", "repeat", "infinity",
        "wrench.fill", "gearshape.fill", "paintbrush.fill", "scissors",
        "music.note", "gamecontroller.fill", "puzzlepiece.fill",
        "trophy.fill", "medal.fill", "cloud.fill", "bolt.fill",
    ]

    private var displayedIcons: [String] {
        if !iconSearch.isEmpty {
            return allIcons.filter { $0.localizedCaseInsensitiveContains(iconSearch) }
        }
        return showAllIcons ? allIcons : popularIcons
    }

    private let defaultCategories = ["Morning", "Prayer", "Dhikr", "Behaviour", "Night", "Weekly"]

    private var allCategories: [String] {
        defaultCategories + addedCustomCategories
    }

    private let weekDayLabels: [(index: Int, short: String)] = {
        let symbols = Calendar.current.veryShortWeekdaySymbols
        return symbols.enumerated().map { (index: $0.offset + 1, short: $0.element) }
    }()

    init(
        habit: SunnahHabit,
        onSave: @escaping () -> Void,
        onDelete: @escaping () -> Void,
        requestNotificationPermission: @escaping () async -> Bool
    ) {
        self.habit = habit
        self.onSave = onSave
        self.onDelete = onDelete
        self.requestNotificationPermission = requestNotificationPermission
        _titleEn = State(initialValue: habit.titleEn)
        _selectedIcon = State(initialValue: habit.iconName)
        _selectedCategory = State(initialValue: habit.category)
        _selectedFrequency = State(initialValue: habit.frequency)
        _targetPerDay = State(initialValue: habit.targetPerDay)
        _weekDay = State(initialValue: habit.weekDay)
        _reminderEnabled = State(initialValue: habit.reminderEnabled)
        _reminderTime = State(initialValue: Calendar.current.date(
            from: DateComponents(hour: habit.reminderHour, minute: habit.reminderMinute)
        ) ?? Date())
        _timeSlots = State(initialValue: habit.scheduledTimes)
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Spacing.lg) {
                    nameSection
                    iconSection
                    categorySection
                    frequencySection
                    if selectedFrequency == .weekly { dayPickerSection }
                    if selectedFrequency == .multipleTimes { multiplePerDaySection }
                    if selectedFrequency != .multipleTimes { reminderSection }
                    deleteSection
                }
                .padding(Theme.Spacing.md)
                .padding(.bottom, Theme.Spacing.xxl)
            }
            .background(Theme.Colors.background.ignoresSafeArea())
            .navigationTitle("Edit Sunnah")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.Colors.textSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { confirmSave() }
                        .fontWeight(.semibold)
                        .foregroundStyle(titleEn.isEmpty ? Theme.Colors.textTertiary : Theme.Colors.primary)
                        .disabled(titleEn.isEmpty)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("OK") {
                        UIApplication.shared.sendAction(
                            #selector(UIResponder.resignFirstResponder),
                            to: nil, from: nil, for: nil
                        )
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.Colors.primary)
                }
            }
            .alert("Delete Sunnah", isPresented: $showDeleteConfirmation) {
                Button("Delete", role: .destructive) {
                    onDelete()
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will permanently remove this sunnah and all its history.")
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Theme.Radius.xl)
    }

    private var nameSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            sectionLabel("Name")

            TextField("Habit name", text: $titleEn)
                .textFieldStyle(.plain)
                .padding(Theme.Spacing.md)
                .glassCard(radius: Theme.Radius.sm, padding: 0)
        }
    }

    private var iconSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            sectionLabel("Icon")

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.Colors.textTertiary)
                TextField("Search icons…", text: $iconSearch)
                    .textFieldStyle(.plain)
                    .font(Theme.Typography.body)
                    .onChange(of: iconSearch) { _, _ in
                        if !iconSearch.isEmpty { showAllIcons = true }
                    }
                if !iconSearch.isEmpty {
                    Button {
                        iconSearch = ""
                        showAllIcons = false
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(Theme.Colors.textTertiary)
                    }
                }
            }
            .padding(10)
            .background(Theme.Colors.surfaceSecondary)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))

            let icons = displayedIcons
            if icons.isEmpty {
                Text("No icons found")
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textTertiary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, Theme.Spacing.md)
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 8), spacing: 8) {
                    ForEach(icons, id: \.self) { icon in
                        let isSelected = selectedIcon == icon
                        Button {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                                selectedIcon = icon
                            }
                        } label: {
                            Image(systemName: icon)
                                .font(.system(size: 16))
                                .foregroundStyle(isSelected ? .white : Theme.Colors.textSecondary)
                                .frame(width: 38, height: 38)
                                .background(isSelected ? Theme.Colors.primary : Theme.Colors.surfaceSecondary)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .scaleEffect(isSelected ? 1.08 : 1.0)
                        }
                        .buttonStyle(.plain)
                    }
                }

                if iconSearch.isEmpty {
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            showAllIcons.toggle()
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(showAllIcons ? "Show less" : "Show all icons")
                                .font(Theme.Typography.caption)
                            Image(systemName: showAllIcons ? "chevron.up" : "chevron.down")
                                .font(.system(size: 10, weight: .semibold))
                        }
                        .foregroundStyle(Theme.Colors.primary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var categorySection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            sectionLabel("Category")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Theme.Spacing.sm) {
                    ForEach(allCategories, id: \.self) { cat in
                        let isSelected = selectedCategory == cat && !isAddingCustomCategory
                        Button {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                                isAddingCustomCategory = false
                                selectedCategory = cat
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: categoryIcon(for: cat))
                                    .font(.system(size: 12, weight: .semibold))
                                Text(cat)
                                    .font(Theme.Typography.callout)
                            }
                            .foregroundStyle(isSelected ? .white : Theme.Colors.textSecondary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(isSelected ? Theme.Colors.primary : Theme.Colors.surfaceSecondary)
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                            isAddingCustomCategory = true
                            customCategoryText = ""
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "plus")
                                .font(.system(size: 12, weight: .semibold))
                            Text("Custom…")
                                .font(Theme.Typography.callout)
                        }
                        .foregroundStyle(isAddingCustomCategory ? .white : Theme.Colors.primary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(isAddingCustomCategory ? Theme.Colors.primary : Theme.Colors.primary.opacity(0.1))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }

            if isAddingCustomCategory {
                HStack(spacing: Theme.Spacing.sm) {
                    TextField("Category name", text: $customCategoryText)
                        .textFieldStyle(.plain)
                        .padding(Theme.Spacing.md)

                    Button {
                        guard !customCategoryText.isEmpty else { return }
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                            addedCustomCategories.append(customCategoryText)
                            selectedCategory = customCategoryText
                            isAddingCustomCategory = false
                        }
                    } label: {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(customCategoryText.isEmpty ? Theme.Colors.textTertiary : Theme.Colors.primary)
                    }
                    .disabled(customCategoryText.isEmpty)
                    .padding(.trailing, Theme.Spacing.sm)
                }
                .glassCard(radius: Theme.Radius.sm, padding: 0)
            }
        }
    }

    private var frequencySection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            sectionLabel("Frequency")

            HStack(spacing: Theme.Spacing.sm) {
                ForEach(SunnahFrequency.allCases) { freq in
                    let isSelected = selectedFrequency == freq
                    Button {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                            selectedFrequency = freq
                            if freq == .daily || freq == .weekly {
                                targetPerDay = 1
                                timeSlots = []
                            }
                        }
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: freq.icon)
                                .font(.system(size: 18))
                                .frame(width: 24, height: 24)
                            Text(freq.label)
                                .font(Theme.Typography.caption)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .foregroundStyle(isSelected ? .white : Theme.Colors.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(isSelected ? Theme.Colors.primary : Theme.Colors.surfaceSecondary)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }

            Text(frequencyExplanation)
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.textTertiary)
                .padding(.horizontal, 4)
        }
    }

    private var frequencyExplanation: String {
        switch selectedFrequency {
        case .daily: return "Track this once per day."
        case .weekly: return "Track this once on a specific day of the week."
        case .multipleTimes: return "Add the times you want to practice this sunnah each day."
        }
    }

    private var dayPickerSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            sectionLabel("Day of the week")

            HStack(spacing: Theme.Spacing.xs) {
                ForEach(weekDayLabels, id: \.index) { day in
                    let isSelected = weekDay == day.index
                    Button {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                            weekDay = day.index
                        }
                    } label: {
                        Text(day.short)
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(isSelected ? .white : Theme.Colors.textSecondary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .background(isSelected ? Theme.Colors.primary : Theme.Colors.surfaceSecondary)
                            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var multiplePerDaySection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack {
                sectionLabel("Daily schedule")
                Spacer()
                if !timeSlots.isEmpty {
                    Text("\(timeSlots.count) time\(timeSlots.count > 1 ? "s" : "") / day")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.Colors.primary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Theme.Colors.primary.opacity(0.1))
                        .clipShape(Capsule())
                }
            }

            Text("Each time you add counts as one daily goal. Pick the hour for each.")
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.textTertiary)

            if !timeSlots.isEmpty {
                VStack(spacing: Theme.Spacing.sm) {
                    ForEach(Array(timeSlots.enumerated()), id: \.element.id) { index, slot in
                        HStack(spacing: Theme.Spacing.sm) {
                            Image(systemName: "bell.fill")
                                .font(.system(size: 14))
                                .foregroundStyle(Theme.Colors.primary)
                                .frame(width: 32, height: 32)
                                .background(Theme.Colors.primary.opacity(0.1))
                                .clipShape(Circle())

                            DatePicker(
                                "",
                                selection: Binding(
                                    get: {
                                        Calendar.current.date(from: DateComponents(hour: slot.hour, minute: slot.minute)) ?? Date()
                                    },
                                    set: { newDate in
                                        let comps = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                                        timeSlots[index].hour = comps.hour ?? 8
                                        timeSlots[index].minute = comps.minute ?? 0
                                    }
                                ),
                                displayedComponents: .hourAndMinute
                            )
                            .labelsHidden()
                            .tint(Theme.Colors.primary)

                            Spacer()

                            Button {
                                withAnimation(.spring(response: 0.25)) {
                                    timeSlots.remove(at: index)
                                    targetPerDay = max(1, timeSlots.count)
                                }
                            } label: {
                                Image(systemName: "minus.circle.fill")
                                    .font(.system(size: 20))
                                    .foregroundStyle(Theme.Colors.error.opacity(0.7))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, Theme.Spacing.md)
                        .padding(.vertical, 8)
                        .glassCard(radius: Theme.Radius.sm, padding: 0)
                    }
                }
            }

            Button {
                withAnimation(.spring(response: 0.25)) {
                    let newSlot = ScheduledTimeSlot(hour: 8 + timeSlots.count, minute: 0)
                    timeSlots.append(newSlot)
                    targetPerDay = timeSlots.count
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 16))
                    Text("Add a time")
                        .font(.system(size: 15, weight: .medium))
                }
                .foregroundStyle(Theme.Colors.primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Theme.Colors.primary.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    private var reminderSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            sectionLabel("Reminder")

            VStack(spacing: Theme.Spacing.md) {
                Toggle(isOn: $reminderEnabled) {
                    HStack(spacing: Theme.Spacing.sm) {
                        Image(systemName: "bell.fill")
                            .foregroundStyle(Theme.Colors.secondary)
                        Text("Enable notification")
                            .font(Theme.Typography.body)
                            .foregroundStyle(Theme.Colors.textPrimary)
                    }
                }
                .tint(Theme.Colors.primary)

                if reminderEnabled {
                    DatePicker(
                        "Remind at",
                        selection: $reminderTime,
                        displayedComponents: .hourAndMinute
                    )
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .tint(Theme.Colors.primary)
                }
            }
            .padding(Theme.Spacing.md)
            .glassCard(radius: Theme.Radius.md, padding: 0)
        }
    }

    private var deleteSection: some View {
        Button {
            showDeleteConfirmation = true
        } label: {
            HStack(spacing: Theme.Spacing.sm) {
                Image(systemName: "trash")
                    .font(.system(size: 14, weight: .medium))
                Text("Delete this sunnah")
                    .font(Theme.Typography.callout)
            }
            .foregroundStyle(Theme.Colors.error)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Theme.Colors.error.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(Theme.Typography.headline)
            .foregroundStyle(Theme.Colors.textPrimary)
    }

    private func categoryIcon(for category: String) -> String {
        switch category {
        case "Morning": return "sunrise.fill"
        case "Prayer": return "figure.mind.and.body"
        case "Dhikr": return "hands.sparkles.fill"
        case "Behaviour": return "heart.fill"
        case "Night": return "moon.stars.fill"
        case "Weekly": return "calendar"
        default: return "tag.fill"
        }
    }

    private func confirmSave() {
        guard !titleEn.isEmpty else { return }
        let comps = Calendar.current.dateComponents([.hour, .minute], from: reminderTime)
        let shouldRemind: Bool
        let finalTarget: Int

        if selectedFrequency == .multipleTimes {
            finalTarget = max(1, timeSlots.count)
            shouldRemind = !timeSlots.isEmpty
        } else {
            finalTarget = 1
            shouldRemind = reminderEnabled
        }

        habit.titleEn = titleEn
        habit.titleFr = titleEn
        habit.iconName = selectedIcon
        habit.category = selectedCategory
        habit.frequency = selectedFrequency
        habit.targetPerDay = finalTarget
        habit.weekDay = weekDay
        habit.reminderEnabled = shouldRemind
        habit.reminderHour = comps.hour ?? 8
        habit.reminderMinute = comps.minute ?? 0
        habit.scheduledTimes = timeSlots

        if shouldRemind {
            Task {
                let _ = await requestNotificationPermission()
                onSave()
                dismiss()
            }
        } else {
            onSave()
            dismiss()
        }
    }
}
