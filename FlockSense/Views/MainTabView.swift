//
//  MainTabView.swift
//  FlockSense
//
//  Custom themed tab bar with five navigation stacks plus a "More" hub.
//

import SwiftUI

enum AppTab: Int, CaseIterable {
    case home, flock, analysis, plan, more
    var title: String {
        switch self {
        case .home:     return "Home"
        case .flock:    return "Flock"
        case .analysis: return "Analysis"
        case .plan:     return "Plan"
        case .more:     return "More"
        }
    }
    var icon: String {
        switch self {
        case .home:     return "house.fill"
        case .flock:    return "square.grid.2x2.fill"
        case .analysis: return "chart.bar.fill"
        case .plan:     return "calendar"
        case .more:     return "ellipsis.circle.fill"
        }
    }
}

struct MainTabView: View {
    @State private var tab: AppTab = .home

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case .home:     stack { DashboardView(switchTab: { tab = $0 }) }
                case .flock:    stack { FlockView() }
                case .analysis: stack { BehaviorAnalysisView() }
                case .plan:     stack { PlanView() }
                case .more:     stack { MoreView() }
                }
            }
            CustomTabBar(selection: $tab)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }

    private func stack<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        NavigationView { content() }
            .navigationViewStyle(StackNavigationViewStyle())
    }
}

// MARK: - Tab bar

struct CustomTabBar: View {
    @Binding var selection: AppTab
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                let selected = tab == selection
                Button {
                    Haptics.tap()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { selection = tab }
                } label: {
                    VStack(spacing: 4) {
                        ZStack {
                            if selected {
                                Circle().fill(settings.accent.main.opacity(0.18))
                                    .frame(width: 40, height: 40)
                            }
                            Image(systemName: tab.icon)
                                .font(.app(18, .semibold))
                                .foregroundColor(selected ? settings.accent.main : Palette.textMuted)
                                .scaleEffect(selected ? 1.05 : 1)
                        }
                        .frame(height: 40)
                        Text(tab.title)
                            .font(.app(10, .semibold))
                            .foregroundColor(selected ? settings.accent.main : Palette.textMuted)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(PressStyle())
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .background(
            Palette.card
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .shadow(color: Palette.softShadow, radius: 16, y: -2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(Palette.divider, lineWidth: 1)
        )
        .padding(.horizontal, 14)
        .padding(.bottom, 6)
    }
}

// MARK: - More hub

struct MoreView: View {
    @EnvironmentObject private var store: DataStore

    private struct Item: Identifiable {
        let id = UUID()
        let title: String
        let subtitle: String
        let icon: String
        let color: Color
        let destination: AnyView
    }

    private var items: [Item] {
        [
            Item(title: "Coops & Housing", subtitle: "\(store.coops.count) coops",
                 icon: "house.fill", color: Palette.green, destination: AnyView(CoopsView())),
            Item(title: "Alerts", subtitle: "\(store.activeAlerts.count) active",
                 icon: "exclamationmark.triangle.fill", color: Palette.statusRisk,
                 destination: AnyView(AlertsView())),
            Item(title: "Recommendations", subtitle: "Advice for your flock",
                 icon: "lightbulb.fill", color: Palette.orange,
                 destination: AnyView(RecommendationsView())),
            Item(title: "Notes & Photos", subtitle: "\(store.notes.count) notes",
                 icon: "note.text", color: Palette.blue, destination: AnyView(NotesView())),
            Item(title: "Reports", subtitle: "Trends & export",
                 icon: "chart.pie.fill", color: Palette.cyan, destination: AnyView(ReportsView())),
            Item(title: "Expenses", subtitle: Format.money(store.totalExpenses),
                 icon: "dollarsign.circle.fill", color: Palette.green,
                 destination: AnyView(ExpensesView())),
            Item(title: "Environment", subtitle: "Temp & humidity",
                 icon: "thermometer", color: Palette.blue, destination: AnyView(EnvironmentView())),
            Item(title: "Health", subtitle: "\(store.health.count) records",
                 icon: "cross.case.fill", color: Palette.statusDanger,
                 destination: AnyView(HealthView())),
            Item(title: "History", subtitle: "Activity log",
                 icon: "clock.arrow.circlepath", color: Palette.textSecondary,
                 destination: AnyView(HistoryView())),
            Item(title: "Notifications", subtitle: "Reminders",
                 icon: "bell.fill", color: Palette.orange, destination: AnyView(NotificationsView())),
            Item(title: "Settings", subtitle: "Appearance & data",
                 icon: "gearshape.fill", color: Palette.textSecondary,
                 destination: AnyView(SettingsView()))
        ]
    }

    var body: some View {
        ScreenScaffold {
            PageHeader(title: "More", subtitle: "Tools & settings", systemIcon: "square.grid.3x3.fill")
            VStack(spacing: 10) {
                ForEach(items) { item in
                    NavigationLink(destination: item.destination) {
                        HStack(spacing: 14) {
                            ZStack {
                                Circle().fill(item.color.opacity(0.16)).frame(width: 42, height: 42)
                                Image(systemName: item.icon).font(.app(16, .bold)).foregroundColor(item.color)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title).font(.app(15, .semibold)).foregroundColor(Palette.textPrimary)
                                Text(item.subtitle).font(.app(12)).foregroundColor(Palette.textMuted)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.app(13, .semibold)).foregroundColor(Palette.textMuted)
                        }
                        .cardStyle()
                    }
                    .buttonStyle(PressStyle())
                }
            }
            .padding(.horizontal, 16)
        }
    }
}
