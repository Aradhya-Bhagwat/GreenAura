import SwiftData
import SwiftUI

@MainActor
struct ContentView: View {
    @Environment(AppNavigationState.self) private var navigationState
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    @Query(sort: \QuestionnaireSnapshot.completedAt, order: .reverse) private var snapshots: [QuestionnaireSnapshot]

    private var activeProfile: UserProfile? {
        profiles.first
    }

    var body: some View {
        Group {
            if let profile = activeProfile {
                if !profile.hasCompletedOnboarding {
                    OnboardingView(profile: profile)
                } else if !profile.hasCompletedQuestionnaire {
                    QuestionnaireFlowView(profile: profile, existingSnapshot: snapshots.first)
                } else {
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
        let profile = UserProfile()
        modelContext.insert(profile)
        try? modelContext.save()
    }
}
