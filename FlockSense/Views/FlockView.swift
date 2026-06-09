//
//  FlockView.swift
//  FlockSense
//
//  Bird groups list, group card and group detail.
//

import SwiftUI

// MARK: - Reusable group card

struct GroupCard: View {
    @EnvironmentObject private var store: DataStore
    let group: BirdGroup

    var body: some View {
        let analysis = store.analysis(for: group.id)
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                ZStack {
                    Circle().fill(Palette.green.opacity(0.14)).frame(width: 46, height: 46)
                    Text(group.birdType.emoji).font(.system(size: 24))
                }
                Spacer()
                StatusBadge(status: analysis.status)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(group.name).font(.app(16, .bold)).foregroundColor(Palette.textPrimary)
                    .lineLimit(1)
                Text(group.birdType.title).font(.app(12)).foregroundColor(Palette.textMuted)
            }
            HStack(spacing: 14) {
                infoPill("\(group.count)", "birds")
                infoPill(group.ageText, "age")
            }
            HStack(spacing: 5) {
                Image(systemName: "house.fill").font(.app(10, .semibold)).foregroundColor(Palette.textMuted)
                Text(store.coopName(group.coopID)).font(.app(11, .medium)).foregroundColor(Palette.textMuted)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private func infoPill(_ value: String, _ label: String) -> some View {
        HStack(spacing: 3) {
            Text(value).font(.app(14, .bold)).foregroundColor(Palette.textPrimary)
            Text(label).font(.app(11)).foregroundColor(Palette.textMuted)
        }
    }
}

// MARK: - Flock list

struct FlockView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @StateObject private var vm = FlockViewModel()
    @State private var showAdd = false
    @State private var toastMessage: String?

    var body: some View {
        ScreenScaffold {
            PageHeader(title: "Flock", subtitle: "\(store.totalBirds) birds in \(store.groups.count) groups",
                       systemIcon: "square.grid.2x2.fill",
                       trailing: AnyView(CircleIconButton(icon: "plus") { showAdd = true }))

            searchBar
            filterChips

            let groups = vm.filtered(store)
            if groups.isEmpty {
                EmptyStateView(icon: "square.grid.2x2",
                               title: store.groups.isEmpty ? "No groups yet" : "No matches",
                               message: store.groups.isEmpty
                                ? "Add your first bird group to begin monitoring behavior."
                                : "Try changing the filters or search.",
                               actionTitle: store.groups.isEmpty ? "Add Group" : nil) { showAdd = true }
            } else {
                VStack(spacing: 12) {
                    ForEach(groups) { group in
                        NavigationLink(destination: GroupDetailView(group: group)) {
                            DeletableCard(onDelete: { store.deleteGroup(group) }) {
                                GroupCard(group: group)
                            }
                        }
                        .buttonStyle(PressStyle())
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .toast($toastMessage)
        .sheet(isPresented: $showAdd) {
            AddGroupView { toastMessage = "Group saved" }
                .environmentObject(store).environmentObject(settings)
        }
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundColor(Palette.textMuted)
            TextField("Search groups", text: $vm.search)
                .font(.app(15)).foregroundColor(Palette.textPrimary)
            if !vm.search.isEmpty {
                Button { vm.search = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundColor(Palette.textMuted)
                }
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(Palette.card)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.divider, lineWidth: 1))
        .padding(.horizontal, 16)
    }

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(title: "All", active: vm.typeFilter == nil && vm.statusFilter == nil) {
                    vm.typeFilter = nil; vm.statusFilter = nil
                }
                ForEach(FlockStatus.allCases) { st in
                    FilterChip(title: st.title, color: st.color, active: vm.statusFilter == st) {
                        vm.statusFilter = vm.statusFilter == st ? nil : st
                    }
                }
                ForEach(BirdType.allCases) { t in
                    FilterChip(title: "\(t.emoji) \(t.title)", active: vm.typeFilter == t) {
                        vm.typeFilter = vm.typeFilter == t ? nil : t
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }
}

struct FilterChip: View {
    let title: String
    var color: Color = Palette.green
    let active: Bool
    let action: () -> Void
    var body: some View {
        Button {
            Haptics.tap(); withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { action() }
        } label: {
            Text(title)
                .font(.app(13, .semibold))
                .foregroundColor(active ? .white : Palette.textSecondary)
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(active ? color : Palette.card)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(active ? color : Palette.divider, lineWidth: 1))
        }
        .buttonStyle(PressStyle())
    }
}

// MARK: - Group detail

struct GroupDetailView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.presentationMode) private var presentationMode
    let group: BirdGroup

    @State private var showEdit = false
    @State private var showAddRecord = false
    @State private var showDeleteConfirm = false
    @State private var toastMessage: String?

    // Always read the freshest copy from the store.
    private var current: BirdGroup { store.group(group.id) ?? group }

    var body: some View {
        let g = current
        let analysis = store.analysis(for: g.id)
        ScreenScaffold {
            // Hero
            VStack(spacing: 12) {
                if let img = ImageStore.load(g.photoFile) {
                    Image(uiImage: img).resizable().scaledToFill()
                        .frame(height: 150).frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                HStack {
                    ZStack {
                        Circle().fill(Palette.green.opacity(0.16)).frame(width: 60, height: 60)
                        Text(g.birdType.emoji).font(.system(size: 30))
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text(g.name).font(.app(22, .bold)).foregroundColor(Palette.textPrimary)
                        Text("\(g.birdType.title) · \(store.coopName(g.coopID))")
                            .font(.app(13)).foregroundColor(Palette.textMuted)
                    }
                    Spacer()
                    StatusBadge(status: analysis.status)
                }
            }
            .cardStyle().padding(.horizontal, 16)

            // Key facts
            HStack(spacing: 12) {
                StatTile(title: "Birds", value: "\(g.count)", icon: "number", color: Palette.green)
                StatTile(title: "Age", value: g.ageText, icon: "calendar", color: Palette.blue)
                StatTile(title: "Est. weight", value: settings.weightString(kg: estWeight(g)),
                         icon: "scalemass", color: Palette.orange)
            }
            .padding(.horizontal, 16)

            // Behavior snapshot
            VStack(spacing: 12) {
                SectionHeader(title: "Behavior snapshot")
                HStack(spacing: 14) {
                    metric("Activity", analysis.activityLevel, Palette.green)
                    metric("Aggression", analysis.aggressionRisk, Palette.statusDanger)
                    metric("Stress", analysis.stressScore, Palette.statusRisk)
                }
                NavigationLink(destination: BehaviorAnalysisView(initialGroupID: g.id)) {
                    HStack {
                        Image(systemName: "chart.bar.fill")
                        Text("Open full analysis").font(.app(14, .semibold))
                        Spacer()
                        Image(systemName: "chevron.right")
                    }
                    .foregroundColor(settings.accent.main)
                    .padding(.top, 4)
                }
            }
            .cardStyle().padding(.horizontal, 16)

            if !g.notes.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    SectionHeader(title: "Notes")
                    Text(g.notes).font(.app(14)).foregroundColor(Palette.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .cardStyle().padding(.horizontal, 16)
            }

            // Recent behavior
            VStack(spacing: 10) {
                SectionHeader(title: "Recent behavior", actionTitle: "Add") { showAddRecord = true }
                let recs = store.records(for: g.id).prefix(5)
                if recs.isEmpty {
                    Text("No behavior logged yet.").font(.app(13)).foregroundColor(Palette.textMuted)
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                } else {
                    ForEach(Array(recs)) { r in BehaviorRecordRow(record: r) }
                }
            }
            .cardStyle().padding(.horizontal, 16)

            // Manage buttons
            VStack(spacing: 10) {
                PrimaryButton(title: "Edit Group", icon: "pencil") { showEdit = true }
                SecondaryButton(title: "Delete Group", icon: "trash") { showDeleteConfirm = true }
            }
            .padding(.horizontal, 16)
        }
        .toast($toastMessage)
        .actionSheet(isPresented: $showDeleteConfirm) {
            ActionSheet(title: Text("Delete \(g.name)?"),
                        message: Text("This removes the group and its behavior records."),
                        buttons: [
                            .destructive(Text("Delete")) {
                                store.deleteGroup(g)
                                presentationMode.wrappedValue.dismiss()
                            },
                            .cancel()
                        ])
        }
        .sheet(isPresented: $showEdit) {
            AddGroupView(editing: g) { toastMessage = "Group updated" }
                .environmentObject(store).environmentObject(settings)
        }
        .sheet(isPresented: $showAddRecord) {
            AddRecordView(presetGroupID: g.id) { toastMessage = "Behavior logged" }
                .environmentObject(store).environmentObject(settings)
        }
    }

    private func metric(_ title: String, _ value: Double, _ color: Color) -> some View {
        VStack(spacing: 6) {
            RingProgress(value: value / 100, color: color, lineWidth: 8,
                         label: "\(Int(value))", caption: "")
                .frame(width: 64, height: 64)
            Text(title).font(.app(11, .medium)).foregroundColor(Palette.textMuted)
        }
        .frame(maxWidth: .infinity)
    }

    private func estWeight(_ g: BirdGroup) -> Double {
        let per: Double
        switch g.birdType {
        case .chicken:    per = 2.5
        case .duck:       per = 3.0
        case .turkey:     per = 7.0
        case .goose:      per = 5.0
        case .quail:      per = 0.2
        case .guineaFowl: per = 1.3
        }
        return per * Double(g.count)
    }
}

// MARK: - Behavior record row (shared)

struct BehaviorRecordRow: View {
    let record: BehaviorRecord
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(record.category.color.opacity(0.16)).frame(width: 40, height: 40)
                Text(record.type.emoji).font(.system(size: 18))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(record.type.title).font(.app(14, .semibold)).foregroundColor(Palette.textPrimary)
                Text("\(record.category.title) · \(Format.relative(record.date))")
                    .font(.app(11)).foregroundColor(Palette.textMuted)
            }
            Spacer()
            Text("\(Int(record.value))")
                .font(.app(15, .bold)).foregroundColor(record.category.color)
                .frame(width: 30, height: 30)
                .background(record.category.color.opacity(0.14)).clipShape(Circle())
        }
        .padding(.vertical, 4)
    }
}
