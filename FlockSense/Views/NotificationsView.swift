//
//  NotificationsView.swift
//  FlockSense
//
//  Schedules real local notifications via UNUserNotificationCenter.
//

import SwiftUI
import UserNotifications

struct NotificationsView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var notifications: NotificationManager
    @State private var reminderDate = Date()
    @State private var toastMessage: String?

    private var anyEnabled: Bool {
        settings.dailyCareEnabled || settings.healthCheckEnabled || settings.lowStockEnabled
    }

    var body: some View {
        ScreenScaffold {
            PageHeader(title: "Notifications", subtitle: "Care reminders", systemIcon: "bell.fill")

            statusCard

            VStack(spacing: 0) {
                toggleRow("Daily care reminder", "Feed, water & behavior check",
                          "sun.max.fill", Palette.green, $settings.dailyCareEnabled)
                Divider().background(Palette.divider)
                toggleRow("Weekly health check", "Inspect birds every Monday",
                          "cross.case.fill", Palette.orange, $settings.healthCheckEnabled)
                Divider().background(Palette.divider)
                toggleRow("Stock reminder", "Check feed & medicine every 3 days",
                          "shippingbox.fill", Palette.blue, $settings.lowStockEnabled)
            }
            .cardStyle(padding: 4).padding(.horizontal, 16)

            // Reminder time
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Reminder time")
                DatePicker("", selection: $reminderDate, displayedComponents: [.hourAndMinute])
                    .labelsHidden()
                    .datePickerStyle(WheelDatePickerStyle())
                    .frame(maxHeight: 120)
                    .clipped()
                    .onChange(of: reminderDate) { d in
                        let c = Calendar.current.dateComponents([.hour, .minute], from: d)
                        settings.reminderHour = c.hour ?? 8
                        settings.reminderMinute = c.minute ?? 0
                    }
            }
            .cardStyle().padding(.horizontal, 16)

            VStack(spacing: 10) {
                PrimaryButton(title: "Save & Schedule", icon: "checkmark") { apply() }
                SecondaryButton(title: "Send test notification", icon: "paperplane.fill") {
                    requestThen { notifications.sendTest(); toastMessage = "Test sent (in 3s)" }
                }
            }
            .padding(.horizontal, 16)
        }
        .toast($toastMessage)
        .onAppear {
            notifications.refreshStatus()
            reminderDate = Calendar.current.date(bySettingHour: settings.reminderHour,
                                                  minute: settings.reminderMinute,
                                                  second: 0, of: Date()) ?? Date()
        }
    }

    private var statusCard: some View {
        let authorized = notifications.status == .authorized
        let denied = notifications.status == .denied
        return HStack(spacing: 12) {
            ZStack {
                Circle().fill((authorized ? Palette.green : Palette.statusRisk).opacity(0.16))
                    .frame(width: 44, height: 44)
                Image(systemName: authorized ? "bell.badge.fill" : "bell.slash.fill")
                    .font(.app(18, .bold))
                    .foregroundColor(authorized ? Palette.green : Palette.statusRisk)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(authorized ? "Notifications enabled"
                     : (denied ? "Notifications blocked" : "Permission needed"))
                    .font(.app(15, .semibold)).foregroundColor(Palette.textPrimary)
                Text(denied ? "Enable them in iOS Settings to get reminders."
                     : "We'll remind you about daily flock care.")
                    .font(.app(12)).foregroundColor(Palette.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            if denied {
                Button("Open") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                .font(.app(13, .semibold)).foregroundColor(Palette.blue)
            }
        }
        .cardStyle().padding(.horizontal, 16)
    }

    private func toggleRow(_ title: String, _ subtitle: String, _ icon: String,
                           _ color: Color, _ binding: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(color.opacity(0.16)).frame(width: 38, height: 38)
                Image(systemName: icon).font(.app(15, .bold)).foregroundColor(color)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.app(14, .semibold)).foregroundColor(Palette.textPrimary)
                Text(subtitle).font(.app(11)).foregroundColor(Palette.textMuted)
            }
            Spacer()
            Toggle("", isOn: binding)
                .labelsHidden()
                .toggleStyle(SwitchToggleStyle(tint: Palette.green))
                .onChange(of: binding.wrappedValue) { on in
                    if on { requestThen { } }
                }
        }
        .padding(.horizontal, 12).padding(.vertical, 12)
    }

    private func apply() {
        requestThen {
            notifications.reschedule(daily: settings.dailyCareEnabled,
                                     health: settings.healthCheckEnabled,
                                     lowStock: settings.lowStockEnabled,
                                     hour: settings.reminderHour,
                                     minute: settings.reminderMinute)
            Haptics.success()
            toastMessage = anyEnabled ? "Reminders scheduled" : "Reminders cleared"
        }
    }

    /// Ensures authorization (requesting if needed) then runs the action.
    private func requestThen(_ action: @escaping () -> Void) {
        if notifications.status == .authorized {
            action()
        } else {
            notifications.requestAuthorization { granted in
                if granted { action() }
                else { toastMessage = "Enable notifications in Settings" }
            }
        }
    }
}
