//
//  AddRecordView.swift
//  FlockSense
//
//  Log a behavior observation for a group.
//

import SwiftUI

struct AddRecordView: View {
    @EnvironmentObject private var store: DataStore
    @Environment(\.presentationMode) private var presentationMode

    var presetGroupID: UUID?
    var onSaved: () -> Void

    @State private var groupID: UUID? = nil
    @State private var type: BehaviorType = .feeding
    @State private var value: Double = 5
    @State private var date = Date()
    @State private var notes = ""
    @State private var image: UIImage? = nil

    private var isValid: Bool { groupID != nil }

    var body: some View {
        NavigationView {
            ZStack {
                AppBackground()
                if store.groups.isEmpty {
                    EmptyStateView(icon: "square.grid.2x2",
                                   title: "Add a group first",
                                   message: "You need at least one bird group before logging behavior.")
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 16) {
                            groupPicker

                            MenuPickerField(title: "Behavior", items: BehaviorType.allCases,
                                            selection: $type,
                                            label: { "\($0.emoji)  \($0.title)" })

                            HStack {
                                Text("Category").font(.app(13, .semibold)).foregroundColor(Palette.textSecondary)
                                Spacer()
                                TagChip(text: type.category.title, color: type.category.color,
                                        icon: type.category.icon)
                            }

                            SliderField(title: "Intensity / frequency", value: $value,
                                        range: 1...10, caption: "/10")

                            DateField(title: "Date", date: $date,
                                      components: [.date, .hourAndMinute])

                            PhotoField(title: "Photo (optional)", image: $image)

                            AppTextEditor(title: "Notes", text: $notes)

                            PrimaryButton(title: "Save Record", icon: "checkmark") { save() }
                                .opacity(isValid ? 1 : 0.5).disabled(!isValid)
                                .padding(.top, 4)
                        }
                        .padding(20)
                    }
                }
            }
            .navigationBarTitle("Add Record", displayMode: .inline)
            .navigationBarItems(leading: Button("Cancel") {
                presentationMode.wrappedValue.dismiss()
            })
            .onAppear {
                groupID = presetGroupID ?? store.groups.first?.id
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var groupPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Bird group").font(.app(13, .semibold)).foregroundColor(Palette.textSecondary)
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
        var photoFile: String? = nil
        if let image = image { photoFile = ImageStore.save(image) }
        let record = BehaviorRecord(groupID: groupID, type: type, value: value,
                                    date: date, notes: notes, photoFile: photoFile)
        store.addRecord(record)
        Haptics.success()
        onSaved()
        presentationMode.wrappedValue.dismiss()
    }
}
