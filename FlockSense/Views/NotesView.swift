//
//  NotesView.swift
//  FlockSense
//
//  Notes and photos attached to groups.
//

import SwiftUI

struct NotesView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @State private var showAdd = false
    @State private var toastMessage: String?

    var body: some View {
        ScreenScaffold {
            PageHeader(title: "Notes & Photos",
                       subtitle: "\(store.notes.count) entries",
                       systemIcon: "note.text",
                       trailing: AnyView(CircleIconButton(icon: "plus") { showAdd = true }))

            HStack(spacing: 12) {
                PrimaryButton(title: "Add Note", icon: "square.and.pencil") { showAdd = true }
                SecondaryButton(title: "Add Photo", icon: "photo.on.rectangle") { showAdd = true }
            }
            .padding(.horizontal, 16)

            if store.notes.isEmpty {
                EmptyStateView(icon: "note.text",
                               title: "No notes yet",
                               message: "Capture observations and photos and attach them to a group.")
            } else {
                VStack(spacing: 12) {
                    ForEach(store.notes) { note in
                        DeletableCard(onDelete: { store.deleteNote(note) }) { card(note) }
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .toast($toastMessage)
        .sheet(isPresented: $showAdd) {
            AddNoteView { toastMessage = "Note saved" }
                .environmentObject(store).environmentObject(settings)
        }
    }

    private func card(_ note: FlockNote) -> some View {
        HStack(alignment: .top, spacing: 12) {
            if note.photoFile != nil {
                StoredImageView(file: note.photoFile, size: 64, corner: 14)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(note.title).font(.app(15, .bold)).foregroundColor(Palette.textPrimary)
                Text(note.text).font(.app(13)).foregroundColor(Palette.textSecondary)
                    .lineLimit(3).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    if let gid = note.groupID {
                        TagChip(text: store.groupName(gid), color: Palette.green, icon: "square.grid.2x2.fill")
                    }
                    Text(Format.relative(note.date)).font(.app(11, .medium)).foregroundColor(Palette.textMuted)
                }
            }
            Spacer(minLength: 0)
        }
        .cardStyle()
    }
}

struct AddNoteView: View {
    @EnvironmentObject private var store: DataStore
    @Environment(\.presentationMode) private var presentationMode
    var onSaved: () -> Void

    @State private var title = ""
    @State private var text = ""
    @State private var groupID: UUID? = nil
    @State private var image: UIImage? = nil

    private var isValid: Bool { !title.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        NavigationView {
            ZStack {
                AppBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        AppTextField(title: "Title", placeholder: "e.g. Pecking near feeder",
                                     icon: "text.cursor", text: $title)
                        PhotoField(title: "Photo", image: $image)
                        GroupOptionalPicker(groupID: $groupID)
                        AppTextEditor(title: "Note", text: $text, minHeight: 120)
                        PrimaryButton(title: "Save Note", icon: "checkmark") { save() }
                            .opacity(isValid ? 1 : 0.5).disabled(!isValid)
                    }
                    .padding(20)
                }
            }
            .navigationBarTitle("Add Note", displayMode: .inline)
            .navigationBarItems(leading: Button("Cancel") { presentationMode.wrappedValue.dismiss() })
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func save() {
        guard isValid else { return }
        var photoFile: String? = nil
        if let image = image { photoFile = ImageStore.save(image) }
        store.addNote(FlockNote(title: title, text: text, groupID: groupID, photoFile: photoFile))
        Haptics.success(); onSaved(); presentationMode.wrappedValue.dismiss()
    }
}
