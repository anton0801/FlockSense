//
//  AppSettings.swift
//  FlockSense
//
//  App-wide preferences. Single source of truth, persisted to UserDefaults.
//

import SwiftUI
import Combine

enum SettingsKey {
    static let haptics       = "haptics_enabled"
    static let appearance    = "appearance_mode"
    static let accent        = "accent_theme"
    static let metric        = "use_metric"
    static let celsius       = "use_celsius"
    static let insights      = "show_insights"
    static let farmName      = "farm_name"
    static let dailyCare     = "notif_daily_care"
    static let healthCheck   = "notif_health_check"
    static let lowStock      = "notif_low_stock"
    static let reminderHour  = "notif_reminder_hour"
    static let reminderMin   = "notif_reminder_minute"
    static let onboarding    = "hasCompletedOnboarding"
}

final class AppSettings: ObservableObject {
    private let d = UserDefaults.standard

    @Published var appearance: AppearanceMode {
        didSet { d.set(appearance.rawValue, forKey: SettingsKey.appearance) }
    }
    @Published var accent: AccentTheme {
        didSet { d.set(accent.rawValue, forKey: SettingsKey.accent) }
    }
    @Published var useMetric: Bool {
        didSet { d.set(useMetric, forKey: SettingsKey.metric) }
    }
    @Published var useCelsius: Bool {
        didSet { d.set(useCelsius, forKey: SettingsKey.celsius) }
    }
    @Published var showInsights: Bool {
        didSet { d.set(showInsights, forKey: SettingsKey.insights) }
    }
    @Published var hapticsEnabled: Bool {
        didSet { d.set(hapticsEnabled, forKey: SettingsKey.haptics) }
    }
    @Published var farmName: String {
        didSet { d.set(farmName, forKey: SettingsKey.farmName) }
    }
    @Published var dailyCareEnabled: Bool {
        didSet { d.set(dailyCareEnabled, forKey: SettingsKey.dailyCare) }
    }
    @Published var healthCheckEnabled: Bool {
        didSet { d.set(healthCheckEnabled, forKey: SettingsKey.healthCheck) }
    }
    @Published var lowStockEnabled: Bool {
        didSet { d.set(lowStockEnabled, forKey: SettingsKey.lowStock) }
    }
    @Published var reminderHour: Int {
        didSet { d.set(reminderHour, forKey: SettingsKey.reminderHour) }
    }
    @Published var reminderMinute: Int {
        didSet { d.set(reminderMinute, forKey: SettingsKey.reminderMin) }
    }

    init() {
        appearance = AppearanceMode(rawValue: d.string(forKey: SettingsKey.appearance) ?? "") ?? .system
        accent = AccentTheme(rawValue: d.string(forKey: SettingsKey.accent) ?? "") ?? .green
        useMetric = d.object(forKey: SettingsKey.metric) as? Bool ?? true
        useCelsius = d.object(forKey: SettingsKey.celsius) as? Bool ?? true
        showInsights = d.object(forKey: SettingsKey.insights) as? Bool ?? true
        hapticsEnabled = d.object(forKey: SettingsKey.haptics) as? Bool ?? true
        farmName = d.string(forKey: SettingsKey.farmName) ?? "My Farm"
        dailyCareEnabled = d.object(forKey: SettingsKey.dailyCare) as? Bool ?? false
        healthCheckEnabled = d.object(forKey: SettingsKey.healthCheck) as? Bool ?? false
        lowStockEnabled = d.object(forKey: SettingsKey.lowStock) as? Bool ?? false
        reminderHour = d.object(forKey: SettingsKey.reminderHour) as? Int ?? 8
        reminderMinute = d.object(forKey: SettingsKey.reminderMin) as? Int ?? 0
    }

    var colorScheme: ColorScheme? { appearance.colorScheme }

    // MARK: - Unit formatting

    func temperatureString(_ celsius: Double) -> String {
        if useCelsius { return "\(Int(celsius.rounded()))°C" }
        return "\(Int((celsius * 9 / 5 + 32).rounded()))°F"
    }

    var temperatureUnit: String { useCelsius ? "°C" : "°F" }

    func weightString(kg: Double) -> String {
        if useMetric { return String(format: "%.1f kg", kg) }
        return String(format: "%.1f lb", kg * 2.2046)
    }

    var weightUnit: String { useMetric ? "kg" : "lb" }
}
