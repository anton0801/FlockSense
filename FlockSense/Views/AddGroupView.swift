//
//  AddGroupView.swift
//  FlockSense
//
//  Create or edit a bird group.
//

import SwiftUI

struct AddGroupView: View {
    @EnvironmentObject private var store: DataStore
    @Environment(\.presentationMode) private var presentationMode

    var editing: BirdGroup? = nil
    var onSaved: () -> Void

    @State private var name = ""
    @State private var birdType: BirdType = .chicken
    @State private var count = 12
    @State private var ageWeeks = 8
    @State private var coopID: UUID? = nil
    @State private var notes = ""
    @State private var image: UIImage? = nil

    private var isValid: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty && count > 0 }

    var body: some View {
        NavigationView {
            ZStack {
                AppBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        AppTextField(title: "Group name", placeholder: "e.g. Brown Layers",
                                     icon: "tag.fill", text: $name)

                        MenuPickerField(title: "Bird type", items: BirdType.allCases,
                                        selection: $birdType,
                                        label: { "\($0.emoji)  \($0.title)" })

                        HStack(spacing: 12) {
                            AppStepperField(title: "Count", range: 1...100000, value: $count)
                            AppStepperField(title: "Age (weeks)", range: 0...520, value: $ageWeeks)
                        }

                        coopPicker

                        PhotoField(title: "Photo (optional)", image: $image)

                        AppTextEditor(title: "Notes", text: $notes)

                        PrimaryButton(title: editing == nil ? "Save Group" : "Update Group",
                                      icon: "checkmark") { save() }
                            .opacity(isValid ? 1 : 0.5)
                            .disabled(!isValid)
                            .padding(.top, 4)
                    }
                    .padding(20)
                }
            }
            .navigationBarTitle(editing == nil ? "Add Group" : "Edit Group", displayMode: .inline)
            .navigationBarItems(leading: Button("Cancel") {
                presentationMode.wrappedValue.dismiss()
            })
            .onAppear(perform: load)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var coopPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Coop").font(.app(13, .semibold)).foregroundColor(Palette.textSecondary)
            Menu {
                Button { coopID = nil } label: { Label("No coop", systemImage: "xmark") }
                ForEach(store.coops) { c in
                    Button { coopID = c.id } label: { Label(c.name, systemImage: "house.fill") }
                }
            } label: {
                HStack {
                    Image(systemName: "house.fill").foregroundColor(Palette.textSecondary)
                    Text(store.coopName(coopID)).font(.app(15)).foregroundColor(Palette.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down").font(.app(12, .semibold))
                        .foregroundColor(Palette.textMuted)
                }
                .padding(.horizontal, 14).padding(.vertical, 13)
                .background(Palette.cardAlt)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.divider, lineWidth: 1))
            }
            if store.coops.isEmpty {
                Text("Tip: add coops in More → Coops & Housing.")
                    .font(.app(11)).foregroundColor(Palette.textMuted)
            }
        }
    }

    private func load() {
        guard let g = editing else { return }
        name = g.name; birdType = g.birdType; count = g.count
        ageWeeks = g.ageWeeks; coopID = g.coopID; notes = g.notes
        image = ImageStore.load(g.photoFile)
    }

    private func save() {
        guard isValid else { return }
        var photoFile = editing?.photoFile
        if let image = image {
            if photoFile == nil || editing == nil { photoFile = ImageStore.save(image) }
        } else {
            photoFile = nil
        }
        if var g = editing {
            g.name = name; g.birdType = birdType; g.count = count
            g.ageWeeks = ageWeeks; g.coopID = coopID; g.notes = notes; g.photoFile = photoFile
            store.updateGroup(g)
        } else {
            let g = BirdGroup(name: name, birdType: birdType, count: count, ageWeeks: ageWeeks,
                              coopID: coopID, notes: notes, photoFile: photoFile)
            store.addGroup(g)
        }
        Haptics.success()
        onSaved()
        presentationMode.wrappedValue.dismiss()
    }
}
