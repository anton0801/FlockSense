//
//  HistoryView.swift
//  FlockSense
//
//  Chronological activity log.
//

import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var store: DataStore
    @StateObject private var vm = HistoryViewModel()

    private let filters: [HistoryAction?] = [nil, .created, .updated, .completed, .resolved, .deleted]

    var body: some View {
        ScreenScaffold {
            PageHeader(title: "History", subtitle: "\(store.history.count) actions",
                       systemIcon: "clock.arrow.circlepath")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(filters.enumerated()), id: \.offset) { _, action in
                        FilterChip(title: action?.title ?? "All",
                                   color: action?.color ?? Palette.green,
                                   active: vm.actionFilter == action) {
                            vm.actionFilter = action
                        }
                    }
                }
                .padding(.horizontal, 16)
            }

            let entries = vm.filtered(store)
            if entries.isEmpty {
                EmptyStateView(icon: "clock",
                               title: "No history",
                               message: "Your actions across the app will appear here.")
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(entries.enumerated()), id: \.element.id) { idx, entry in
                        HStack(spacing: 12) {
                            VStack(spacing: 0) {
                                ZStack {
                                    Circle().fill(entry.action.color.opacity(0.16)).frame(width: 36, height: 36)
                                    Image(systemName: entry.action.icon).font(.app(14, .bold))
                                        .foregroundColor(entry.action.color)
                                }
                                if idx < entries.count - 1 {
                                    Rectangle().fill(Palette.divider).frame(width: 2)
                                        .frame(maxHeight: .infinity)
                                }
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(entry.action.title) \(entry.entity.lowercased())")
                                    .font(.app(14, .semibold)).foregroundColor(Palette.textPrimary)
                                Text(entry.title).font(.app(12)).foregroundColor(Palette.textSecondary)
                                Text(Format.dateTime(entry.date)).font(.app(10, .medium))
                                    .foregroundColor(Palette.textMuted)
                            }
                            .padding(.bottom, 14)
                            Spacer(minLength: 0)
                        }
                    }
                }
                .padding(16)
                .background(Palette.card)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Palette.divider, lineWidth: 1))
                .padding(.horizontal, 16)
            }
        }
    }
}
