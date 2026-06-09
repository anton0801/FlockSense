//
//  Models.swift
//  FlockSense
//
//  Domain models and enums.
//

import SwiftUI

// MARK: - Status

enum FlockStatus: String, Codable, CaseIterable, Identifiable {
    case normal, risk, danger
    var id: String { rawValue }
    var title: String {
        switch self {
        case .normal: return "Normal"
        case .risk:   return "At Risk"
        case .danger: return "Critical"
        }
    }
    var color: Color {
        switch self {
        case .normal: return Palette.statusNormal
        case .risk:   return Palette.statusRisk
        case .danger: return Palette.statusDanger
        }
    }
    var icon: String {
        switch self {
        case .normal: return "checkmark.circle.fill"
        case .risk:   return "exclamationmark.triangle.fill"
        case .danger: return "exclamationmark.octagon.fill"
        }
    }
}

// MARK: - Bird type

enum BirdType: String, Codable, CaseIterable, Identifiable {
    case chicken, duck, turkey, goose, quail, guineaFowl
    var id: String { rawValue }
    var title: String {
        switch self {
        case .chicken:     return "Chickens"
        case .duck:        return "Ducks"
        case .turkey:      return "Turkeys"
        case .goose:       return "Geese"
        case .quail:       return "Quail"
        case .guineaFowl:  return "Guinea Fowl"
        }
    }
    var emoji: String {
        switch self {
        case .chicken:    return "🐔"
        case .duck:       return "🦆"
        case .turkey:     return "🦃"
        case .goose:      return "🦢"
        case .quail:      return "🐦"
        case .guineaFowl: return "🐤"
        }
    }
}

// MARK: - Coop condition

enum CoopCondition: String, Codable, CaseIterable, Identifiable {
    case good, fair, poor
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var color: Color {
        switch self {
        case .good: return Palette.statusNormal
        case .fair: return Palette.statusRisk
        case .poor: return Palette.statusDanger
        }
    }
    var status: FlockStatus {
        switch self {
        case .good: return .normal
        case .fair: return .risk
        case .poor: return .danger
        }
    }
}

// MARK: - Behavior

enum BehaviorCategory: String, Codable, CaseIterable, Identifiable {
    case aggression, stress, feeding, social, comfort, health
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var color: Color {
        switch self {
        case .aggression: return Palette.statusDanger
        case .stress:     return Palette.statusRisk
        case .feeding:    return Palette.green
        case .social:     return Palette.blue
        case .comfort:    return Palette.cyan
        case .health:     return Palette.orange
        }
    }
    var icon: String {
        switch self {
        case .aggression: return "bolt.fill"
        case .stress:     return "exclamationmark.triangle.fill"
        case .feeding:    return "fork.knife"
        case .social:     return "person.2.fill"
        case .comfort:    return "leaf.fill"
        case .health:     return "cross.case.fill"
        }
    }
}

enum BehaviorType: String, Codable, CaseIterable, Identifiable {
    case feeding, foraging, dustBathing, preening, vocalizing, eggLaying
    case pecking, featherPlucking, aggression
    case isolation, lethargy, huddling, panting

    var id: String { rawValue }

    var title: String {
        switch self {
        case .feeding:        return "Feeding"
        case .foraging:       return "Foraging"
        case .dustBathing:    return "Dust Bathing"
        case .preening:       return "Preening"
        case .vocalizing:     return "Vocalizing"
        case .eggLaying:      return "Egg Laying"
        case .pecking:        return "Feather Pecking"
        case .featherPlucking:return "Feather Plucking"
        case .aggression:     return "Aggression / Fighting"
        case .isolation:      return "Isolation"
        case .lethargy:       return "Lethargy"
        case .huddling:       return "Excessive Huddling"
        case .panting:        return "Panting / Heat Stress"
        }
    }

    var emoji: String {
        switch self {
        case .feeding:        return "🌾"
        case .foraging:       return "🔎"
        case .dustBathing:    return "🛁"
        case .preening:       return "🪶"
        case .vocalizing:     return "🔊"
        case .eggLaying:      return "🥚"
        case .pecking:        return "⚡️"
        case .featherPlucking:return "✂️"
        case .aggression:     return "💢"
        case .isolation:      return "🚷"
        case .lethargy:       return "😴"
        case .huddling:       return "🧊"
        case .panting:        return "🥵"
        }
    }

    var category: BehaviorCategory {
        switch self {
        case .feeding, .foraging:                 return .feeding
        case .dustBathing, .preening, .eggLaying: return .comfort
        case .vocalizing:                         return .social
        case .pecking, .featherPlucking, .aggression: return .aggression
        case .isolation, .lethargy, .huddling:    return .stress
        case .panting:                            return .health
        }
    }

    /// Negative behaviors that indicate a welfare problem.
    var isConcerning: Bool {
        switch category {
        case .aggression, .stress, .health: return true
        default: return false
        }
    }
}

// MARK: - Tasks

enum TaskCategory: String, Codable, CaseIterable, Identifiable {
    case cleaning, feeding, water, health, maintenance, observation
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var icon: String {
        switch self {
        case .cleaning:    return "sparkles"
        case .feeding:     return "fork.knife"
        case .water:       return "drop.fill"
        case .health:      return "cross.case.fill"
        case .maintenance: return "wrench.and.screwdriver.fill"
        case .observation: return "eye.fill"
        }
    }
    var color: Color {
        switch self {
        case .cleaning:    return Palette.cyan
        case .feeding:     return Palette.green
        case .water:       return Palette.blue
        case .health:      return Palette.orange
        case .maintenance: return Palette.orangeSoft
        case .observation: return Palette.greenActive
        }
    }
}

// MARK: - Calendar events

enum EventType: String, Codable, CaseIterable, Identifiable {
    case care, feeding, treatment, transport
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var icon: String {
        switch self {
        case .care:      return "heart.fill"
        case .feeding:   return "fork.knife"
        case .treatment: return "cross.case.fill"
        case .transport: return "car.fill"
        }
    }
    var color: Color {
        switch self {
        case .care:      return Palette.green
        case .feeding:   return Palette.blue
        case .treatment: return Palette.orange
        case .transport: return Palette.cyan
        }
    }
}

// MARK: - Expenses

enum ExpenseCategory: String, Codable, CaseIterable, Identifiable {
    case feed, medicine, transport, equipment
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var icon: String {
        switch self {
        case .feed:      return "fork.knife"
        case .medicine:  return "pills.fill"
        case .transport: return "car.fill"
        case .equipment: return "shippingbox.fill"
        }
    }
    var color: Color {
        switch self {
        case .feed:      return Palette.green
        case .medicine:  return Palette.orange
        case .transport: return Palette.blue
        case .equipment: return Palette.cyan
        }
    }
}

// MARK: - Health

enum HealthType: String, Codable, CaseIterable, Identifiable {
    case checkup, vaccination, treatment, illness
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var icon: String {
        switch self {
        case .checkup:     return "stethoscope"
        case .vaccination: return "syringe.fill"
        case .treatment:   return "cross.case.fill"
        case .illness:     return "bandage.fill"
        }
    }
    var color: Color {
        switch self {
        case .checkup:     return Palette.green
        case .vaccination: return Palette.blue
        case .treatment:   return Palette.orange
        case .illness:     return Palette.statusDanger
        }
    }
}

// MARK: - Alerts

enum AlertSeverity: String, Codable, CaseIterable, Identifiable {
    case info, risk, danger
    var id: String { rawValue }
    var title: String {
        switch self {
        case .info:   return "Info"
        case .risk:   return "Warning"
        case .danger: return "Critical"
        }
    }
    var color: Color {
        switch self {
        case .info:   return Palette.blue
        case .risk:   return Palette.statusRisk
        case .danger: return Palette.statusDanger
        }
    }
    var icon: String {
        switch self {
        case .info:   return "info.circle.fill"
        case .risk:   return "exclamationmark.triangle.fill"
        case .danger: return "exclamationmark.octagon.fill"
        }
    }
}

// MARK: - Recommendations

enum RecommendationKind: String, Codable, CaseIterable, Identifiable {
    case change, check, add
    var id: String { rawValue }
    var title: String {
        switch self {
        case .change: return "Change"
        case .check:  return "Check"
        case .add:    return "Add"
        }
    }
    var icon: String {
        switch self {
        case .change: return "arrow.triangle.2.circlepath"
        case .check:  return "magnifyingglass"
        case .add:    return "plus.circle.fill"
        }
    }
    var color: Color {
        switch self {
        case .change: return Palette.orange
        case .check:  return Palette.blue
        case .add:    return Palette.green
        }
    }
}

// MARK: - History

enum HistoryAction: String, Codable {
    case created, updated, completed, deleted, resolved
    var title: String { rawValue.capitalized }
    var icon: String {
        switch self {
        case .created:   return "plus.circle.fill"
        case .updated:   return "pencil.circle.fill"
        case .completed: return "checkmark.circle.fill"
        case .deleted:   return "trash.circle.fill"
        case .resolved:  return "checkmark.shield.fill"
        }
    }
    var color: Color {
        switch self {
        case .created:   return Palette.green
        case .updated:   return Palette.blue
        case .completed: return Palette.greenActive
        case .deleted:   return Palette.statusDanger
        case .resolved:  return Palette.cyan
        }
    }
}

// MARK: - Entities

struct BirdGroup: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var birdType: BirdType
    var count: Int
    var ageWeeks: Int
    var coopID: UUID?
    var notes: String = ""
    var photoFile: String? = nil
    var createdAt: Date = Date()

    var ageText: String {
        if ageWeeks >= 52 {
            let years = ageWeeks / 52
            return "\(years) yr"
        }
        return "\(ageWeeks) wk"
    }
}

struct Coop: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var capacity: Int
    var condition: CoopCondition = .good
    var notes: String = ""
    var createdAt: Date = Date()
}

struct BehaviorRecord: Identifiable, Codable, Hashable {
    var id = UUID()
    var groupID: UUID
    var type: BehaviorType
    var value: Double          // intensity / frequency 1...10
    var date: Date = Date()
    var notes: String = ""
    var photoFile: String? = nil
    var category: BehaviorCategory { type.category }
}

struct CareTask: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String
    var detail: String = ""
    var category: TaskCategory = .observation
    var dueDate: Date = Date()
    var isDone: Bool = false
    var groupID: UUID? = nil
}

struct AlertItem: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String
    var message: String
    var severity: AlertSeverity
    var groupID: UUID? = nil
    var date: Date = Date()
    var isResolved: Bool = false
    var snoozedUntil: Date? = nil
    /// System alerts are auto-generated from analysis and re-created automatically.
    var isSystem: Bool = false
    /// Stable identifier for system alerts so user state survives regeneration.
    var key: String? = nil

    var isActive: Bool {
        if isResolved { return false }
        if let s = snoozedUntil, s > Date() { return false }
        return true
    }
}

struct CalendarEvent: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String
    var type: EventType
    var date: Date
    var groupID: UUID? = nil
    var notes: String = ""
}

struct Recommendation: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String
    var body: String
    var kind: RecommendationKind
    var groupID: UUID? = nil
    var isSaved: Bool = false
    var key: String? = nil
    var addedToTasks: Bool = false
}

struct FlockNote: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String
    var text: String
    var date: Date = Date()
    var groupID: UUID? = nil
    var photoFile: String? = nil
}

struct Expense: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String
    var amount: Double
    var category: ExpenseCategory
    var date: Date = Date()
}

struct HealthRecord: Identifiable, Codable, Hashable {
    var id = UUID()
    var groupID: UUID
    var type: HealthType
    var date: Date = Date()
    var notes: String = ""
}

struct EnvironmentReading: Identifiable, Codable, Hashable {
    var id = UUID()
    var coopID: UUID?
    var temperatureC: Double   // stored in Celsius
    var humidity: Double       // percentage
    var date: Date = Date()
    var notes: String = ""
}

struct HistoryEntry: Identifiable, Codable, Hashable {
    var id = UUID()
    var action: HistoryAction
    var entity: String
    var title: String
    var date: Date = Date()
}

// MARK: - Analysis result (computed, not persisted)

struct GroupAnalysis {
    var activityLevel: Double      // 0...100
    var aggressionRisk: Double     // 0...100
    var stressScore: Double        // 0...100
    var recordCount: Int
    var patterns: [String]

    var status: FlockStatus {
        let worst = max(aggressionRisk, stressScore)
        if worst >= 66 { return .danger }
        if worst >= 38 { return .risk }
        return .normal
    }

    static var empty: GroupAnalysis {
        GroupAnalysis(activityLevel: 0, aggressionRisk: 0, stressScore: 0,
                      recordCount: 0, patterns: [])
    }
}
