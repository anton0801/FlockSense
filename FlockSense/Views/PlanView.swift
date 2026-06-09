//
//  PlanView.swift
//  FlockSense
//
//  Combined Tasks + Calendar planning screen.
//

import SwiftUI

enum PlanTab: String, CaseIterable { case tasks = "Tasks", calendar = "Calendar" }

struct PlanView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var segment: PlanTab = .tasks

    var body: some View {
        ScreenScaffold {
            PageHeader(title: "Plan", subtitle: "Tasks & schedule", systemIcon: "calendar")
            SegmentedPicker(items: PlanTab.allCases, selection: $segment) { $0.rawValue }
                .padding(.horizontal, 16)
            if segment == .tasks { TasksSection() } else { CalendarSection() }
        }
    }
}

// MARK: - Tasks

struct TasksSection: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @StateObject private var vm = TasksViewModel()
    @State private var showAdd = false
    @State private var toastMessage: String?

    var body: some View {
        VStack(spacing: 16) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(TaskFilter.allCases, id: \.self) { f in
                        FilterChip(title: f.rawValue, active: vm.filter == f) { vm.filter = f }
                    }
                }
                .padding(.horizontal, 16)
            }

            PrimaryButton(title: "Add Task", icon: "plus") { showAdd = true }
                .padding(.horizontal, 16)

            let tasks = vm.filtered(store)
            if tasks.isEmpty {
                EmptyStateView(icon: "checklist", title: "No tasks here",
                               message: "Add a task to keep your daily care on track.")
            } else {
                VStack(spacing: 10) {
                    ForEach(tasks) { task in
                        DeletableCard(onDelete: { store.deleteTask(task) }) {
                            TaskRow(task: task) { store.toggleTask(task) }
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .toast($toastMessage)
        .sheet(isPresented: $showAdd) {
            AddTaskView { toastMessage = "Task added" }
                .environmentObject(store).environmentObject(settings)
        }
    }
}

struct TaskRow: View {
    @EnvironmentObject private var store: DataStore
    let task: CareTask
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button {
                Haptics.tap(); onToggle()
            } label: {
                Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.app(22, .semibold))
                    .foregroundColor(task.isDone ? Palette.green : Palette.divider2)
            }
            .buttonStyle(PressStyle())

            VStack(alignment: .leading, spacing: 3) {
                Text(task.title)
                    .font(.app(15, .semibold))
                    .foregroundColor(task.isDone ? Palette.textMuted : Palette.textPrimary)
                    .strikethrough(task.isDone)
                HStack(spacing: 6) {
                    TagChip(text: task.category.title, color: task.category.color, icon: task.category.icon)
                    if let gid = task.groupID {
                        Text(store.groupName(gid)).font(.app(11)).foregroundColor(Palette.textMuted)
                    }
                }
            }
            Spacer()
            Text(Format.relative(task.dueDate)).font(.app(11, .medium)).foregroundColor(Palette.textMuted)
        }
        .cardStyle()
    }
}

// MARK: - Calendar

struct CalendarSection: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @StateObject private var vm = CalendarViewModel()
    @State private var showAdd = false
    @State private var toastMessage: String?

    private let columns = Array(repeating: GridItem(.flexible()), count: 7)

    var body: some View {
        VStack(spacing: 16) {
            // Month header
            HStack {
                CircleIconButton(icon: "chevron.left") { withAnimation { vm.step(-1) } }
                Spacer()
                Text(vm.monthTitle).font(.app(17, .bold)).foregroundColor(Palette.textPrimary)
                Spacer()
                CircleIconButton(icon: "chevron.right") { withAnimation { vm.step(1) } }
            }
            .padding(.horizontal, 16)

            VStack(spacing: 10) {
                HStack {
                    ForEach(vm.weekdaySymbols, id: \.self) { s in
                        Text(s).font(.app(11, .semibold)).foregroundColor(Palette.textMuted)
                            .frame(maxWidth: .infinity)
                    }
                }
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(Array(vm.gridDays.enumerated()), id: \.offset) { _, day in
                        if let day = day {
                            dayCell(day)
                        } else {
                            Color.clear.frame(height: 38)
                        }
                    }
                }
            }
            .cardStyle().padding(.horizontal, 16)

            HStack(spacing: 12) {
                PrimaryButton(title: "Add Event", icon: "plus") { showAdd = true }
                SecondaryButton(title: "Today", icon: "calendar") { withAnimation { vm.goToday() } }
            }
            .padding(.horizontal, 16)

            eventsForSelectedDay
        }
        .toast($toastMessage)
        .sheet(isPresented: $showAdd) {
            AddEventView(date: vm.selectedDate) { toastMessage = "Event added" }
                .environmentObject(store).environmentObject(settings)
        }
    }

    private func dayCell(_ day: Date) -> some View {
        let isSelected = vm.isSameDay(day, vm.selectedDate)
        let isToday = vm.isSameDay(day, Date())
        let dayEvents = store.events(on: day)
        return Button {
            Haptics.tap()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { vm.selectedDate = day }
        } label: {
            VStack(spacing: 3) {
                Text("\(Calendar.current.component(.day, from: day))")
                    .font(.app(14, isSelected ? .bold : .medium))
                    .foregroundColor(isSelected ? .white : (isToday ? settings.accent.main : Palette.textPrimary))
                HStack(spacing: 2) {
                    ForEach(Array(dayEvents.prefix(3).enumerated()), id: \.offset) { _, e in
                        Circle().fill(isSelected ? Color.white : e.type.color).frame(width: 4, height: 4)
                    }
                }
                .frame(height: 5)
            }
            .frame(maxWidth: .infinity).frame(height: 38)
            .background(isSelected ? settings.accent.main : (isToday ? settings.accent.main.opacity(0.12) : Color.clear))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(PressStyle())
    }

    private var eventsForSelectedDay: some View {
        VStack(spacing: 10) {
            SectionHeader(title: Format.date(vm.selectedDate))
            let events = store.events(on: vm.selectedDate)
            if events.isEmpty {
                Text("No events on this day.").font(.app(13)).foregroundColor(Palette.textMuted)
                    .frame(maxWidth: .infinity).padding(.vertical, 14).cardStyle()
            } else {
                ForEach(events) { e in
                    DeletableCard(onDelete: { store.deleteEvent(e) }) { EventRow(event: e) }
                }
            }
        }
        .padding(.horizontal, 16)
    }
}

struct EventRow: View {
    @EnvironmentObject private var store: DataStore
    let event: CalendarEvent
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(event.type.color.opacity(0.16)).frame(width: 42, height: 42)
                Image(systemName: event.type.icon).font(.app(16, .bold)).foregroundColor(event.type.color)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(event.title).font(.app(15, .semibold)).foregroundColor(Palette.textPrimary)
                Text("\(event.type.title) · \(Format.time(event.date))")
                    .font(.app(11)).foregroundColor(Palette.textMuted)
            }
            Spacer()
            if let gid = event.groupID {
                Text(store.groupName(gid)).font(.app(11, .medium)).foregroundColor(Palette.textMuted)
            }
        }
        .cardStyle()
    }
}

// MARK: - Add Task

struct AddTaskView: View {
    @EnvironmentObject private var store: DataStore
    @Environment(\.presentationMode) private var presentationMode
    var onSaved: () -> Void

    @State private var title = ""
    @State private var detail = ""
    @State private var category: TaskCategory = .cleaning
    @State private var dueDate = Date()
    @State private var groupID: UUID? = nil

    private var isValid: Bool { !title.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        NavigationView {
            ZStack {
                AppBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        AppTextField(title: "Task", placeholder: "e.g. Clean coop",
                                     icon: "checklist", text: $title)
                        MenuPickerField(title: "Category", items: TaskCategory.allCases,
                                        selection: $category, label: { $0.title },
                                        icon: { $0.icon })
                        DateField(title: "Due", date: $dueDate, components: [.date, .hourAndMinute])
                        GroupOptionalPicker(groupID: $groupID)
                        AppTextEditor(title: "Details", text: $detail)
                        PrimaryButton(title: "Save Task", icon: "checkmark") { save() }
                            .opacity(isValid ? 1 : 0.5).disabled(!isValid)
                    }
                    .padding(20)
                }
            }
            .navigationBarTitle("Add Task", displayMode: .inline)
            .navigationBarItems(leading: Button("Cancel") { presentationMode.wrappedValue.dismiss() })
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func save() {
        guard isValid else { return }
        store.addTask(CareTask(title: title, detail: detail, category: category,
                               dueDate: dueDate, groupID: groupID))
        Haptics.success(); onSaved(); presentationMode.wrappedValue.dismiss()
    }
}

// MARK: - Add Event

struct AddEventView: View {
    @EnvironmentObject private var store: DataStore
    @Environment(\.presentationMode) private var presentationMode
    var date: Date
    var onSaved: () -> Void

    @State private var title = ""
    @State private var type: EventType = .care
    @State private var eventDate = Date()
    @State private var notes = ""
    @State private var groupID: UUID? = nil

    private var isValid: Bool { !title.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        NavigationView {
            ZStack {
                AppBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        AppTextField(title: "Event", placeholder: "e.g. Vaccination",
                                     icon: "calendar.badge.plus", text: $title)
                        MenuPickerField(title: "Type", items: EventType.allCases,
                                        selection: $type, label: { $0.title }, icon: { $0.icon })
                        DateField(title: "Date & time", date: $eventDate, components: [.date, .hourAndMinute])
                        GroupOptionalPicker(groupID: $groupID)
                        AppTextEditor(title: "Notes", text: $notes)
                        PrimaryButton(title: "Save Event", icon: "checkmark") { save() }
                            .opacity(isValid ? 1 : 0.5).disabled(!isValid)
                    }
                    .padding(20)
                }
            }
            .navigationBarTitle("Add Event", displayMode: .inline)
            .navigationBarItems(leading: Button("Cancel") { presentationMode.wrappedValue.dismiss() })
            .onAppear { eventDate = date }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func save() {
        guard isValid else { return }
        store.addEvent(CalendarEvent(title: title, type: type, date: eventDate,
                                     groupID: groupID, notes: notes))
        Haptics.success(); onSaved(); presentationMode.wrappedValue.dismiss()
    }
}

// MARK: - Shared optional group picker

struct GroupOptionalPicker: View {
    @EnvironmentObject private var store: DataStore
    @Binding var groupID: UUID?
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Group (optional)").font(.app(13, .semibold)).foregroundColor(Palette.textSecondary)
            Menu {
                Button { groupID = nil } label: { Label("No group", systemImage: "xmark") }
                ForEach(store.groups) { g in
                    Button { groupID = g.id } label: { Text("\(g.birdType.emoji)  \(g.name)") }
                }
            } label: {
                HStack {
                    Text(groupID == nil ? "No group" : store.groupName(groupID))
                        .font(.app(15)).foregroundColor(Palette.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down").font(.app(12, .semibold))
                        .foregroundColor(Palette.textMuted)
                }
                .padding(.horizontal, 14).padding(.vertical, 13)
                .background(Palette.cardAlt)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.divider, lineWidth: 1))
            }
        }
    }
}
