//
//  NotificationManager.swift
//  FlockSense
//
//  Real local notification scheduling via UNUserNotificationCenter.
//

import SwiftUI
import UserNotifications

final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()

    @Published var status: UNAuthorizationStatus = .notDetermined

    private let center = UNUserNotificationCenter.current()

    enum ID {
        static let dailyCare = "flock_daily_care"
        static let health    = "flock_health_check"
        static let lowStock  = "flock_low_stock"
        static let test      = "flock_test"
    }

    init() { refreshStatus() }

    func refreshStatus() {
        center.getNotificationSettings { s in
            DispatchQueue.main.async { self.status = s.authorizationStatus }
        }
    }

    func requestAuthorization(_ completion: ((Bool) -> Void)? = nil) {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                self.refreshStatus()
                completion?(granted)
            }
        }
    }

    /// Cancels and re-schedules everything from current settings.
    func reschedule(daily: Bool, health: Bool, lowStock: Bool, hour: Int, minute: Int) {
        center.removePendingNotificationRequests(withIdentifiers: [ID.dailyCare, ID.health, ID.lowStock])

        if daily {
            var c = DateComponents(); c.hour = hour; c.minute = minute
            add(ID.dailyCare, "Daily flock care",
                "Time to check feed, water and behavior for your flock.",
                UNCalendarNotificationTrigger(dateMatching: c, repeats: true))
        }
        if health {
            var c = DateComponents(); c.weekday = 2; c.hour = hour; c.minute = minute
            add(ID.health, "Weekly health check",
                "Inspect your birds for injuries, weight and signs of illness.",
                UNCalendarNotificationTrigger(dateMatching: c, repeats: true))
        }
        if lowStock {
            add(ID.lowStock, "Stock reminder",
                "Review feed and medicine stock so you never run low.",
                UNTimeIntervalNotificationTrigger(timeInterval: 60 * 60 * 72, repeats: true))
        }
    }

    func sendTest() {
        add(ID.test, "FlockSense", "Notifications are working — you'll get care reminders here.",
            UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false))
    }

    func cancelAll() {
        center.removeAllPendingNotificationRequests()
    }

    private func add(_ id: String, _ title: String, _ body: String, _ trigger: UNNotificationTrigger) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}
