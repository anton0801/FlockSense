//
//  BehaviorAnalysisView.swift
//  FlockSense
//
//  The core screen: activity, aggression risk, stress score, trends & patterns.
//

import SwiftUI

struct BehaviorAnalysisView: View {
    var initialGroupID: UUID? = nil
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @StateObject private var vm = BehaviorViewModel()

    @State private var showAddRecord = false
    @State private var toastMessage: String?

    var body: some View {
        ScreenScaffold {
            PageHeader(title: "Analysis", subtitle: "Behavior & welfare insights",
                       systemIcon: "chart.bar.fill")

            if store.groups.isEmpty {
                EmptyStateView(icon: "chart.bar",
                               title: "No data to analyze",
                               message: "Add a group and log behavior to unlock analysis.")
            } else {
                groupSelector
                windowSelector

                let analysis = vm.analysis(store)
                statusCard(analysis)
                metricsRow(analysis)
                trendCard
                breakdownCard
                if settings.showInsights { patternsCard(analysis) }
                recentCard

                HStack(spacing: 12) {
                    PrimaryButton(title: "Add Behavior", icon: "plus") { showAddRecord = true }
                    NavigationLink(destination: RecommendationsView()) {
                        HStack(spacing: 8) {
                            Image(systemName: "lightbulb.fill")
                            Text("View Advice").font(.app(16, .semibold))
                        }
                        .foregroundColor(Palette.secondaryBtnText)
                        .frame(maxWidth: .infinity).padding(.vertical, 15)
                        .background(Palette.secondaryBtn)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(PressStyle())
                }
                .padding(.horizontal, 16)
            }
        }
        .toast($toastMessage)
        .onAppear {
            if vm.selectedGroupID == nil {
                vm.selectedGroupID = initialGroupID ?? store.groups.first?.id
            }
        }
        .sheet(isPresented: $showAddRecord) {
            AddRecordView(presetGroupID: vm.resolvedGroup(store)?.id) {
                toastMessage = "Behavior logged"
            }
            .environmentObject(store).environmentObject(settings)
        }
    }

    private var groupSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(store.groups) { g in
                    let active = vm.resolvedGroup(store)?.id == g.id
                    FilterChip(title: "\(g.birdType.emoji) \(g.name)", active: active) {
                        vm.selectedGroupID = g.id
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private var windowSelector: some View {
        SegmentedPicker(items: [7, 14, 30], selection: $vm.windowDays) { "\($0)d" }
            .padding(.horizontal, 16)
    }

    private func statusCard(_ a: GroupAnalysis) -> some View {
        HStack(spacing: 16) {
            RingProgress(value: a.activityLevel / 100, color: a.status.color,
                         label: a.status == .normal ? "OK" : "\(Int(max(a.aggressionRisk, a.stressScore)))",
                         caption: a.status.title)
                .frame(width: 96, height: 96)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: a.status.icon).foregroundColor(a.status.color)
                    Text(a.status.title).font(.app(17, .bold)).foregroundColor(Palette.textPrimary)
                }
                Text(a.recordCount > 0
                     ? "\(a.recordCount) records in the last \(vm.windowDays) days."
                     : "No records in this window yet.")
                    .font(.app(13)).foregroundColor(Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .cardStyle().padding(.horizontal, 16)
    }

    private func metricsRow(_ a: GroupAnalysis) -> some View {
        HStack(spacing: 12) {
            StatTile(title: "Activity", value: "\(Int(a.activityLevel))%",
                     icon: "bolt.heart.fill", color: Palette.green)
            StatTile(title: "Aggression", value: "\(Int(a.aggressionRisk))%",
                     icon: "exclamationmark.triangle.fill", color: Palette.statusDanger)
            StatTile(title: "Stress", value: "\(Int(a.stressScore))%",
                     icon: "waveform.path.ecg", color: Palette.statusRisk)
        }
        .padding(.horizontal, 16)
    }

    private var trendCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Concern trend")
            let points = vm.trend(store)
            if points.allSatisfy({ $0.value == 0 }) {
                Text("No concerning behavior in this period. 🎉")
                    .font(.app(13)).foregroundColor(Palette.textMuted)
                    .frame(maxWidth: .infinity).padding(.vertical, 20)
            } else {
                LineChart(points: points, color: Palette.statusRisk)
            }
        }
        .cardStyle().padding(.horizontal, 16)
    }

    private var breakdownCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Behavior categories")
            let points = vm.categoryBreakdown(store)
            if points.isEmpty {
                Text("Log behavior to see the category breakdown.")
                    .font(.app(13)).foregroundColor(Palette.textMuted)
                    .frame(maxWidth: .infinity).padding(.vertical, 16)
            } else {
                BarChart(points: points)
            }
        }
        .cardStyle().padding(.horizontal, 16)
    }

    private func patternsCard(_ a: GroupAnalysis) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Detected patterns")
            ForEach(Array(a.patterns.enumerated()), id: \.offset) { _, p in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "sparkles").font(.app(13, .semibold))
                        .foregroundColor(settings.accent.main).padding(.top, 2)
                    Text(p).font(.app(14)).foregroundColor(Palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
            }
        }
        .cardStyle().padding(.horizontal, 16)
    }

    private var recentCard: some View {
        VStack(spacing: 10) {
            SectionHeader(title: "Recent records")
            if let g = vm.resolvedGroup(store) {
                let recs = store.records(for: g.id).prefix(6)
                if recs.isEmpty {
                    Text("No records yet.").font(.app(13)).foregroundColor(Palette.textMuted)
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                } else {
                    ForEach(Array(recs)) { r in
                        DeletableCard(onDelete: { store.deleteRecord(r) }) {
                            BehaviorRecordRow(record: r)
                        }
                    }
                }
            }
        }
        .cardStyle().padding(.horizontal, 16)
    }
}
