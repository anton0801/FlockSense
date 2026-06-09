//
//  FlockSenseApp.swift
//  FlockSense
//
//  App entry point. Wires app-wide state and applies the chosen appearance.
//

import SwiftUI

@main
struct FlockSenseApp: App {
    @StateObject private var settings = AppSettings()
    @StateObject private var store = DataStore()
    @StateObject private var notifications = NotificationManager.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(settings)
                .environmentObject(store)
                .environmentObject(notifications)
                .preferredColorScheme(settings.colorScheme)
                .accentColor(settings.accent.main)
        }
    }
}
