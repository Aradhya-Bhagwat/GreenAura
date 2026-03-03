import SwiftUI

@MainActor
struct ContentView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @ObservedObject var navManager = AppNavigationManager.shared
    
    var body: some View {
        if hasCompletedOnboarding {
            // Main app interface with tab navigation
            TabView(selection: $navManager.selectedTab) {
                TheBlendView().tabItem { Label("The Blend", systemImage: "leaf") }.tag(0)
                MomentsView().tabItem { Label("Moments", systemImage: "photo.stack") }.tag(1)
            }.accentColor(.green)
        } else {
            // Initial onboarding flow for new users
            OnboardingView { withAnimation { hasCompletedOnboarding = true } }
        }
    }
}
