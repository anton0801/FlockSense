//
//  DataStore+Analysis.swift
//  FlockSense
//
//  Behavior analysis engine, derived alerts/recommendations and seed data.
//

import SwiftUI

extension DataStore {

    // MARK: - Per-group analysis

    func analysis(for groupID: UUID, days: Int = 14) -> GroupAnalysis {
        let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        let recs = records.filter { $0.groupID == groupID && $0.date >= cutoff }
        guard !recs.isEmpty else {
            return GroupAnalysis(activityLevel: 0, aggressionRisk: 0, stressScore: 0,
                                 recordCount: 0,
                                 patterns: ["No behavior logged in the last \(days) days."])
        }

        let aggressionSum = recs.filter { $0.category == .aggression }.reduce(0) { $0 + $1.value }
        let stressSum = recs.filter { $0.category == .stress || $0.category == .health }
            .reduce(0) { $0 + $1.value }
        let positiveSum = recs.filter { !$0.type.isConcerning }.reduce(0) { $0 + $1.value }
        let lowEnergySum = recs.filter {
            [.lethargy, .isolation, .huddling, .panting].contains($0.type)
        }.reduce(0) { $0 + $1.value }

        let aggressionRisk = min(100, aggressionSum * 2.6)
        let stressScore = min(100, stressSum * 2.4)
        let activityLevel = max(0, min(100, 48 + positiveSum * 2.2 - lowEnergySum * 2.0 - aggressionSum * 0.6))

        return GroupAnalysis(activityLevel: activityLevel,
                             aggressionRisk: aggressionRisk,
                             stressScore: stressScore,
                             recordCount: recs.count,
                             patterns: patterns(recs, aggressionRisk, stressScore, activityLevel))
    }

    private func patterns(_ recs: [BehaviorRecord], _ aggr: Double,
                          _ stress: Double, _ activity: Double) -> [String] {
        var out: [String] = []
        let counts = Dictionary(grouping: recs, by: { $0.type }).mapValues { $0.count }
        if let top = counts.max(by: { $0.value < $1.value }) {
            out.append("Most logged: \(top.key.title) (\(top.value)×)")
        }
        let threeDaysAgo = Calendar.current.date(byAdding: .day, value: -3, to: Date()) ?? Date()
        let recentAggr = recs.filter { $0.date >= threeDaysAgo && $0.category == .aggression }.count
        if recentAggr >= 2 {
            out.append("Aggression incidents are clustering in the last 3 days.")
        }
        if aggr >= 38 {
            out.append("Feather pecking detected — likely overcrowding, boredom or low protein.")
        }
        if stress >= 38 {
            out.append("Stress signals elevated — review temperature, ventilation and space.")
        }
        if activity < 35 {
            out.append("Activity is below normal — watch for illness or heat stress.")
        }
        if out.count <= 1 {
            out.append("Behavior is within a healthy range. Keep monitoring daily.")
        }
        return out
    }

    // MARK: - Flock-wide

    var worstRisk: Double {
        guard !groups.isEmpty else { return 0 }
        return groups.map { a -> Double in
            let an = analysis(for: a.id)
            return max(an.aggressionRisk, an.stressScore)
        }.max() ?? 0
    }

    var welfareIndex: Double { max(0, 100 - worstRisk) }

    var flockStatus: FlockStatus {
        let w = worstRisk
        if w >= 66 { return .danger }
        if w >= 38 { return .risk }
        return .normal
    }

    var averageActivity: Double {
        let active = groups.map { analysis(for: $0.id) }.filter { $0.recordCount > 0 }
        guard !active.isEmpty else { return 0 }
        return active.reduce(0) { $0 + $1.activityLevel } / Double(active.count)
    }

    // MARK: - Recompute derived data

    func recompute() {
        recomputeAlerts()
        recomputeRecommendations()
    }

    private func recomputeAlerts() {
        let cal = Calendar.current
        let now = Date()
        var desired: [AlertItem] = []

        func sys(_ key: String, _ title: String, _ msg: String,
                 _ sev: AlertSeverity, _ group: UUID?) {
            desired.append(AlertItem(title: title, message: msg, severity: sev,
                                     groupID: group, date: now, isSystem: true, key: key))
        }

        for g in groups {
            let a = analysis(for: g.id)
            if a.status == .danger {
                sys("risk-\(g.id)", "\(g.name): critical behavior",
                    a.patterns.first ?? "High aggression or stress detected.", .danger, g.id)
            } else if a.status == .risk {
                sys("risk-\(g.id)", "\(g.name): elevated risk",
                    a.patterns.first ?? "Behavior trending toward risk.", .risk, g.id)
            }
            let last = records.filter { $0.groupID == g.id }.map { $0.date }.max()
            let sixAgo = cal.date(byAdding: .day, value: -6, to: now) ?? now
            if let last = last {
                if last < sixAgo {
                    sys("stale-\(g.id)", "\(g.name): no recent observations",
                        "No behavior logged in 6+ days. Add a quick observation.", .info, g.id)
                }
            } else {
                sys("stale-\(g.id)", "\(g.name): never observed",
                    "Add the first behavior record to enable analysis.", .info, g.id)
            }
        }

        for c in coops where c.condition == .poor {
            sys("coop-\(c.id)", "\(c.name) needs attention",
                "Coop condition is marked poor — clean and inspect.", .risk, nil)
        }
        for c in coops where occupied(c) > c.capacity && c.capacity > 0 {
            sys("cap-\(c.id)", "\(c.name) over capacity",
                "Holding \(occupied(c)) birds in space for \(c.capacity). Overcrowding raises pecking.",
                .risk, nil)
        }

        let startToday = cal.startOfDay(for: now)
        let overdue = tasks.filter { !$0.isDone && $0.dueDate < startToday }
        if !overdue.isEmpty {
            sys("overdue", "\(overdue.count) overdue task\(overdue.count == 1 ? "" : "s")",
                "Some care tasks are past due. Tap to review.", .risk, nil)
        }

        let twoWeeks = cal.date(byAdding: .day, value: -14, to: now) ?? now
        let feedRecent = expenses.contains { $0.category == .feed && $0.date >= twoWeeks }
        if !groups.isEmpty && !feedRecent {
            sys("low-feed", "Feed stock check",
                "No feed purchase logged in 14 days — verify stock levels.", .info, nil)
        }

        var merged = alerts.filter { !$0.isSystem }
        for d in desired {
            if let ex = alerts.first(where: { $0.isSystem && $0.key == d.key }) {
                var m = d
                m.id = ex.id
                m.isResolved = ex.isResolved
                m.snoozedUntil = ex.snoozedUntil
                m.date = ex.date
                merged.append(m)
            } else {
                merged.append(d)
            }
        }
        alerts = merged
    }

    private func recomputeRecommendations() {
        var desired: [Recommendation] = []
        func rec(_ key: String, _ kind: RecommendationKind, _ title: String,
                 _ body: String, _ group: UUID?) {
            desired.append(Recommendation(title: title, body: body, kind: kind,
                                          groupID: group, key: key))
        }

        for g in groups {
            let a = analysis(for: g.id)
            if a.aggressionRisk >= 38 {
                rec("agg-\(g.id)", .change, "\(g.name): curb feather pecking",
                    "Hang greens or pecking blocks, add 25% more floor space per bird, and raise dietary protein toward 18%.",
                    g.id)
                rec("agginj-\(g.id)", .check, "\(g.name): check for injuries",
                    "Isolate any bird with blood-stained feathers — pecking escalates fast once blood appears.",
                    g.id)
            }
            if a.stressScore >= 38 {
                rec("stress-\(g.id)", .change, "\(g.name): reduce stress load",
                    "Improve ventilation, provide shade, keep a steady light cycle and minimise handling for a few days.",
                    g.id)
            }
            if a.activityLevel < 35 && a.recordCount > 0 {
                rec("act-\(g.id)", .add, "\(g.name): enrich the environment",
                    "Add perches, a dust bath and scatter-feed to lift foraging activity and reduce boredom.",
                    g.id)
            }
        }
        if desired.isEmpty && !groups.isEmpty {
            rec("gen-water", .check, "Daily water check",
                "Confirm clean water is flowing and lines aren't blocked — dehydration drives aggression.", nil)
            rec("gen-obs", .add, "Log a daily observation",
                "A 30-second daily behavior note makes the risk analysis far more accurate.", nil)
        }

        var result: [Recommendation] = []
        for d in desired {
            if let ex = recommendations.first(where: { $0.key != nil && $0.key == d.key }) {
                var m = d
                m.id = ex.id
                m.isSaved = ex.isSaved
                m.addedToTasks = ex.addedToTasks
                result.append(m)
            } else {
                result.append(d)
            }
        }
        for r in recommendations where r.isSaved && !result.contains(where: { $0.key == r.key }) {
            result.append(r)
        }
        recommendations = result
    }

    // MARK: - Seed

    func seed() {
        func daysAgo(_ n: Int, hour: Int = 9) -> Date {
            let cal = Calendar.current
            let base = cal.date(byAdding: .day, value: -n, to: Date()) ?? Date()
            return cal.date(bySettingHour: hour, minute: 0, second: 0, of: base) ?? base
        }

        let coopA = Coop(name: "North Barn", capacity: 40, condition: .good,
                         notes: "Main laying house with nest boxes.")
        let coopB = Coop(name: "Duck Pond House", capacity: 20, condition: .fair,
                         notes: "Near the pond, needs better drainage.")
        let coopC = Coop(name: "Brooder Shed", capacity: 30, condition: .good,
                         notes: "Heat lamp area for young birds.")
        coops = [coopA, coopB, coopC]

        let layers = BirdGroup(name: "Brown Layers", birdType: .chicken, count: 32,
                               ageWeeks: 28, coopID: coopA.id,
                               notes: "Main egg producers.", createdAt: daysAgo(60))
        let ducks = BirdGroup(name: "Pekin Ducks", birdType: .duck, count: 14,
                              ageWeeks: 18, coopID: coopB.id,
                              notes: "Free-range during the day.", createdAt: daysAgo(40))
        let chicks = BirdGroup(name: "Spring Chicks", birdType: .chicken, count: 26,
                               ageWeeks: 5, coopID: coopC.id,
                               notes: "Under heat lamp.", createdAt: daysAgo(20))
        let turkeys = BirdGroup(name: "Bronze Turkeys", birdType: .turkey, count: 8,
                                ageWeeks: 22, coopID: coopA.id,
                                notes: "Holiday stock.", createdAt: daysAgo(50))
        groups = [layers, ducks, chicks, turkeys]

        var recs: [BehaviorRecord] = []
        // Brown Layers — trending toward aggression/risk
        recs.append(BehaviorRecord(groupID: layers.id, type: .pecking, value: 6, date: daysAgo(1)))
        recs.append(BehaviorRecord(groupID: layers.id, type: .pecking, value: 7, date: daysAgo(2)))
        recs.append(BehaviorRecord(groupID: layers.id, type: .featherPlucking, value: 5, date: daysAgo(3)))
        recs.append(BehaviorRecord(groupID: layers.id, type: .feeding, value: 7, date: daysAgo(1)))
        recs.append(BehaviorRecord(groupID: layers.id, type: .eggLaying, value: 8, date: daysAgo(2)))
        recs.append(BehaviorRecord(groupID: layers.id, type: .dustBathing, value: 6, date: daysAgo(4)))
        // Pekin Ducks — healthy/active
        recs.append(BehaviorRecord(groupID: ducks.id, type: .foraging, value: 8, date: daysAgo(1)))
        recs.append(BehaviorRecord(groupID: ducks.id, type: .preening, value: 7, date: daysAgo(2)))
        recs.append(BehaviorRecord(groupID: ducks.id, type: .vocalizing, value: 5, date: daysAgo(3)))
        recs.append(BehaviorRecord(groupID: ducks.id, type: .feeding, value: 7, date: daysAgo(2)))
        // Spring Chicks — some stress (huddling/lethargy)
        recs.append(BehaviorRecord(groupID: chicks.id, type: .huddling, value: 6, date: daysAgo(1)))
        recs.append(BehaviorRecord(groupID: chicks.id, type: .lethargy, value: 4, date: daysAgo(2)))
        recs.append(BehaviorRecord(groupID: chicks.id, type: .feeding, value: 6, date: daysAgo(1)))
        recs.append(BehaviorRecord(groupID: chicks.id, type: .vocalizing, value: 7, date: daysAgo(3)))
        // Turkeys — normal
        recs.append(BehaviorRecord(groupID: turkeys.id, type: .foraging, value: 6, date: daysAgo(2)))
        recs.append(BehaviorRecord(groupID: turkeys.id, type: .preening, value: 5, date: daysAgo(4)))
        records = recs

        tasks = [
            CareTask(title: "Clean North Barn", category: .cleaning,
                     dueDate: daysAgo(0), groupID: layers.id),
            CareTask(title: "Check water lines", category: .water, dueDate: daysAgo(0)),
            CareTask(title: "Prepare layer feed", category: .feeding,
                     dueDate: daysAgo(0), groupID: layers.id),
            CareTask(title: "Inspect duck house drainage", category: .maintenance,
                     dueDate: daysAgo(-1), groupID: ducks.id),
            CareTask(title: "Weigh spring chicks", category: .observation,
                     dueDate: daysAgo(-2), isDone: false, groupID: chicks.id),
            CareTask(title: "Refresh bedding", category: .cleaning,
                     dueDate: daysAgo(2), isDone: true)
        ]

        events = [
            CalendarEvent(title: "Vitamin supplement", type: .care, date: daysAgo(-1), groupID: layers.id),
            CalendarEvent(title: "Feed delivery", type: .feeding, date: daysAgo(-3)),
            CalendarEvent(title: "Deworming", type: .treatment, date: daysAgo(-5), groupID: ducks.id),
            CalendarEvent(title: "Move turkeys to pasture", type: .transport, date: daysAgo(-7), groupID: turkeys.id),
            CalendarEvent(title: "Coop inspection", type: .care, date: daysAgo(2))
        ]

        expenses = [
            Expense(title: "Layer pellets 25kg", amount: 38.5, category: .feed, date: daysAgo(16)),
            Expense(title: "Poultry vitamins", amount: 14.0, category: .medicine, date: daysAgo(10)),
            Expense(title: "Feed run fuel", amount: 22.0, category: .transport, date: daysAgo(8)),
            Expense(title: "New waterer", amount: 31.5, category: .equipment, date: daysAgo(5)),
            Expense(title: "Wormer solution", amount: 18.75, category: .medicine, date: daysAgo(3))
        ]

        notes = [
            FlockNote(title: "Pecking near feeder", text: "Two hens chasing a smaller one at the feeder around dusk. Added a second feeder.", date: daysAgo(1), groupID: layers.id),
            FlockNote(title: "Ducks loving the rain", text: "Very active foraging after the morning shower.", date: daysAgo(2), groupID: ducks.id)
        ]

        health = [
            HealthRecord(groupID: layers.id, type: .vaccination, date: daysAgo(30), notes: "Newcastle disease booster."),
            HealthRecord(groupID: ducks.id, type: .checkup, date: daysAgo(12), notes: "All healthy, good weight."),
            HealthRecord(groupID: chicks.id, type: .treatment, date: daysAgo(4), notes: "Started coccidiostat in water.")
        ]

        environment = [
            EnvironmentReading(coopID: coopA.id, temperatureC: 21, humidity: 58, date: daysAgo(0), notes: "Comfortable."),
            EnvironmentReading(coopID: coopB.id, temperatureC: 19, humidity: 72, date: daysAgo(1), notes: "Humid near pond."),
            EnvironmentReading(coopID: coopC.id, temperatureC: 30, humidity: 50, date: daysAgo(0), notes: "Heat lamp running.")
        ]

        history = [
            HistoryEntry(action: .created, entity: "Group", title: "Brown Layers", date: daysAgo(60)),
            HistoryEntry(action: .created, entity: "Coop", title: "North Barn", date: daysAgo(60)),
            HistoryEntry(action: .completed, entity: "Task", title: "Refresh bedding", date: daysAgo(2))
        ]

        save()
    }
}
