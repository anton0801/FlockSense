//
//  HealthView.swift
//  FlockSense
//
//  Health records: checkups, vaccinations, treatments, illness.
//

import SwiftUI

struct HealthView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var showAdd = false
    @State private var toastMessage: String?

    var body: some View {
        ScreenScaffold {
            PageHeader(title: "Health",
                       subtitle: "\(store.health.count) records",
                       systemIcon: "cross.case.fill",
                       trailing: AnyView(CircleIconButton(icon: "plus") { showAdd = true }))

            // Type summary
            HStack(spacing: 10) {
                ForEach(HealthType.allCases) { t in
                    let count = store.health.filter { $0.type == t }.count
                    VStack(spacing: 6) {
                        ZStack {
                            Circle().fill(t.color.opacity(0.16)).frame(width: 38, height: 38)
                            Image(systemName: t.icon).font(.app(15, .bold)).foregroundColor(t.color)
                        }
                        Text("\(count)").font(.app(15, .bold)).foregroundColor(Palette.textPrimary)
                        Text(t.title).font(.app(10)).foregroundColor(Palette.textMuted)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                    .background(Palette.card)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Palette.divider, lineWidth: 1))
                }
            }
            .padding(.horizontal, 16)

            if store.health.isEmpty {
                EmptyStateView(icon: "cross.case",
                               title: "No health records",
                               message: "Track vaccinations, treatments and checkups for each group.",
                               actionTitle: "Add Record") { showAdd = true }
            } else {
                VStack(spacing: 10) {
                    ForEach(store.health.sorted { $0.date > $1.date }) { record in
                        DeletableCard(onDelete: { store.deleteHealth(record) }) { row(record) }
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .toast($toastMessage)
        .sheet(isPresented: $showAdd) {
            AddHealthView { toastMessage = "Health record saved" }
                .environmentObject(store).environmentObject(settings)
        }
    }

    private func row(_ r: HealthRecord) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(r.type.color.opacity(0.16)).frame(width: 42, height: 42)
                Image(systemName: r.type.icon).font(.app(16, .bold)).foregroundColor(r.type.color)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(r.type.title).font(.app(15, .semibold)).foregroundColor(Palette.textPrimary)
                Text("\(store.groupName(r.groupID)) · \(Format.date(r.date))")
                    .font(.app(11)).foregroundColor(Palette.textMuted)
                if !r.notes.isEmpty {
                    Text(r.notes).font(.app(12)).foregroundColor(Palette.textSecondary)
                        .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
        }
        .cardStyle()
    }
}

struct AddHealthView: View {
    @EnvironmentObject private var store: DataStore
    @Environment(\.presentationMode) private var presentationMode
    var onSaved: () -> Void

    @State private var groupID: UUID? = nil
    @State private var type: HealthType = .checkup
    @State private var date = Date()
    @State private var notes = ""

    private var isValid: Bool { groupID != nil }

    var body: some View {
        NavigationView {
            ZStack {
                AppBackground()
                if store.groups.isEmpty {
                    EmptyStateView(icon: "square.grid.2x2",
                                   title: "Add a group first",
                                   message: "Health records are linked to a bird group.")
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 16) {
                            groupPicker
                            MenuPickerField(title: "Type", items: HealthType.allCases,
                                            selection: $type, label: { $0.title }, icon: { $0.icon })
                            DateField(title: "Date", date: $date)
                            AppTextEditor(title: "Notes", text: $notes)
                            PrimaryButton(title: "Save Record", icon: "checkmark") { save() }
                                .opacity(isValid ? 1 : 0.5).disabled(!isValid)
                        }
                        .padding(20)
                    }
                }
            }
            .navigationBarTitle("Add Health Record", displayMode: .inline)
            .navigationBarItems(leading: Button("Cancel") { presentationMode.wrappedValue.dismiss() })
            .onAppear { groupID = store.groups.first?.id }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var groupPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Group").font(.app(13, .semibold)).foregroundColor(Palette.textSecondary)
            Menu {
                ForEach(store.groups) { g in
                    Button { groupID = g.id } label: { Text("\(g.birdType.emoji)  \(g.name)") }
                }
            } label: {
                HStack {
                    Text(store.groupName(groupID)).font(.app(15)).foregroundColor(Palette.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down").font(.app(12, .semibold))
                        .foregroundColor(Palette.textMuted)
                }
                .padding(.horizontal, 14).padding(.vertical, 13)
                .background(Palette.cardAlt)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.divider, lineWidth: 1))
            }
        }
    }

    private func save() {
        guard let groupID = groupID else { return }
        store.addHealth(HealthRecord(groupID: groupID, type: type, date: date, notes: notes))
        Haptics.success(); onSaved(); presentationMode.wrappedValue.dismiss()
    }
}
