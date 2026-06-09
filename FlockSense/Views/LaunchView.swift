//
//  LaunchView.swift
//  FlockSense
//
//  Thematic animated splash: drifting feathers + sensing rings over a living
//  farm-green gradient, with a staged logo entrance and a designed exit.
//

import SwiftUI

struct LaunchView: View {
    let onFinish: () -> Void

    // Looping layers
    @State private var bgShift = false
    @State private var ringScale: CGFloat = 0.2
    @State private var ringOpacity: Double = 0.0
    @State private var driftUp = false

    // Staged entrance
    @State private var logoIn = false
    @State private var titleIn = false
    @State private var exiting = false

    // Lifecycle
    @State private var isVisible = true
    @State private var timer: Timer?

    private let feathers = (0..<14).map { _ in Feather.random() }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                // Layer 1 — shifting gradient
                LinearGradient(
                    colors: [Color(hex: "065F46"), Color(hex: "16A34A"), Color(hex: "4ADE80")],
                    startPoint: bgShift ? .topLeading : .bottomLeading,
                    endPoint: bgShift ? .bottomTrailing : .topTrailing
                )
                .ignoresSafeArea()

                // Layer 2a — sensing rings (analysis pulse)
                ForEach(0..<3) { i in
                    Circle()
                        .stroke(Color.white.opacity(0.35), lineWidth: 2)
                        .frame(width: 160, height: 160)
                        .scaleEffect(ringScale + CGFloat(i) * 0.25)
                        .opacity(ringOpacity)
                }

                // Layer 2b — drifting feathers
                ForEach(feathers) { f in
                    Image(systemName: "leaf.fill")
                        .font(.system(size: f.size))
                        .rotationEffect(.degrees(driftUp ? 25 : -25))
                        .foregroundColor(.white.opacity(0.45))
                        .position(x: f.x * w, y: driftUp ? -60 : h + 60)
                        .animation(.linear(duration: f.duration)
                            .repeatForever(autoreverses: false)
                            .delay(f.delay), value: driftUp)
                        .opacity(isVisible ? 1 : 0)
                }

                // Layer 3 — emblem + title
                VStack(spacing: 18) {
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.18))
                            .frame(width: 132, height: 132)
                        Circle()
                            .fill(Color.white)
                            .frame(width: 108, height: 108)
                            .shadow(color: .black.opacity(0.15), radius: 12, y: 6)
                        Text("🐔").font(.system(size: 52))
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundColor(Color(hex: "16A34A"))
                            .padding(8)
                            .background(Circle().fill(Color.white))
                            .overlay(Circle().stroke(Color(hex: "4ADE80"), lineWidth: 2))
                            .offset(x: 42, y: 40)
                    }
                    .scaleEffect(exiting ? 1.6 : (logoIn ? 1 : 0.4))
                    .opacity(exiting ? 0 : (logoIn ? 1 : 0))

                    VStack(spacing: 6) {
                        Text("FlockSense")
                            .font(.system(size: 38, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text("Care for your birds smarter")
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.9))
                    }
                    .opacity(titleIn && !exiting ? 1 : 0)
                    .offset(y: titleIn ? 0 : 16)
                }
            }
            .frame(width: w, height: h)
        }
        .onAppear(perform: start)
        .onDisappear(perform: stop)
    }

    private func start() {
        isVisible = true
        // Continuous loops
        withAnimation(.easeInOut(duration: 3.5).repeatForever(autoreverses: true)) {
            bgShift = true
        }
        withAnimation(.easeOut(duration: 2.2).repeatForever(autoreverses: false)) {
            ringScale = 1.4
        }
        ringOpacity = 0.6
        withAnimation(.easeOut(duration: 2.2).repeatForever(autoreverses: false)) {
            ringOpacity = 0.0
        }
        withAnimation(.linear(duration: 1)) { driftUp = true }

        // Staged entrance
        withAnimation(.spring(response: 0.6, dampingFraction: 0.6).delay(0.5)) { logoIn = true }
        withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(1.1)) { titleIn = true }

        // Single coordinator timer drives the exit
        timer = Timer.scheduledTimer(withTimeInterval: 2.4, repeats: false) { _ in
            withAnimation(.easeIn(duration: 0.45)) { exiting = true }
            timer = Timer.scheduledTimer(withTimeInterval: 0.42, repeats: false) { _ in
                onFinish()
            }
        }
    }

    private func stop() {
        isVisible = false
        timer?.invalidate(); timer = nil
        bgShift = false
        driftUp = false
        ringScale = 0.2
        ringOpacity = 0
        logoIn = false
        titleIn = false
    }
}

private struct Feather: Identifiable {
    let id = UUID()
    let x: CGFloat
    let size: CGFloat
    let delay: Double
    let duration: Double

    static func random() -> Feather {
        Feather(x: .random(in: 0.05...0.95),
                size: .random(in: 12...26),
                delay: .random(in: 0...2.5),
                duration: .random(in: 4...8))
    }
}
