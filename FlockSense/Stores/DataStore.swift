//
//  DataStore.swift
//  FlockSense
//
//  Central observable repository: persistence, CRUD, history and analysis.
//

import SwiftUI
import Combine

final class DataStore: ObservableObject {
    @Published var groups: [BirdGroup] = []
    @Published var coops: [Coop] = []
    @Published var records: [BehaviorRecord] = []
    @Published var tasks: [CareTask] = []
    @Published var alerts: [AlertItem] = []
    @Published var events: [CalendarEvent] = []
    @Published var recommendations: [Recommendation] = []
    @Published var notes: [FlockNote] = []
    @Published var expenses: [Expense] = []
    @Published var health: [HealthRecord] = []
    @Published var environment: [EnvironmentReading] = []
    @Published var history: [HistoryEntry] = []

    private var fileURL: URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("flocksense_store.json")
    }

    // MARK: - Snapshot

    private struct Snapshot: Codable {
        var groups: [BirdGroup]
        var coops: [Coop]
        var records: [BehaviorRecord]
        var tasks: [CareTask]
        var alerts: [AlertItem]
        var events: [CalendarEvent]
        var recommendations: [Recommendation]
        var notes: [FlockNote]
        var expenses: [Expense]
        var health: [HealthRecord]
        var environment: [EnvironmentReading]
        var history: [HistoryEntry]
    }

    init() {
        load()
        recompute()
    }

    // MARK: - Persistence

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let snap = try? JSONDecoder().decode(Snapshot.self, from: data) else {
            seed()
            return
        }
        groups = snap.groups
        coops = snap.coops
        records = snap.records
        tasks = snap.tasks
        alerts = snap.alerts
        events = snap.events
        recommendations = snap.recommendations
        notes = snap.notes
        expenses = snap.expenses
        health = snap.health
        environment = snap.environment
        history = snap.history
    }

    func save() {
        let snap = Snapshot(groups: groups, coops: coops, records: records, tasks: tasks,
                            alerts: alerts, events: events, recommendations: recommendations,
                            notes: notes, expenses: expenses, health: health,
                            environment: environment, history: history)
        if let data = try? JSONEncoder().encode(snap) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }

    private func commit() {
        recompute()
        save()
    }

    private func log(_ action: HistoryAction, _ entity: String, _ title: String) {
        history.insert(HistoryEntry(action: action, entity: entity, title: title), at: 0)
        if history.count > 200 { history = Array(history.prefix(200)) }
    }

    // MARK: - Lookups

    func group(_ id: UUID?) -> BirdGroup? { groups.first { $0.id == id } }
    func groupName(_ id: UUID?) -> String { group(id)?.name ?? "Unassigned" }
    func coop(_ id: UUID?) -> Coop? { coops.first { $0.id == id } }
    func coopName(_ id: UUID?) -> String { coop(id)?.name ?? "No coop" }

    func occupied(_ coop: Coop) -> Int {
        groups.filter { $0.coopID == coop.id }.reduce(0) { $0 + $1.count }
    }
    func groups(in coop: Coop) -> [BirdGroup] { groups.filter { $0.coopID == coop.id } }
    func records(for groupID: UUID) -> [BehaviorRecord] {
        records.filter { $0.groupID == groupID }.sorted { $0.date > $1.date }
    }

    var totalBirds: Int { groups.reduce(0) { $0 + $1.count } }

    // MARK: - Groups CRUD

    func addGroup(_ g: BirdGroup) {
        groups.append(g)
        log(.created, "Group", g.name)
        commit()
    }
    func updateGroup(_ g: BirdGroup) {
        guard let i = groups.firstIndex(where: { $0.id == g.id }) else { return }
        groups[i] = g
        log(.updated, "Group", g.name)
        commit()
    }
    func deleteGroup(_ g: BirdGroup) {
        ImageStore.delete(g.photoFile)
        groups.removeAll { $0.id == g.id }
        records.removeAll { $0.groupID == g.id }
        health.removeAll { $0.groupID == g.id }
        log(.deleted, "Group", g.name)
        commit()
    }

    // MARK: - Coops CRUD

    func addCoop(_ c: Coop) { coops.append(c); log(.created, "Coop", c.name); commit() }
    func updateCoop(_ c: Coop) {
        guard let i = coops.firstIndex(where: { $0.id == c.id }) else { return }
        coops[i] = c; log(.updated, "Coop", c.name); commit()
    }
    func deleteCoop(_ c: Coop) {
        coops.removeAll { $0.id == c.id }
        for i in groups.indices where groups[i].coopID == c.id { groups[i].coopID = nil }
        log(.deleted, "Coop", c.name); commit()
    }

    // MARK: - Behavior records

    func addRecord(_ r: BehaviorRecord) {
        records.append(r)
        log(.created, "Behavior", r.type.title)
        commit()
    }
    func deleteRecord(_ r: BehaviorRecord) {
        ImageStore.delete(r.photoFile)
        records.removeAll { $0.id == r.id }
        log(.deleted, "Behavior", r.type.title)
        commit()
    }

    // MARK: - Tasks

    func addTask(_ t: CareTask) { tasks.append(t); log(.created, "Task", t.title); commit() }
    func toggleTask(_ t: CareTask) {
        guard let i = tasks.firstIndex(where: { $0.id == t.id }) else { return }
        tasks[i].isDone.toggle()
        if tasks[i].isDone { log(.completed, "Task", tasks[i].title) }
        commit()
    }
    func deleteTask(_ t: CareTask) {
        tasks.removeAll { $0.id == t.id }; log(.deleted, "Task", t.title); commit()
    }

    var todayTasks: [CareTask] {
        let cal = Calendar.current
        return tasks.filter { !$0.isDone && cal.isDateInToday($0.dueDate) || (!$0.isDone && $0.dueDate < Date()) }
            .sorted { $0.dueDate < $1.dueDate }
    }
    var openTaskCount: Int { tasks.filter { !$0.isDone }.count }

    // MARK: - Events

    func addEvent(_ e: CalendarEvent) { events.append(e); log(.created, "Event", e.title); commit() }
    func deleteEvent(_ e: CalendarEvent) {
        events.removeAll { $0.id == e.id }; log(.deleted, "Event", e.title); commit()
    }
    func events(on day: Date) -> [CalendarEvent] {
        events.filter { Calendar.current.isDate($0.date, inSameDayAs: day) }
            .sorted { $0.date < $1.date }
    }

    // MARK: - Alerts

    func resolveAlert(_ a: AlertItem) {
        guard let i = alerts.firstIndex(where: { $0.id == a.id }) else { return }
        alerts[i].isResolved = true
        log(.resolved, "Alert", a.title)
        save()
        objectWillChange.send()
    }
    func snoozeAlert(_ a: AlertItem, hours: Int = 8) {
        guard let i = alerts.firstIndex(where: { $0.id == a.id }) else { return }
        alerts[i].snoozedUntil = Calendar.current.date(byAdding: .hour, value: hours, to: Date())
        save()
        objectWillChange.send()
    }
    func addAlert(_ a: AlertItem) { alerts.append(a); log(.created, "Alert", a.title); commit() }
    var activeAlerts: [AlertItem] {
        alerts.filter { $0.isActive }.sorted { $0.date > $1.date }
    }

    // MARK: - Recommendations

    func toggleSaveRecommendation(_ r: Recommendation) {
        guard let i = recommendations.firstIndex(where: { $0.id == r.id }) else { return }
        recommendations[i].isSaved.toggle()
        save(); objectWillChange.send()
    }
    func addRecommendationToTasks(_ r: Recommendation) {
        let task = CareTask(title: r.title,
                            detail: r.body,
                            category: r.kind == .check ? .observation : .maintenance,
                            dueDate: Date(),
                            groupID: r.groupID)
        tasks.append(task)
        if let i = recommendations.firstIndex(where: { $0.id == r.id }) {
            recommendations[i].addedToTasks = true
            recommendations[i].isSaved = true
        }
        log(.created, "Task", r.title)
        commit()
    }

    // MARK: - Notes

    func addNote(_ n: FlockNote) { notes.insert(n, at: 0); log(.created, "Note", n.title); commit() }
    func deleteNote(_ n: FlockNote) {
        ImageStore.delete(n.photoFile)
        notes.removeAll { $0.id == n.id }; log(.deleted, "Note", n.title); commit()
    }

    // MARK: - Expenses

    func addExpense(_ e: Expense) { expenses.insert(e, at: 0); log(.created, "Expense", e.title); commit() }
    func deleteExpense(_ e: Expense) {
        expenses.removeAll { $0.id == e.id }; log(.deleted, "Expense", e.title); commit()
    }
    var totalExpenses: Double { expenses.reduce(0) { $0 + $1.amount } }
    func expenseTotal(_ c: ExpenseCategory) -> Double {
        expenses.filter { $0.category == c }.reduce(0) { $0 + $1.amount }
    }

    // MARK: - Health

    func addHealth(_ h: HealthRecord) { health.insert(h, at: 0); log(.created, "Health", h.type.title); commit() }
    func deleteHealth(_ h: HealthRecord) {
        health.removeAll { $0.id == h.id }; log(.deleted, "Health", h.type.title); commit()
    }
    func health(for groupID: UUID) -> [HealthRecord] {
        health.filter { $0.groupID == groupID }.sorted { $0.date > $1.date }
    }

    // MARK: - Environment

    func addEnvironment(_ e: EnvironmentReading) {
        environment.insert(e, at: 0); log(.created, "Environment", "Reading"); commit()
    }
    func deleteEnvironment(_ e: EnvironmentReading) {
        environment.removeAll { $0.id == e.id }; log(.deleted, "Environment", "Reading"); commit()
    }
    var latestEnvironment: EnvironmentReading? {
        environment.sorted { $0.date > $1.date }.first
    }

    // MARK: - Reset

    func resetAll() {
        for g in groups { ImageStore.delete(g.photoFile) }
        for n in notes { ImageStore.delete(n.photoFile) }
        for r in records { ImageStore.delete(r.photoFile) }
        groups = []; coops = []; records = []; tasks = []; alerts = []; events = []
        recommendations = []; notes = []; expenses = []; health = []; environment = []
        history = [HistoryEntry(action: .deleted, entity: "Data", title: "All data cleared")]
        save()
    }

    func exportData() -> Data? {
        let snap = Snapshot(groups: groups, coops: coops, records: records, tasks: tasks,
                            alerts: alerts, events: events, recommendations: recommendations,
                            notes: notes, expenses: expenses, health: health,
                            environment: environment, history: history)
        return try? JSONEncoder().encode(snap)
    }
}
