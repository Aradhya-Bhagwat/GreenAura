import SwiftData
import SwiftUI

@MainActor
struct ContentView: View {
    @Environment(AppNavigationState.self) private var navigationState
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]

    private var activeProfile: UserProfile? {
        profiles.first
    }

    var body: some View {
        Group {
            if let profile = activeProfile {
                if !profile.hasCompletedOnboarding {
                    OnboardingView(profile: profile)
                } else {
                    // Milestone 3 insertion point: check `!profile.hasCompletedQuestionnaire` here.
                    @Bindable var nav = navigationState
                    TabView(selection: $nav.selectedTab) {
                        TheBlendView()
                            .tabItem { Label("The Blend", systemImage: "leaf") }
                            .tag(0)

                        MomentsView()
                            .tabItem { Label("Moments", systemImage: "photo.stack") }
                            .tag(1)
                    }
                    .tint(AuraTheme.primaryGreen)
                }
            } else {
                ProgressView()
                    .tint(AuraTheme.primaryGreen)
            }
        }
        .onAppear {
            ensureProfileExists()
        }
    }

    private func ensureProfileExists() {
        guard profiles.isEmpty else { return }
        // Preserve returning GreenAura 1.0 users who already completed legacy onboarding.
        let legacyCompleted = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
        let profile = UserProfile(hasCompletedOnboarding: legacyCompleted)
        modelContext.insert(profile)
        try? modelContext.save()
    }
}
