//
//  ImageStore.swift
//  FlockSense
//
//  Persists user photos to disk and provides a UIKit image picker bridge.
//

import SwiftUI
import UIKit

enum ImageStore {
    private static var dir: URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let folder = base.appendingPathComponent("FlockImages", isDirectory: true)
        if !FileManager.default.fileExists(atPath: folder.path) {
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        return folder
    }

    @discardableResult
    static func save(_ image: UIImage) -> String? {
        let name = UUID().uuidString + ".jpg"
        guard let data = image.jpegData(compressionQuality: 0.7) else { return nil }
        let url = dir.appendingPathComponent(name)
        do { try data.write(to: url); return name } catch { return nil }
    }

    static func load(_ name: String?) -> UIImage? {
        guard let name = name else { return nil }
        let url = dir.appendingPathComponent(name)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    static func delete(_ name: String?) {
        guard let name = name else { return }
        try? FileManager.default.removeItem(at: dir.appendingPathComponent(name))
    }
}

// MARK: - Image picker

struct ImagePicker: UIViewControllerRepresentable {
    @Environment(\.presentationMode) private var presentationMode
    var sourceType: UIImagePickerController.SourceType = .photoLibrary
    let onPick: (UIImage) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        let available = UIImagePickerController.isSourceTypeAvailable(sourceType)
        picker.sourceType = available ? sourceType : .photoLibrary
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        init(_ parent: ImagePicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.onPick(image)
            }
            parent.presentationMode.wrappedValue.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

// MARK: - Thumbnail view that loads from the store

struct StoredImageView: View {
    let file: String?
    var size: CGFloat = 56
    var corner: CGFloat = 12
    var fallbackIcon: String = "photo"

    var body: some View {
        Group {
            if let img = ImageStore.load(file) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    Palette.cardAlt
                    Image(systemName: fallbackIcon)
                        .font(.app(size * 0.32, .semibold))
                        .foregroundColor(Palette.textMuted)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: corner, style: .continuous)
            .stroke(Palette.divider, lineWidth: 1))
    }
}
