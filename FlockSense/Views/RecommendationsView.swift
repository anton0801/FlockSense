//
//  RecommendationsView.swift
//  FlockSense
//
//  Actionable advice derived from behavior analysis.
//

import SwiftUI

struct RecommendationsView: View {
    @EnvironmentObject private var store: DataStore
    @State private var toastMessage: String?
    @State private var filterSaved = false

    var body: some View {
        ScreenScaffold {
            PageHeader(title: "Recommendations",
                       subtitle: "What to change, check & add",
                       systemIcon: "lightbulb.fill")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    FilterChip(title: "All", active: !filterSaved) { filterSaved = false }
                    FilterChip(title: "Saved", color: Palette.orange, active: filterSaved) { filterSaved = true }
                }
                .padding(.horizontal, 16)
            }

            let recs = store.recommendations.filter { filterSaved ? $0.isSaved : true }
                .sorted { ($0.isSaved ? 0 : 1) < ($1.isSaved ? 0 : 1) }
            if recs.isEmpty {
                EmptyStateView(icon: "lightbulb",
                               title: filterSaved ? "Nothing saved" : "No recommendations",
                               message: filterSaved
                                ? "Tap the bookmark on any tip to save it here."
                                : "Log more behavior and tips will appear automatically.")
            } else {
                VStack(spacing: 12) {
                    ForEach(recs) { rec in card(rec) }
                }
                .padding(.horizontal, 16)
            }
        }
        .toast($toastMessage)
    }

    private func card(_ rec: Recommendation) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                ZStack {
                    Circle().fill(rec.kind.color.opacity(0.16)).frame(width: 40, height: 40)
                    Image(systemName: rec.kind.icon).font(.app(15, .bold)).foregroundColor(rec.kind.color)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(rec.title).font(.app(15, .semibold)).foregroundColor(Palette.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    if let gid = rec.groupID {
                        Text(store.groupName(gid)).font(.app(11)).foregroundColor(Palette.textMuted)
                    }
                }
                Spacer()
                Button {
                    Haptics.tap(); store.toggleSaveRecommendation(rec)
                    toastMessage = rec.isSaved ? "Removed" : "Saved"
                } label: {
                    Image(systemName: rec.isSaved ? "bookmark.fill" : "bookmark")
                        .font(.app(16, .semibold))
                        .foregroundColor(rec.isSaved ? Palette.orange : Palette.textMuted)
                }
            }
            Text(rec.body).font(.app(13)).foregroundColor(Palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                TagChip(text: rec.kind.title, color: rec.kind.color, icon: rec.kind.icon)
                Spacer()
                Button {
                    Haptics.success(); store.addRecommendationToTasks(rec)
                    toastMessage = "Added to tasks"
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: rec.addedToTasks ? "checkmark" : "plus")
                        Text(rec.addedToTasks ? "In tasks" : "Add to Tasks").font(.app(13, .semibold))
                    }
                    .foregroundColor(rec.addedToTasks ? Palette.textMuted : .white)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(rec.addedToTasks ? Palette.secondaryBtn : Palette.green)
                    .clipShape(Capsule())
                }
                .buttonStyle(PressStyle())
                .disabled(rec.addedToTasks)
            }
        }
        .cardStyle()
    }
}
