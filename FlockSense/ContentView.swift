//
//  ContentView.swift
//  FlockSense
//
//  Root router: Splash -> Onboarding (first launch only) -> Main app.
//

import SwiftUI

struct ContentView: View {
    @AppStorage(SettingsKey.onboarding) private var hasCompletedOnboarding = false
    @State private var phase: Phase = .splash

    private enum Phase { case splash, onboarding, main }

    var body: some View {
        ZStack {
            switch phase {
            case .splash:
                LaunchView {
                    withAnimation(.easeInOut(duration: 0.5)) {
                        phase = hasCompletedOnboarding ? .main : .onboarding
                    }
                }
                .transition(.opacity)

            case .onboarding:
                OnboardingView {
                    hasCompletedOnboarding = true
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
                        phase = .main
                    }
                }
                .transition(.asymmetric(
                    insertion: .opacity,
                    removal: .scale(scale: 1.1).combined(with: .opacity)))

            case .main:
                MainTabView()
                    .transition(.scale(scale: 0.96).combined(with: .opacity))
            }
        }
    }
}
