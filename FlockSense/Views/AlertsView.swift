//
//  AlertsView.swift
//  FlockSense
//
//  Risk and care alerts with resolve / snooze actions.
//

import SwiftUI

struct AlertRow: View {
    let alert: AlertItem
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle().fill(alert.severity.color.opacity(0.16)).frame(width: 42, height: 42)
                Image(systemName: alert.severity.icon).font(.app(16, .bold))
                    .foregroundColor(alert.severity.color)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(alert.title).font(.app(15, .semibold)).foregroundColor(Palette.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(alert.message).font(.app(12)).foregroundColor(Palette.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
                Text(Format.relative(alert.date)).font(.app(10, .medium)).foregroundColor(Palette.textMuted)
            }
            Spacer(minLength: 0)
        }
    }
}

struct AlertsView: View {
    @EnvironmentObject private var store: DataStore
    @StateObject private var vm = AlertsViewModel()
    @State private var toastMessage: String?

    var body: some View {
        ScreenScaffold {
            PageHeader(title: "Alerts",
                       subtitle: "\(store.activeAlerts.count) active",
                       systemIcon: "exclamationmark.triangle.fill")

            Toggle(isOn: $vm.showResolved) {
                Text("Show resolved & snoozed").font(.app(14, .semibold)).foregroundColor(Palette.textSecondary)
            }
            .toggleStyle(SwitchToggleStyle(tint: Palette.green))
            .padding(.horizontal, 16).padding(.vertical, 6)
            .background(Palette.card).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.divider, lineWidth: 1))
            .padding(.horizontal, 16)

            let alerts = vm.filtered(store)
            if alerts.isEmpty {
                EmptyStateView(icon: "checkmark.seal.fill",
                               title: "All clear",
                               message: "No alerts right now. We'll flag risks as they appear.")
            } else {
                VStack(spacing: 12) {
                    ForEach(alerts) { alert in
                        VStack(spacing: 0) {
                            AlertRow(alert: alert)
                            if alert.isActive {
                                HStack(spacing: 10) {
                                    actionButton("Resolve", "checkmark.circle.fill", Palette.green) {
                                        store.resolveAlert(alert); toastMessage = "Resolved"
                                    }
                                    actionButton("Snooze 8h", "clock.fill", Palette.blue) {
                                        store.snoozeAlert(alert); toastMessage = "Snoozed"
                                    }
                                }
                                .padding(.top, 10)
                            } else {
                                HStack(spacing: 6) {
                                    Image(systemName: alert.isResolved ? "checkmark.circle.fill" : "clock.fill")
                                    Text(alert.isResolved ? "Resolved" : "Snoozed")
                                        .font(.app(12, .semibold))
                                    Spacer()
                                }
                                .foregroundColor(Palette.textMuted)
                                .padding(.top, 8)
                            }
                        }
                        .padding(14)
                        .background(Palette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Palette.divider, lineWidth: 1))
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .toast($toastMessage)
    }

    private func actionButton(_ title: String, _ icon: String, _ color: Color,
                              _ action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap(); action()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.app(13, .semibold))
                Text(title).font(.app(13, .semibold))
            }
            .foregroundColor(color)
            .frame(maxWidth: .infinity).padding(.vertical, 9)
            .background(color.opacity(0.14))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(PressStyle())
    }
}
