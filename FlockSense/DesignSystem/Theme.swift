//
//  Theme.swift
//  FlockSense
//
//  Color palette, accent themes, typography and visual effects.
//

import SwiftUI

// MARK: - Color from hex

extension Color {
    init(hex: String) {
        let s = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        var rgb: UInt64 = 0
        Scanner(string: s).scanHexInt64(&rgb)
        let r, g, b, a: Double
        switch s.count {
        case 8:
            r = Double((rgb & 0xFF000000) >> 24) / 255
            g = Double((rgb & 0x00FF0000) >> 16) / 255
            b = Double((rgb & 0x0000FF00) >> 8) / 255
            a = Double(rgb & 0x000000FF) / 255
        default:
            r = Double((rgb & 0xFF0000) >> 16) / 255
            g = Double((rgb & 0x00FF00) >> 8) / 255
            b = Double(rgb & 0x0000FF) / 255
            a = 1
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }

    /// Builds a color that resolves differently in light vs dark appearance.
    static func dynamic(_ light: String, _ dark: String) -> Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(Color(hex: dark)) : UIColor(Color(hex: light))
        })
    }
}

// MARK: - Palette

enum Palette {
    // Adaptive surfaces & text
    static let bg        = Color.dynamic("F7FDF9", "0B1A13")
    static let bgAlt     = Color.dynamic("ECFDF5", "0E2419")
    static let bgFresh   = Color.dynamic("F0FDF4", "10271B")
    static let card      = Color.dynamic("FFFFFF", "15291E")
    static let cardAlt   = Color.dynamic("F0FDF4", "1A3325")
    static let divider   = Color.dynamic("D1FAE5", "1F3A2C")
    static let divider2  = Color.dynamic("A7F3D0", "27513B")

    static let textPrimary   = Color.dynamic("064E3B", "ECFDF5")
    static let textSecondary = Color.dynamic("065F46", "A7F3D0")
    static let textMuted     = Color.dynamic("6B7280", "8FA39A")

    static let secondaryBtn      = Color.dynamic("E2E8F0", "23332B")
    static let secondaryBtnText  = Color.dynamic("1E293B", "E2E8F0")

    // Fixed brand accents (used in charts / always-on glows)
    static let green       = Color(hex: "22C55E")
    static let greenActive = Color(hex: "16A34A")
    static let greenHi     = Color(hex: "4ADE80")
    static let blue        = Color(hex: "3B82F6")
    static let blueSoft    = Color(hex: "60A5FA")
    static let cyan        = Color(hex: "22D3EE")
    static let orange      = Color(hex: "F97316")
    static let orangeSoft  = Color(hex: "FB923C")
    static let orangeHi    = Color(hex: "FDBA74")

    // Status colors
    static let statusNormal = Color(hex: "22C55E")
    static let statusRisk   = Color(hex: "FACC15")
    static let statusDanger = Color(hex: "EF4444")

    // Effects
    static let greenGlow  = Color(hex: "22C55E").opacity(0.25)
    static let blueGlow   = Color(hex: "3B82F6").opacity(0.25)
    static let softShadow = Color.black.opacity(0.08)
}

// MARK: - Accent theme (user selectable)

enum AccentTheme: String, CaseIterable, Identifiable {
    case green, blue, orange
    var id: String { rawValue }

    var title: String {
        switch self {
        case .green:  return "Meadow"
        case .blue:   return "Sky"
        case .orange: return "Harvest"
        }
    }

    var main: Color {
        switch self {
        case .green:  return Palette.green
        case .blue:   return Palette.blue
        case .orange: return Palette.orange
        }
    }
    var soft: Color {
        switch self {
        case .green:  return Palette.greenHi
        case .blue:   return Palette.blueSoft
        case .orange: return Palette.orangeSoft
        }
    }
    var deep: Color {
        switch self {
        case .green:  return Palette.greenActive
        case .blue:   return Color(hex: "2563EB")
        case .orange: return Color(hex: "EA580C")
        }
    }
    var gradient: LinearGradient {
        LinearGradient(colors: [main, soft],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    var glow: Color { main.opacity(0.28) }
}

// MARK: - Appearance mode

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var title: String {
        switch self {
        case .system: return "System"
        case .light:  return "Light"
        case .dark:   return "Dark"
        }
    }
    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.fill"
        case .light:  return "sun.max.fill"
        case .dark:   return "moon.fill"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }
}

// MARK: - Typography

extension Font {
    static func app(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
    static var appLargeTitle: Font { .app(30, .bold) }
    static var appTitle: Font      { .app(24, .bold) }
    static var appHeadline: Font   { .app(18, .semibold) }
    static var appBody: Font       { .app(15, .regular) }
    static var appCaption: Font    { .app(13, .medium) }
    static var appTiny: Font       { .app(11, .semibold) }
}

// MARK: - Background

struct AppBackground: View {
    var body: some View {
        LinearGradient(colors: [Palette.bg, Palette.bgAlt],
                       startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
    }
}

// MARK: - Reusable view modifiers

struct CardStyle: ViewModifier {
    var padding: CGFloat = 16
    var corner: CGFloat = 20
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Palette.card)
            .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .stroke(Palette.divider, lineWidth: 1)
            )
            .shadow(color: Palette.softShadow, radius: 10, x: 0, y: 6)
    }
}

extension View {
    func cardStyle(padding: CGFloat = 16, corner: CGFloat = 20) -> some View {
        modifier(CardStyle(padding: padding, corner: corner))
    }

    func glow(_ color: Color, radius: CGFloat = 16) -> some View {
        shadow(color: color, radius: radius, x: 0, y: 0)
    }

    /// Hides the keyboard when called.
    func hideKeyboard() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
