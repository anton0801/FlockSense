//
//  Shared.swift
//  FlockSense
//
//  Reusable view scaffolding used across screens and forms.
//

import SwiftUI

// MARK: - Page header (custom, replaces large nav title on tab roots)

struct PageHeader: View {
    let title: String
    var subtitle: String? = nil
    var systemIcon: String? = nil
    var trailing: AnyView? = nil
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            if let systemIcon = systemIcon {
                ZStack {
                    Circle().fill(settings.accent.main.opacity(0.16)).frame(width: 44, height: 44)
                    Image(systemName: systemIcon)
                        .font(.app(18, .bold))
                        .foregroundColor(settings.accent.main)
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.app(26, .bold)).foregroundColor(Palette.textPrimary)
                if let subtitle = subtitle {
                    Text(subtitle).font(.app(13)).foregroundColor(Palette.textMuted)
                }
            }
            Spacer()
            if let trailing = trailing { trailing }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }
}

// MARK: - Scrollable screen scaffold over the app background

struct ScreenScaffold<Content: View>: View {
    let content: Content
    var bottomInset: CGFloat = 110
    init(bottomInset: CGFloat = 110, @ViewBuilder content: () -> Content) {
        self.bottomInset = bottomInset
        self.content = content()
    }
    var body: some View {
        ZStack {
            AppBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) { content }
                    .padding(.bottom, bottomInset)
            }
        }
        .navigationBarHidden(true)
    }
}

// MARK: - Detail rows

struct DetailRow: View {
    let label: String
    let value: String
    var icon: String? = nil
    var color: Color = Palette.textMuted
    var body: some View {
        HStack {
            if let icon = icon {
                Image(systemName: icon).font(.app(13, .semibold)).foregroundColor(color)
                    .frame(width: 20)
            }
            Text(label).font(.app(14)).foregroundColor(Palette.textMuted)
            Spacer()
            Text(value).font(.app(14, .semibold)).foregroundColor(Palette.textPrimary)
        }
    }
}

// MARK: - Form field building blocks

struct MenuPickerField<T: Hashable>: View {
    let title: String
    let items: [T]
    @Binding var selection: T
    let label: (T) -> String
    var icon: ((T) -> String)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.app(13, .semibold)).foregroundColor(Palette.textSecondary)
            Menu {
                ForEach(0..<items.count, id: \.self) { i in
                    Button {
                        Haptics.tap()
                        selection = items[i]
                    } label: {
                        if let icon = icon { Label(label(items[i]), systemImage: icon(items[i])) }
                        else { Text(label(items[i])) }
                    }
                }
            } label: {
                HStack {
                    if let icon = icon {
                        Image(systemName: icon(selection)).foregroundColor(Palette.textSecondary)
                    }
                    Text(label(selection)).font(.app(15)).foregroundColor(Palette.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.app(12, .semibold)).foregroundColor(Palette.textMuted)
                }
                .padding(.horizontal, 14).padding(.vertical, 13)
                .background(Palette.cardAlt)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Palette.divider, lineWidth: 1))
            }
        }
    }
}

struct DateField: View {
    let title: String
    @Binding var date: Date
    var components: DatePickerComponents = [.date]
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.app(13, .semibold)).foregroundColor(Palette.textSecondary)
            DatePicker("", selection: $date, displayedComponents: components)
                .labelsHidden()
                .padding(.horizontal, 14).padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Palette.cardAlt)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Palette.divider, lineWidth: 1))
        }
    }
}

struct SliderField: View {
    @EnvironmentObject private var settings: AppSettings
    let title: String
    @Binding var value: Double
    var range: ClosedRange<Double> = 1...10
    var caption: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.app(13, .semibold)).foregroundColor(Palette.textSecondary)
                Spacer()
                Text("\(Int(value))\(caption)")
                    .font(.app(14, .bold)).foregroundColor(settings.accent.main)
            }
            Slider(value: $value, in: range, step: 1)
                .accentColor(settings.accent.main)
        }
    }
}

struct PhotoField: View {
    let title: String
    @Binding var image: UIImage?
    @State private var showPicker = false
    @State private var source: UIImagePickerController.SourceType = .photoLibrary

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.app(13, .semibold)).foregroundColor(Palette.textSecondary)
            HStack(spacing: 14) {
                ZStack {
                    if let image = image {
                        Image(uiImage: image).resizable().scaledToFill()
                    } else {
                        Palette.cardAlt
                        Image(systemName: "photo").font(.app(22, .semibold)).foregroundColor(Palette.textMuted)
                    }
                }
                .frame(width: 76, height: 76)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Palette.divider, lineWidth: 1))

                VStack(spacing: 8) {
                    Button {
                        source = .photoLibrary; showPicker = true
                    } label: { pickLabel("photo.on.rectangle", "Library") }
                    Button {
                        source = .camera; showPicker = true
                    } label: { pickLabel("camera.fill", "Camera") }
                    if image != nil {
                        Button { image = nil } label: {
                            Text("Remove").font(.app(12, .semibold)).foregroundColor(Palette.statusDanger)
                        }
                    }
                }
                Spacer()
            }
        }
        .sheet(isPresented: $showPicker) {
            ImagePicker(sourceType: source) { img in image = img }
        }
    }

    private func pickLabel(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon).font(.app(12, .semibold))
            Text(text).font(.app(13, .semibold))
        }
        .foregroundColor(Palette.textSecondary)
        .padding(.horizontal, 12).padding(.vertical, 7)
        .background(Palette.cardAlt)
        .clipShape(Capsule())
        .overlay(Capsule().stroke(Palette.divider, lineWidth: 1))
    }
}

// MARK: - Formatting helpers

enum Format {
    static func date(_ d: Date) -> String {
        let f = DateFormatter(); f.dateStyle = .medium; return f.string(from: d)
    }
    static func dateTime(_ d: Date) -> String {
        let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .short; return f.string(from: d)
    }
    static func time(_ d: Date) -> String {
        let f = DateFormatter(); f.timeStyle = .short; return f.string(from: d)
    }
    static func relative(_ d: Date) -> String {
        let secs = Date().timeIntervalSince(d)
        if secs < 60 { return "just now" }
        if secs < 3600 { return "\(Int(secs/60))m ago" }
        if secs < 86400 { return "\(Int(secs/3600))h ago" }
        let days = Int(secs/86400)
        if days < 7 { return "\(days)d ago" }
        return date(d)
    }
    static func money(_ v: Double) -> String { String(format: "$%.2f", v) }
}

// MARK: - Swipe-to-delete row wrapper (works inside ScrollView via context menu + button)

struct DeletableCard<Content: View>: View {
    let onDelete: () -> Void
    let content: Content
    init(onDelete: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.onDelete = onDelete
        self.content = content()
    }
    var body: some View {
        content.contextMenu {
            Button {
                Haptics.warning(); onDelete()
            } label: { Label("Delete", systemImage: "trash") }
        }
    }
}
