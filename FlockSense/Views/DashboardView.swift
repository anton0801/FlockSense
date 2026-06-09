//
//  DashboardView.swift
//  FlockSense
//
//  Home overview: welfare metric, quick actions, alerts, groups and tasks.
//

import SwiftUI

struct DashboardView: View {
    var switchTab: (AppTab) -> Void
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @StateObject private var vm = DashboardViewModel()

    @State private var showAddGroup = false
    @State private var showAddRecord = false
    @State private var toastMessage: String?

    var body: some View {
        ScreenScaffold {
            header
            metricCard
            quickActions
            if !store.activeAlerts.isEmpty { alertsBlock }
            groupsBlock
            tasksBlock
        }
        .toast($toastMessage)
        .sheet(isPresented: $showAddGroup) {
            AddGroupView { toastMessage = "Group saved" }
                .environmentObject(store).environmentObject(settings)
        }
        .sheet(isPresented: $showAddRecord) {
            AddRecordView(presetGroupID: nil) { toastMessage = "Behavior logged" }
                .environmentObject(store).environmentObject(settings)
        }
    }

    private var header: some View {
        PageHeader(
            title: vm.greeting,
            subtitle: settings.farmName,
            systemIcon: "leaf.fill",
            trailing: AnyView(StatusBadge(status: store.flockStatus))
        )
    }

    private var metricCard: some View {
        HStack(spacing: 18) {
            RingProgress(value: store.welfareIndex / 100,
                         color: store.flockStatus.color,
                         label: "\(Int(store.welfareIndex.rounded()))",
                         caption: "Welfare")
                .frame(width: 110, height: 110)
            VStack(alignment: .leading, spacing: 10) {
                Text("Flock welfare index")
                    .font(.app(15, .bold)).foregroundColor(Palette.textPrimary)
                Text(welfareMessage)
                    .font(.app(13)).foregroundColor(Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 14) {
                    miniStat("\(store.totalBirds)", "Birds")
                    miniStat("\(store.groups.count)", "Groups")
                    miniStat("\(Int(store.averageActivity.rounded()))%", "Activity")
                }
            }
            Spacer(minLength: 0)
        }
        .cardStyle()
        .padding(.horizontal, 16)
    }

    private var welfareMessage: String {
        switch store.flockStatus {
        case .normal: return "Your flock is calm and behaving normally."
        case .risk:   return "Some groups show early warning signs. Review analysis."
        case .danger: return "Critical behavior detected. Act on the alerts below."
        }
    }

    private func miniStat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 1) {
            Text(value).font(.app(15, .bold)).foregroundColor(settings.accent.main)
            Text(label).font(.app(10, .medium)).foregroundColor(Palette.textMuted)
        }
    }

    private var quickActions: some View {
        HStack(spacing: 12) {
            actionButton("Add Group", "plus.circle.fill", Palette.green) { showAddGroup = true }
            actionButton("Add Record", "square.and.pencil", Palette.blue) { showAddRecord = true }
            actionButton("Alerts", "bell.fill", Palette.orange) { switchTab(.more) }
        }
        .padding(.horizontal, 16)
    }

    private func actionButton(_ title: String, _ icon: String, _ color: Color,
                              _ action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap(); action()
        } label: {
            VStack(spacing: 8) {
                ZStack {
                    Circle().fill(color.opacity(0.16)).frame(width: 46, height: 46)
                    Image(systemName: icon).font(.app(18, .bold)).foregroundColor(color)
                }
                Text(title).font(.app(12, .semibold)).foregroundColor(Palette.textPrimary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Palette.card)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Palette.divider, lineWidth: 1))
        }
        .buttonStyle(PressStyle())
    }

    private var alertsBlock: some View {
        VStack(spacing: 10) {
            SectionHeader(title: "Alerts", actionTitle: "See all") { switchTab(.more) }
            ForEach(store.activeAlerts.prefix(2)) { alert in
                NavigationLink(destination: AlertsView()) {
                    AlertRow(alert: alert).cardStyle()
                }
                .buttonStyle(PressStyle())
            }
        }
        .padding(.horizontal, 16)
    }

    private var groupsBlock: some View {
        VStack(spacing: 10) {
            SectionHeader(title: "Bird Groups", actionTitle: "View all") { switchTab(.flock) }
            if store.groups.isEmpty {
                EmptyStateView(icon: "square.grid.2x2",
                               title: "No groups yet",
                               message: "Add your first bird group to start monitoring.",
                               actionTitle: "Add Group") { showAddGroup = true }
                    .cardStyle().padding(.horizontal, 0)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(store.groups) { group in
                            NavigationLink(destination: GroupDetailView(group: group)) {
                                GroupCard(group: group).frame(width: 210)
                            }
                            .buttonStyle(PressStyle())
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.horizontal, -16)
            }
        }
        .padding(.horizontal, 16)
    }

    private var tasksBlock: some View {
        VStack(spacing: 10) {
            SectionHeader(title: "Today's Tasks", actionTitle: "Plan") { switchTab(.plan) }
            if store.todayTasks.isEmpty {
                Text("All caught up for today 🎉")
                    .font(.app(14)).foregroundColor(Palette.textMuted)
                    .frame(maxWidth: .infinity).padding(.vertical, 18)
                    .cardStyle()
            } else {
                ForEach(store.todayTasks.prefix(4)) { task in
                    TaskRow(task: task) { store.toggleTask(task) }
                }
            }
        }
        .padding(.horizontal, 16)
    }
}
