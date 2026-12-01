import Foundation
import Observation
import SwiftData

@Observable
@MainActor
final class OnboardingViewModel {
    enum Step: Int, CaseIterable {
        case welcomeSlides = 0
        case ageAndProfile = 1
        case comfortAndPrivacy = 2
    }

    var currentStep: Step = .welcomeSlides
    var slideIndex: Int = 0
    var selectedAgeGroup: AgeGroup = .adult
    var name: String = ""
    var selectedGender: GenderOption = .preferNotToSay
    var guardianConfirmed: Bool = false
    var reduceMotionEnabled: Bool = false
    var notificationsEnabled: Bool = true
    var optInReflectionInsights: Bool = false

    var canComplete: Bool {
        if selectedAgeGroup.requiresGuardianConfirmation {
            return guardianConfirmed
        }
        return true
    }

    func applyAndSave(
        to profile: UserProfile,
        modelContext: ModelContext,
        notificationManager: NotificationManager
    ) async {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.name = trimmedName
        profile.ageGroup = selectedAgeGroup
        profile.gender = selectedGender
        profile.guardianConfirmed = selectedAgeGroup == .child ? guardianConfirmed : false
        profile.reduceMotionEnabled = reduceMotionEnabled
        profile.optInReflectionInsights = AgeSafetyPolicy.allowsReflectionInsights(for: selectedAgeGroup)
            ? optInReflectionInsights
            : false
        if selectedAgeGroup == .child {
            profile.email = ""
        }

        if notificationsEnabled {
            let granted = await notificationManager.requestPermission()
            profile.notificationsEnabled = granted
        } else {
            profile.notificationsEnabled = false
        }

        profile.hasCompletedOnboarding = true
        try? modelContext.save()
    }
}
