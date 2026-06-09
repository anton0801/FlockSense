//
//  CoopsView.swift
//  FlockSense
//
//  Coops / housing list with capacity, occupancy and condition.
//

import SwiftUI

struct CoopsView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var showAdd = false
    @State private var editing: Coop? = nil
    @State private var toastMessage: String?

    var body: some View {
        ScreenScaffold {
            PageHeader(title: "Coops & Housing",
                       subtitle: "\(store.coops.count) coops",
                       systemIcon: "house.fill",
                       trailing: AnyView(CircleIconButton(icon: "plus") {
                           editing = nil; showAdd = true
                       }))

            if store.coops.isEmpty {
                EmptyStateView(icon: "house",
                               title: "No coops yet",
                               message: "Add a coop to track capacity and condition.",
                               actionTitle: "Add Coop") { editing = nil; showAdd = true }
            } else {
                VStack(spacing: 12) {
                    ForEach(store.coops) { coop in
                        DeletableCard(onDelete: { store.deleteCoop(coop) }) {
                            coopCard(coop)
                        }
                        .onTapGesture { editing = coop; showAdd = true }
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .toast($toastMessage)
        .sheet(isPresented: $showAdd) {
            AddCoopView(editing: editing) { toastMessage = "Coop saved" }
                .environmentObject(store).environmentObject(settings)
        }
    }

    private func coopCard(_ coop: Coop) -> some View {
        let occupied = store.occupied(coop)
        let ratio = coop.capacity > 0 ? min(1, Double(occupied) / Double(coop.capacity)) : 0
        let over = occupied > coop.capacity && coop.capacity > 0
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                ZStack {
                    Circle().fill(coop.condition.color.opacity(0.16)).frame(width: 46, height: 46)
                    Image(systemName: "house.fill").font(.app(18, .bold)).foregroundColor(coop.condition.color)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(coop.name).font(.app(16, .bold)).foregroundColor(Palette.textPrimary)
                    Text("\(store.groups(in: coop).count) groups")
                        .font(.app(12)).foregroundColor(Palette.textMuted)
                }
                Spacer()
                TagChip(text: coop.condition.title, color: coop.condition.color)
            }
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Occupancy").font(.app(12, .medium)).foregroundColor(Palette.textMuted)
                    Spacer()
                    Text("\(occupied) / \(coop.capacity)")
                        .font(.app(13, .bold)).foregroundColor(over ? Palette.statusDanger : Palette.textPrimary)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Palette.cardAlt).frame(height: 10)
                        Capsule().fill(over ? Palette.statusDanger : Palette.green)
                            .frame(width: max(6, geo.size.width * CGFloat(ratio)), height: 10)
                    }
                }
                .frame(height: 10)
            }
            if !coop.notes.isEmpty {
                Text(coop.notes).font(.app(12)).foregroundColor(Palette.textSecondary)
            }
        }
        .cardStyle()
    }
}

struct AddCoopView: View {
    @EnvironmentObject private var store: DataStore
    @Environment(\.presentationMode) private var presentationMode
    var editing: Coop? = nil
    var onSaved: () -> Void

    @State private var name = ""
    @State private var capacity = 20
    @State private var condition: CoopCondition = .good
    @State private var notes = ""

    private var isValid: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty && capacity > 0 }

    var body: some View {
        NavigationView {
            ZStack {
                AppBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        AppTextField(title: "Coop name", placeholder: "e.g. North Barn",
                                     icon: "house.fill", text: $name)
                        AppStepperField(title: "Capacity (birds)", range: 1...100000, step: 5, value: $capacity)
                        MenuPickerField(title: "Condition", items: CoopCondition.allCases,
                                        selection: $condition, label: { $0.title })
                        AppTextEditor(title: "Notes", text: $notes)
                        PrimaryButton(title: "Save Coop", icon: "checkmark") { save() }
                            .opacity(isValid ? 1 : 0.5).disabled(!isValid)
                    }
                    .padding(20)
                }
            }
            .navigationBarTitle(editing == nil ? "Add Coop" : "Edit Coop", displayMode: .inline)
            .navigationBarItems(leading: Button("Cancel") { presentationMode.wrappedValue.dismiss() })
            .onAppear {
                if let c = editing {
                    name = c.name; capacity = c.capacity; condition = c.condition; notes = c.notes
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func save() {
        guard isValid else { return }
        if var c = editing {
            c.name = name; c.capacity = capacity; c.condition = condition; c.notes = notes
            store.updateCoop(c)
        } else {
            store.addCoop(Coop(name: name, capacity: capacity, condition: condition, notes: notes))
        }
        Haptics.success(); onSaved(); presentationMode.wrappedValue.dismiss()
    }
}
