//
//  Components.swift
//  FlockSense
//
//  Reusable styled UI building blocks.
//

import SwiftUI

// MARK: - Haptics

enum Haptics {
    private static var enabled: Bool {
        UserDefaults.standard.object(forKey: SettingsKey.haptics) as? Bool ?? true
    }
    static func tap(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        guard enabled else { return }
        let g = UIImpactFeedbackGenerator(style: style)
        g.prepare(); g.impactOccurred()
    }
    static func success() {
        guard enabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
    static func warning() {
        guard enabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
}

// MARK: - Button styles

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.spring(response: 0.35, dampingFraction: 0.7),
                       value: configuration.isPressed)
    }
}

// MARK: - Primary / Secondary buttons

struct PrimaryButton: View {
    @EnvironmentObject private var settings: AppSettings
    let title: String
    var icon: String? = nil
    var filled: Bool = true
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            HStack(spacing: 8) {
                if let icon = icon { Image(systemName: icon).font(.app(16, .semibold)) }
                Text(title).font(.app(16, .semibold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(settings.accent.gradient)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .glow(settings.accent.glow, radius: 14)
        }
        .buttonStyle(PressStyle())
    }
}

struct SecondaryButton: View {
    let title: String
    var icon: String? = nil
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            HStack(spacing: 8) {
                if let icon = icon { Image(systemName: icon).font(.app(16, .semibold)) }
                Text(title).font(.app(16, .semibold))
            }
            .foregroundColor(Palette.secondaryBtnText)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(Palette.secondaryBtn)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(PressStyle())
    }
}

struct CircleIconButton: View {
    @EnvironmentObject private var settings: AppSettings
    let icon: String
    var tint: Color? = nil
    let action: () -> Void
    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            Image(systemName: icon)
                .font(.app(16, .semibold))
                .foregroundColor(tint ?? settings.accent.main)
                .frame(width: 40, height: 40)
                .background(Palette.cardAlt)
                .clipShape(Circle())
                .overlay(Circle().stroke(Palette.divider, lineWidth: 1))
        }
        .buttonStyle(PressStyle())
    }
}

// MARK: - Section header

struct SectionHeader: View {
    let title: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        HStack {
            Text(title)
                .font(.app(18, .bold))
                .foregroundColor(Palette.textPrimary)
            Spacer()
            if let actionTitle = actionTitle, let action = action {
                Button {
                    Haptics.tap()
                    action()
                } label: {
                    Text(actionTitle)
                        .font(.app(13, .semibold))
                        .foregroundColor(settings.accent.main)
                }
            }
        }
    }
}

// MARK: - Status badge & chips

struct StatusBadge: View {
    let status: FlockStatus
    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(status.color).frame(width: 8, height: 8)
            Text(status.title).font(.app(12, .semibold))
        }
        .foregroundColor(status.color)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(status.color.opacity(0.14))
        .clipShape(Capsule())
    }
}

struct TagChip: View {
    let text: String
    var color: Color = Palette.green
    var icon: String? = nil
    var body: some View {
        HStack(spacing: 4) {
            if let icon = icon { Image(systemName: icon).font(.app(10, .bold)) }
            Text(text).font(.app(12, .semibold))
        }
        .foregroundColor(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(color.opacity(0.14))
        .clipShape(Capsule())
    }
}

// MARK: - Inputs

struct AppTextField: View {
    let title: String
    var placeholder: String = ""
    var icon: String? = nil
    var keyboard: UIKeyboardType = .default
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.app(13, .semibold)).foregroundColor(Palette.textSecondary)
            HStack(spacing: 10) {
                if let icon = icon {
                    Image(systemName: icon).foregroundColor(Palette.textMuted)
                }
                TextField(placeholder, text: $text)
                    .font(.app(15))
                    .keyboardType(keyboard)
                    .foregroundColor(Palette.textPrimary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .background(Palette.cardAlt)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Palette.divider, lineWidth: 1))
        }
    }
}

struct AppTextEditor: View {
    let title: String
    @Binding var text: String
    var minHeight: CGFloat = 90

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.app(13, .semibold)).foregroundColor(Palette.textSecondary)
            ZStack(alignment: .topLeading) {
                if text.isEmpty {
                    Text("Add details…")
                        .font(.app(15))
                        .foregroundColor(Palette.textMuted)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 16)
                }
                TextEditor(text: $text)
                    .font(.app(15))
                    .foregroundColor(Palette.textPrimary)
                    .frame(minHeight: minHeight)
                    .padding(8)
                    .onAppear { UITextView.appearance().backgroundColor = .clear }
            }
            .background(Palette.cardAlt)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Palette.divider, lineWidth: 1))
        }
    }
}

struct AppStepperField: View {
    @EnvironmentObject private var settings: AppSettings
    let title: String
    var range: ClosedRange<Int> = 0...10000
    var step: Int = 1
    @Binding var value: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.app(13, .semibold)).foregroundColor(Palette.textSecondary)
            HStack {
                stepButton("minus") {
                    value = max(range.lowerBound, value - step)
                }
                Spacer()
                Text("\(value)")
                    .font(.app(20, .bold))
                    .foregroundColor(Palette.textPrimary)
                Spacer()
                stepButton("plus") {
                    value = min(range.upperBound, value + step)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Palette.cardAlt)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Palette.divider, lineWidth: 1))
        }
    }

    private func stepButton(_ icon: String, _ action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            Image(systemName: icon)
                .font(.app(15, .bold))
                .foregroundColor(.white)
                .frame(width: 34, height: 34)
                .background(settings.accent.main)
                .clipShape(Circle())
        }
        .buttonStyle(PressStyle())
    }
}

// MARK: - Generic segmented control

struct SegmentedPicker<T: Hashable>: View {
    @EnvironmentObject private var settings: AppSettings
    let items: [T]
    @Binding var selection: T
    let label: (T) -> String
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 4) {
            ForEach(items, id: \.self) { item in
                let isSel = item == selection
                Text(label(item))
                    .font(.app(13, .semibold))
                    .foregroundColor(isSel ? .white : Palette.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(
                        ZStack {
                            if isSel {
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .fill(settings.accent.main)
                                    .matchedGeometryEffect(id: "seg", in: ns)
                            }
                        }
                    )
                    .contentShape(Rectangle())
                    .onTapGesture {
                        Haptics.tap()
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                            selection = item
                        }
                    }
            }
        }
        .padding(4)
        .background(Palette.cardAlt)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .stroke(Palette.divider, lineWidth: 1))
    }
}

// MARK: - Stat tile

struct StatTile: View {
    let title: String
    let value: String
    let icon: String
    var color: Color = Palette.green

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack {
                Circle().fill(color.opacity(0.16)).frame(width: 38, height: 38)
                Image(systemName: icon).font(.app(16, .bold)).foregroundColor(color)
            }
            Text(value).font(.app(22, .bold)).foregroundColor(Palette.textPrimary)
            Text(title).font(.app(12, .medium)).foregroundColor(Palette.textMuted)
                .lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}

// MARK: - Empty state

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle().fill(Palette.green.opacity(0.12)).frame(width: 86, height: 86)
                Image(systemName: icon)
                    .font(.app(34, .semibold))
                    .foregroundColor(Palette.green)
            }
            Text(title).font(.app(18, .bold)).foregroundColor(Palette.textPrimary)
            Text(message)
                .font(.app(14))
                .foregroundColor(Palette.textMuted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if let actionTitle = actionTitle, let action = action {
                PrimaryButton(title: actionTitle, icon: "plus", action: action)
                    .frame(maxWidth: 220)
                    .padding(.top, 4)
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Confirmation toast

struct Toast: View {
    let text: String
    let icon: String
    var color: Color = Palette.green
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundColor(.white)
            Text(text).font(.app(14, .semibold)).foregroundColor(.white)
        }
        .padding(.horizontal, 18).padding(.vertical, 12)
        .background(color)
        .clipShape(Capsule())
        .shadow(color: color.opacity(0.4), radius: 12, y: 6)
    }
}

struct ToastModifier: ViewModifier {
    @Binding var message: String?
    var icon: String = "checkmark.circle.fill"
    func body(content: Content) -> some View {
        ZStack {
            content
            if let message = message {
                VStack {
                    Spacer()
                    Toast(text: message, icon: icon)
                        .padding(.bottom, 110)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                        withAnimation(.spring()) { self.message = nil }
                    }
                }
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: message)
    }
}

extension View {
    func toast(_ message: Binding<String?>, icon: String = "checkmark.circle.fill") -> some View {
        modifier(ToastModifier(message: message, icon: icon))
    }
}
