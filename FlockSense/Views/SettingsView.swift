//
//  SettingsView.swift
//  FlockSense
//
//  Appearance, units, data — every control has a real, persisted effect.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var store: DataStore
    @State private var shareItems: [Any] = []
    @State private var showShare = false
    @State private var showResetConfirm = false
    @State private var toastMessage: String?

    private var appVersion: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        return "Version \(v)"
    }

    var body: some View {
        ScreenScaffold {
            PageHeader(title: "Settings", subtitle: settings.farmName, systemIcon: "gearshape.fill")

            // Farm name
            sectionCard("Farm") {
                AppTextField(title: "Farm name", placeholder: "My Farm",
                             icon: "leaf.fill", text: $settings.farmName)
            }

            // Appearance
            sectionCard("Appearance") {
                VStack(spacing: 14) {
                    SegmentedPicker(items: AppearanceMode.allCases, selection: $settings.appearance) {
                        $0.title
                    }
                    HStack {
                        Text("Accent").font(.app(13, .semibold)).foregroundColor(Palette.textSecondary)
                        Spacer()
                        HStack(spacing: 12) {
                            ForEach(AccentTheme.allCases) { theme in
                                Button {
                                    Haptics.tap()
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                        settings.accent = theme
                                    }
                                } label: {
                                    Circle()
                                        .fill(theme.main)
                                        .frame(width: 30, height: 30)
                                        .overlay(Circle().stroke(Palette.card, lineWidth: 2))
                                        .overlay(Circle().stroke(settings.accent == theme ? theme.main : .clear, lineWidth: 2)
                                            .scaleEffect(1.35))
                                        .shadow(color: theme.glow, radius: settings.accent == theme ? 6 : 0)
                                }
                                .buttonStyle(PressStyle())
                            }
                        }
                    }
                }
            }

            // Units
            sectionCard("Units") {
                VStack(spacing: 14) {
                    pickerRow("Measurement", icon: "ruler.fill") {
                        SegmentedPicker(items: [true, false], selection: $settings.useMetric) {
                            $0 ? "Metric (kg)" : "Imperial (lb)"
                        }
                    }
                    pickerRow("Temperature", icon: "thermometer") {
                        SegmentedPicker(items: [true, false], selection: $settings.useCelsius) {
                            $0 ? "Celsius °C" : "Fahrenheit °F"
                        }
                    }
                }
            }

            // Behavior toggles
            sectionCard("Preferences") {
                VStack(spacing: 4) {
                    settingToggle("Smart insights", "Show detected patterns in Analysis",
                                  "sparkles", $settings.showInsights)
                    Divider().background(Palette.divider)
                    settingToggle("Haptic feedback", "Vibrations on taps and actions",
                                  "hand.tap.fill", $settings.hapticsEnabled)
                }
            }

            // Navigation to notifications
            sectionCard("Reminders") {
                NavigationLink(destination: NotificationsView()) {
                    HStack(spacing: 12) {
                        Image(systemName: "bell.fill").foregroundColor(Palette.orange)
                            .frame(width: 24)
                        Text("Notifications").font(.app(15, .semibold)).foregroundColor(Palette.textPrimary)
                        Spacer()
                        Image(systemName: "chevron.right").font(.app(13, .semibold)).foregroundColor(Palette.textMuted)
                    }
                }
            }

            // Data
            sectionCard("Data") {
                VStack(spacing: 12) {
                    dataButton("Export data", "square.and.arrow.up", Palette.blue) { exportData() }
                    dataButton("Backup to Files", "tray.and.arrow.down.fill", Palette.green) { backup() }
                    dataButton("Reset all data", "trash.fill", Palette.statusDanger) { showResetConfirm = true }
                }
            }

            // Language (English) + about
            sectionCard("About") {
                VStack(spacing: 10) {
                    DetailRow(label: "Language", value: "English", icon: "globe", color: Palette.blue)
                    DetailRow(label: "App", value: appVersion, icon: "info.circle", color: Palette.textMuted)
                    DetailRow(label: "Groups", value: "\(store.groups.count)", icon: "square.grid.2x2.fill", color: Palette.green)
                }
            }
        }
        .toast($toastMessage)
        .sheet(isPresented: $showShare) { ShareSheet(items: shareItems) }
        .actionSheet(isPresented: $showResetConfirm) {
            ActionSheet(title: Text("Reset all data?"),
                        message: Text("This permanently deletes all groups, records, tasks and history."),
                        buttons: [
                            .destructive(Text("Delete everything")) {
                                store.resetAll(); Haptics.warning(); toastMessage = "All data cleared"
                            },
                            .cancel()
                        ])
        }
    }

    // MARK: - Builders

    private func sectionCard<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.app(13, .bold)).foregroundColor(Palette.textMuted)
                .textCase(.uppercase)
            content()
        }
        .cardStyle().padding(.horizontal, 16)
    }

    private func pickerRow<Content: View>(_ title: String, icon: String,
                                          @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: icon).font(.app(13, .semibold)).foregroundColor(Palette.textSecondary)
                Text(title).font(.app(13, .semibold)).foregroundColor(Palette.textSecondary)
            }
            content()
        }
    }

    private func settingToggle(_ title: String, _ subtitle: String, _ icon: String,
                               _ binding: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.app(15, .semibold)).foregroundColor(settings.accent.main)
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.app(14, .semibold)).foregroundColor(Palette.textPrimary)
                Text(subtitle).font(.app(11)).foregroundColor(Palette.textMuted)
            }
            Spacer()
            Toggle("", isOn: binding).labelsHidden()
                .toggleStyle(SwitchToggleStyle(tint: settings.accent.main))
                .onChange(of: binding.wrappedValue) { _ in Haptics.tap() }
        }
        .padding(.vertical, 8)
    }

    private func dataButton(_ title: String, _ icon: String, _ color: Color,
                            _ action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap(); action()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon).foregroundColor(color).frame(width: 24)
                Text(title).font(.app(15, .semibold)).foregroundColor(color == Palette.statusDanger ? color : Palette.textPrimary)
                Spacer()
                Image(systemName: "chevron.right").font(.app(13, .semibold)).foregroundColor(Palette.textMuted)
            }
        }
        .buttonStyle(PressStyle())
    }

    // MARK: - Actions

    private func exportData() {
        guard let data = store.exportData() else { toastMessage = "Export failed"; return }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("FlockSense-data.json")
        do {
            try data.write(to: url, options: .atomic)
            shareItems = [url]; showShare = true
        } catch { toastMessage = "Export failed" }
    }

    private func backup() {
        guard let data = store.exportData() else { toastMessage = "Backup failed"; return }
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let folder = base.appendingPathComponent("Backups", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent("backup.json")
        do {
            try data.write(to: url, options: .atomic)
            shareItems = [url]; showShare = true
            toastMessage = "Backup ready"
        } catch { toastMessage = "Backup failed" }
    }
}
