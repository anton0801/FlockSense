//
//  OnboardingView.swift
//  FlockSense
//
//  Three illustrated onboarding screens, each with a distinct interaction:
//  tap-to-gather, drag-to-complete and drag-parallax insights.
//

import SwiftUI

struct OnboardingView: View {
    let onFinish: () -> Void
    @State private var page = 0

    private let titles = ["Manage bird groups", "Track daily care", "See useful insights"]
    private let subtitles = [
        "Keep every group organized.",
        "Log feeding, water and cleaning in seconds.",
        "Make better decisions every day."
    ]

    var body: some View {
        ZStack {
            LinearGradient(colors: [Palette.bg, Palette.bgAlt],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Skip
                HStack {
                    Spacer()
                    Button("Skip") {
                        Haptics.tap()
                        onFinish()
                    }
                    .font(.app(15, .semibold))
                    .foregroundColor(Palette.textMuted)
                    .opacity(page == 2 ? 0 : 1)
                }
                .padding(.horizontal, 22)
                .padding(.top, 12)

                TabView(selection: $page) {
                    OnbGather(active: page == 0).tag(0)
                    OnbCare(active: page == 1).tag(1)
                    OnbInsights(active: page == 2).tag(2)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))

                VStack(spacing: 10) {
                    Text(titles[page])
                        .font(.app(26, .bold))
                        .foregroundColor(Palette.textPrimary)
                        .animation(nil, value: page)
                    Text(subtitles[page])
                        .font(.app(15))
                        .foregroundColor(Palette.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 30)

                // Dots
                HStack(spacing: 8) {
                    ForEach(0..<3) { i in
                        Capsule()
                            .fill(i == page ? Palette.green : Palette.divider2)
                            .frame(width: i == page ? 22 : 8, height: 8)
                            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: page)
                    }
                }
                .padding(.vertical, 22)

                HStack(spacing: 14) {
                    if page > 0 {
                        SecondaryButton(title: "Back") {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { page -= 1 }
                        }
                    }
                    PrimaryButton(title: page == 2 ? "Get Started" : "Next",
                                  icon: page == 2 ? "checkmark" : "arrow.right") {
                        if page == 2 {
                            onFinish()
                        } else {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { page += 1 }
                        }
                    }
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 28)
            }
        }
    }
}

// MARK: - Screen 1: tap to gather the flock

private struct OnbGather: View {
    let active: Bool
    @State private var gathered = false
    @State private var pulse = false
    private let ring = ["🐔", "🦆", "🐤", "🦃", "🦢", "🐔", "🐦", "🦆"]

    var body: some View {
        VStack {
            Spacer()
            ZStack {
                Circle()
                    .fill(Palette.green.opacity(0.10))
                    .frame(width: 250, height: 250)
                    .scaleEffect(pulse ? 1.05 : 0.95)

                ForEach(Array(ring.enumerated()), id: \.offset) { idx, emoji in
                    let angle = Double(idx) / Double(ring.count) * 2 * .pi
                    Text(emoji)
                        .font(.system(size: 30))
                        .offset(x: gathered ? 0 : CGFloat(cos(angle)) * 120,
                                y: gathered ? 0 : CGFloat(sin(angle)) * 120)
                        .scaleEffect(gathered ? 0.3 : 1)
                        .opacity(gathered ? 0 : 1)
                }

                Button {
                    Haptics.tap(.medium)
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { gathered.toggle() }
                } label: {
                    ZStack {
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .fill(Palette.green.gradientCard)
                            .frame(width: 110, height: 110)
                            .glow(Palette.greenGlow, radius: 18)
                        Image(systemName: gathered ? "square.grid.2x2.fill" : "hand.tap.fill")
                            .font(.system(size: 40, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
                .buttonStyle(PressStyle())
            }
            .frame(height: 280)

            Text(gathered ? "Flock gathered ✓" : "Tap the coop to gather your flock")
                .font(.app(13, .medium))
                .foregroundColor(Palette.textMuted)
                .padding(.top, 8)
            Spacer()
        }
        .onAppear {
            if active {
                withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { pulse = true }
            }
        }
        .onChange(of: active) { a in
            if a { withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { pulse = true } }
            else { pulse = false }
        }
        .onDisappear { pulse = false; gathered = false }
    }
}

// MARK: - Screen 2: drag to complete daily care

private struct OnbCare: View {
    let active: Bool
    @State private var knobX: CGFloat = 0
    @State private var done = false
    private let tasks = [("fork.knife", "Feed"), ("drop.fill", "Water"), ("sparkles", "Clean")]

    var body: some View {
        VStack(spacing: 26) {
            Spacer()
            VStack(spacing: 14) {
                ForEach(Array(tasks.enumerated()), id: \.offset) { idx, t in
                    HStack(spacing: 12) {
                        Image(systemName: t.0)
                            .font(.app(16, .bold))
                            .foregroundColor(.white)
                            .frame(width: 40, height: 40)
                            .background(Palette.green).clipShape(Circle())
                        Text(t.1).font(.app(15, .semibold)).foregroundColor(Palette.textPrimary)
                        Spacer()
                        Image(systemName: done ? "checkmark.circle.fill" : "circle")
                            .font(.app(20, .semibold))
                            .foregroundColor(done ? Palette.green : Palette.divider2)
                            .scaleEffect(done ? 1.1 : 1)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(Palette.card)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Palette.divider, lineWidth: 1))
                }
            }
            .padding(.horizontal, 36)

            // Drag track
            GeometryReader { geo in
                let trackW = geo.size.width
                let maxX = trackW - 58
                ZStack(alignment: .leading) {
                    Capsule().fill(Palette.cardAlt)
                    Capsule()
                        .fill(Palette.green.gradientCard)
                        .frame(width: knobX + 54)
                    HStack {
                        Spacer()
                        Text(done ? "All done!" : "Swipe to finish")
                            .font(.app(13, .semibold))
                            .foregroundColor(done ? .white : Palette.textMuted)
                        Spacer()
                    }
                    Circle()
                        .fill(Color.white)
                        .frame(width: 50, height: 50)
                        .shadow(color: .black.opacity(0.15), radius: 6, y: 3)
                        .overlay(Image(systemName: done ? "checkmark" : "arrow.right")
                            .font(.app(18, .bold)).foregroundColor(Palette.green))
                        .offset(x: knobX + 4)
                        .gesture(
                            DragGesture()
                                .onChanged { v in
                                    knobX = min(max(0, v.translation.width + (done ? maxX : 0)), maxX)
                                    if knobX >= maxX - 2, !done { done = true; Haptics.success() }
                                }
                                .onEnded { _ in
                                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                        if knobX >= maxX * 0.8 { knobX = maxX; done = true }
                                        else { knobX = 0; done = false }
                                    }
                                }
                        )
                }
                .frame(height: 58)
            }
            .frame(height: 58)
            .padding(.horizontal, 36)

            Text("Drag the slider to log today's care")
                .font(.app(13, .medium)).foregroundColor(Palette.textMuted)
            Spacer()
        }
        .onDisappear { knobX = 0; done = false }
    }
}

// MARK: - Screen 3: drag-parallax insights

private struct OnbInsights: View {
    let active: Bool
    @State private var drag: CGSize = .zero
    @State private var grow = false
    private let bars: [CGFloat] = [0.5, 0.8, 0.4, 0.95, 0.65]

    var body: some View {
        VStack {
            Spacer()
            ZStack {
                // background layer
                RoundedRectangle(cornerRadius: 34, style: .continuous)
                    .fill(Palette.blue.opacity(0.10))
                    .frame(width: 230, height: 230)
                    .offset(x: drag.width * 0.04, y: drag.height * 0.04)

                // midground bars
                HStack(alignment: .bottom, spacing: 10) {
                    ForEach(Array(bars.enumerated()), id: \.offset) { i, v in
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(i == 3 ? Palette.orange.gradientCard : Palette.green.gradientCard)
                            .frame(width: 22, height: grow ? 150 * v : 8)
                            .animation(.spring(response: 0.7, dampingFraction: 0.7)
                                .delay(Double(i) * 0.08), value: grow)
                    }
                }
                .frame(height: 160, alignment: .bottom)
                .offset(x: drag.width * 0.10, y: drag.height * 0.10)

                // foreground insight chip
                VStack(spacing: 4) {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(Palette.statusRisk)
                        Text("Risk spotted").font(.app(13, .bold)).foregroundColor(Palette.textPrimary)
                    }
                    Text("Pecking up 30%").font(.app(11, .medium)).foregroundColor(Palette.textMuted)
                }
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(Palette.card)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .shadow(color: .black.opacity(0.12), radius: 10, y: 5)
                .offset(x: drag.width * 0.22 + 70, y: drag.height * 0.22 - 80)
            }
            .frame(height: 280)
            .contentShape(Rectangle())
            .gesture(
                DragGesture()
                    .onChanged { v in drag = v.translation }
                    .onEnded { _ in
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { drag = .zero }
                    }
            )

            Text("Drag the chart to explore insights")
                .font(.app(13, .medium)).foregroundColor(Palette.textMuted)
                .padding(.top, 8)
            Spacer()
        }
        .onAppear { if active { grow = true } }
        .onChange(of: active) { a in grow = a }
        .onDisappear { grow = false; drag = .zero }
    }
}

// Small gradient helper for solid colors used as fills above.
extension Color {
    var gradientCard: LinearGradient {
        LinearGradient(colors: [self, self.opacity(0.7)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}
