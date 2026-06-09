//
//  ScreenViewModels.swift
//  FlockSense
//
//  ObservableObject view models holding per-screen UI state (filters, ranges,
//  selections) and deriving presentation data from the shared DataStore.
//

import SwiftUI
import Combine

// MARK: - Dashboard

final class DashboardViewModel: ObservableObject {
    var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        switch h {
        case 5..<12:  return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<22: return "Good evening"
        default:      return "Good night"
        }
    }
}

// MARK: - Flock

final class FlockViewModel: ObservableObject {
    @Published var search = ""
    @Published var typeFilter: BirdType? = nil
    @Published var statusFilter: FlockStatus? = nil

    func filtered(_ store: DataStore) -> [BirdGroup] {
        store.groups
            .filter { g in
                (typeFilter == nil || g.birdType == typeFilter) &&
                (statusFilter == nil || store.analysis(for: g.id).status == statusFilter) &&
                (search.isEmpty || g.name.localizedCaseInsensitiveContains(search))
            }
            .sorted { $0.createdAt > $1.createdAt }
    }
}

// MARK: - Behavior / Analysis

final class BehaviorViewModel: ObservableObject {
    @Published var selectedGroupID: UUID? = nil
    @Published var windowDays: Int = 14

    func resolvedGroup(_ store: DataStore) -> BirdGroup? {
        if let id = selectedGroupID, let g = store.group(id) { return g }
        return store.groups.first
    }

    func analysis(_ store: DataStore) -> GroupAnalysis {
        guard let g = resolvedGroup(store) else { return .empty }
        return store.analysis(for: g.id, days: windowDays)
    }

    /// Daily aggression intensity over the window for the line chart.
    func trend(_ store: DataStore) -> [ChartPoint] {
        guard let g = resolvedGroup(store) else { return [] }
        let cal = Calendar.current
        var points: [ChartPoint] = []
        let span = min(windowDays, 7)
        for offset in stride(from: span - 1, through: 0, by: -1) {
            let day = cal.date(byAdding: .day, value: -offset, to: Date()) ?? Date()
            let dayRecs = store.records.filter {
                $0.groupID == g.id && cal.isDate($0.date, inSameDayAs: day)
            }
            let concern = dayRecs.filter { $0.type.isConcerning }.reduce(0) { $0 + $1.value }
            let f = DateFormatter(); f.dateFormat = "E"
            points.append(ChartPoint(label: f.string(from: day), value: concern, color: Palette.statusRisk))
        }
        return points
    }

    func categoryBreakdown(_ store: DataStore) -> [ChartPoint] {
        guard let g = resolvedGroup(store) else { return [] }
        let cutoff = Calendar.current.date(byAdding: .day, value: -windowDays, to: Date()) ?? Date()
        let recs = store.records.filter { $0.groupID == g.id && $0.date >= cutoff }
        return BehaviorCategory.allCases.compactMap { cat in
            let sum = recs.filter { $0.category == cat }.reduce(0) { $0 + $1.value }
            guard sum > 0 else { return nil }
            return ChartPoint(label: cat.title, value: sum, color: cat.color)
        }
    }
}

// MARK: - Tasks

enum TaskFilter: String, CaseIterable { case today = "Today", open = "Open", done = "Done", all = "All" }

final class TasksViewModel: ObservableObject {
    @Published var filter: TaskFilter = .today

    func filtered(_ store: DataStore) -> [CareTask] {
        let cal = Calendar.current
        return store.tasks.filter { t in
            switch filter {
            case .today: return cal.isDateInToday(t.dueDate) || (!t.isDone && t.dueDate < cal.startOfDay(for: Date()))
            case .open:  return !t.isDone
            case .done:  return t.isDone
            case .all:   return true
            }
        }
        .sorted { ($0.isDone ? 1 : 0, $0.dueDate) < ($1.isDone ? 1 : 0, $1.dueDate) }
    }
}

// MARK: - Alerts

final class AlertsViewModel: ObservableObject {
    @Published var showResolved = false
    func filtered(_ store: DataStore) -> [AlertItem] {
        store.alerts
            .filter { showResolved ? true : $0.isActive }
            .sorted {
                if $0.severity.id != $1.severity.id { return severityRank($0.severity) > severityRank($1.severity) }
                return $0.date > $1.date
            }
    }
    private func severityRank(_ s: AlertSeverity) -> Int {
        switch s { case .danger: return 3; case .risk: return 2; case .info: return 1 }
    }
}

// MARK: - Expenses

final class ExpensesViewModel: ObservableObject {
    @Published var category: ExpenseCategory? = nil
    func filtered(_ store: DataStore) -> [Expense] {
        store.expenses
            .filter { category == nil || $0.category == category }
            .sorted { $0.date > $1.date }
    }
}

// MARK: - History

final class HistoryViewModel: ObservableObject {
    @Published var actionFilter: HistoryAction? = nil
    func filtered(_ store: DataStore) -> [HistoryEntry] {
        store.history
            .filter { actionFilter == nil || $0.action == actionFilter }
            .sorted { $0.date > $1.date }
    }
}

// MARK: - Reports

final class ReportsViewModel: ObservableObject {
    @Published var rangeDays: Int = 7

    func weeklyTrend(_ store: DataStore) -> [ChartPoint] {
        let cal = Calendar.current
        var points: [ChartPoint] = []
        for offset in stride(from: rangeDays - 1, through: 0, by: -1) {
            let day = cal.date(byAdding: .day, value: -offset, to: Date()) ?? Date()
            let count = store.records.filter { cal.isDate($0.date, inSameDayAs: day) }.count
            let f = DateFormatter(); f.dateFormat = rangeDays > 7 ? "d" : "E"
            points.append(ChartPoint(label: f.string(from: day), value: Double(count), color: Palette.blue))
        }
        return points
    }

    func groupComparison(_ store: DataStore) -> [ChartPoint] {
        store.groups.map { g in
            let a = store.analysis(for: g.id)
            return ChartPoint(label: g.name, value: max(a.aggressionRisk, a.stressScore),
                              color: a.status.color)
        }
    }

    func riskLevels(_ store: DataStore) -> [ChartPoint] {
        var normal = 0, risk = 0, danger = 0
        for g in store.groups {
            switch store.analysis(for: g.id).status {
            case .normal: normal += 1
            case .risk:   risk += 1
            case .danger: danger += 1
            }
        }
        return [
            ChartPoint(label: "Normal", value: Double(normal), color: Palette.statusNormal),
            ChartPoint(label: "At Risk", value: Double(risk), color: Palette.statusRisk),
            ChartPoint(label: "Critical", value: Double(danger), color: Palette.statusDanger)
        ]
    }
}

// MARK: - Calendar

final class CalendarViewModel: ObservableObject {
    @Published var selectedDate = Date()
    @Published var month = Date()

    private var cal: Calendar { Calendar.current }

    var monthTitle: String {
        let f = DateFormatter(); f.dateFormat = "MMMM yyyy"; return f.string(from: month)
    }

    /// Days to render in the month grid; nil entries are leading blanks.
    var gridDays: [Date?] {
        guard let interval = cal.dateInterval(of: .month, for: month) else { return [] }
        let firstDay = interval.start
        let weekdayOffset = (cal.component(.weekday, from: firstDay) - cal.firstWeekday + 7) % 7
        let daysInMonth = cal.range(of: .day, in: .month, for: month)?.count ?? 30
        var result: [Date?] = Array(repeating: nil, count: weekdayOffset)
        for d in 0..<daysInMonth {
            result.append(cal.date(byAdding: .day, value: d, to: firstDay))
        }
        return result
    }

    var weekdaySymbols: [String] {
        let symbols = cal.veryShortStandaloneWeekdaySymbols
        let start = cal.firstWeekday - 1
        return Array(symbols[start...] + symbols[..<start])
    }

    func step(_ value: Int) {
        if let m = cal.date(byAdding: .month, value: value, to: month) { month = m }
    }
    func goToday() { month = Date(); selectedDate = Date() }
    func isSameDay(_ a: Date, _ b: Date) -> Bool { cal.isDate(a, inSameDayAs: b) }
}
