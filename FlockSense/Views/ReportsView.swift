//
//  ReportsView.swift
//  FlockSense
//
//  Analytics: weekly trend, group comparison, risk levels, PDF export & share.
//

import SwiftUI

struct ReportsView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @StateObject private var vm = ReportsViewModel()

    @State private var shareItems: [Any] = []
    @State private var showShare = false
    @State private var toastMessage: String?

    var body: some View {
        ScreenScaffold {
            PageHeader(title: "Reports", subtitle: "Trends & welfare analytics",
                       systemIcon: "chart.pie.fill")

            summaryRow

            SegmentedPicker(items: [7, 14, 30], selection: $vm.rangeDays) { "\($0) days" }
                .padding(.horizontal, 16)

            // Weekly trend
            chartCard(title: "Records logged") {
                let pts = vm.weeklyTrend(store)
                if pts.allSatisfy({ $0.value == 0 }) {
                    emptyChart("No records logged in this period.")
                } else { BarChart(points: pts) }
            }

            // Group comparison
            chartCard(title: "Group risk comparison") {
                let pts = vm.groupComparison(store)
                if pts.isEmpty { emptyChart("Add groups to compare.") }
                else { ComparisonBars(points: pts) }
            }

            // Risk levels
            chartCard(title: "Risk distribution") {
                let pts = vm.riskLevels(store)
                if store.groups.isEmpty { emptyChart("No groups yet.") }
                else { BarChart(points: pts) }
            }

            HStack(spacing: 12) {
                PrimaryButton(title: "Export PDF", icon: "doc.fill") { exportPDF() }
                SecondaryButton(title: "Share", icon: "square.and.arrow.up") { shareSummary() }
            }
            .padding(.horizontal, 16)
        }
        .toast($toastMessage)
        .sheet(isPresented: $showShare) { ShareSheet(items: shareItems) }
    }

    private var summaryRow: some View {
        HStack(spacing: 12) {
            StatTile(title: "Welfare", value: "\(Int(store.welfareIndex))",
                     icon: "heart.fill", color: store.flockStatus.color)
            StatTile(title: "Records", value: "\(store.records.count)",
                     icon: "list.bullet", color: Palette.blue)
            StatTile(title: "Alerts", value: "\(store.activeAlerts.count)",
                     icon: "bell.fill", color: Palette.orange)
        }
        .padding(.horizontal, 16)
    }

    private func chartCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: title)
            content()
        }
        .cardStyle().padding(.horizontal, 16)
    }

    private func emptyChart(_ text: String) -> some View {
        Text(text).font(.app(13)).foregroundColor(Palette.textMuted)
            .frame(maxWidth: .infinity).padding(.vertical, 20)
    }

    private func exportPDF() {
        if let url = ReportPDF.generate(store: store, settings: settings) {
            shareItems = [url]; showShare = true
        } else {
            toastMessage = "Could not create PDF"
        }
    }

    private func shareSummary() {
        let text = """
        FlockSense report — \(settings.farmName)
        Welfare index: \(Int(store.welfareIndex))/100 (\(store.flockStatus.title))
        Groups: \(store.groups.count) · Birds: \(store.totalBirds)
        Active alerts: \(store.activeAlerts.count) · Open tasks: \(store.openTaskCount)
        """
        shareItems = [text]; showShare = true
    }
}
