import SwiftData
import SwiftUI

@MainActor
struct ContentView: View {
    @Environment(AppNavigationState.self) private var navigationState
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    @Query(sort: \QuestionnaireSnapshot.completedAt, order: .reverse) private var snapshots: [QuestionnaireSnapshot]
    @Query private var routines: [ScheduledRoutine]
    @Query private var sessionRecords: [SessionRecord]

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
        if profiles.isEmpty {
            // Preserve returning GreenAura 1.0 users so they are not forced through onboarding or questionnaire.
            let legacyCompleted = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
            let profile = UserProfile(
                hasCompletedOnboarding: legacyCompleted,
                hasCompletedQuestionnaire: legacyCompleted
            )
            modelContext.insert(profile)
            try? modelContext.save()
            return
        }

        // Preserve returning Milestone 2 users who already have saved routines or session history.
        if let profile = profiles.first,
           profile.hasCompletedOnboarding,
           !profile.hasCompletedQuestionnaire,
           (!routines.isEmpty || !sessionRecords.isEmpty) {
            profile.hasCompletedQuestionnaire = true
            try? modelContext.save()
        }
    }
}
