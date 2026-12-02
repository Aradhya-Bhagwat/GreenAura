import Foundation
import Observation
import SwiftData

@Observable
@MainActor
final class OnboardingViewModel {
    enum Step: Int, CaseIterable {
        case welcomeSlides = 0
        case ageSelection = 1
        case ageIntroduction = 2
        case privacyConsent = 3
        case accessibilityPreferences = 4
    }

    var currentStep: Step = .welcomeSlides
    var slideIndex: Int = 0
    var selectedAgeGroup: AgeGroup = .adult
    var name: String = ""
    var selectedGender: GenderOption = .preferNotToSay
    var guardianConfirmed: Bool = false
    var reduceMotionEnabled: Bool = false
    var audioGuidanceEnabled: Bool = true
    var gentleRemindersEnabled: Bool = true
    var notificationsEnabled: Bool = false
    var optInReflectionInsights: Bool = false

    func load(from profile: UserProfile) {
        selectedAgeGroup = profile.ageGroup
        name = profile.name
        selectedGender = profile.gender
        guardianConfirmed = profile.guardianConfirmed
        reduceMotionEnabled = profile.reduceMotionEnabled
        audioGuidanceEnabled = profile.audioGuidanceEnabled
        gentleRemindersEnabled = profile.gentleRemindersEnabled
        notificationsEnabled = profile.notificationsEnabled
        optInReflectionInsights = profile.optInReflectionInsights
    }

    var canAdvanceFromPrivacy: Bool {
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
        profile.email = "" // Unnecessary personal contact details are never collected.
        profile.ageGroup = selectedAgeGroup
        profile.gender = selectedGender
        profile.guardianConfirmed = selectedAgeGroup == .child ? guardianConfirmed : false
        profile.reduceMotionEnabled = reduceMotionEnabled
        profile.audioGuidanceEnabled = audioGuidanceEnabled
        profile.gentleRemindersEnabled = gentleRemindersEnabled
        profile.optInReflectionInsights = AgeSafetyPolicy.allowsReflectionInsights(for: selectedAgeGroup)
            ? optInReflectionInsights
            : false

        if notificationsEnabled && gentleRemindersEnabled {
            let granted = await notificationManager.requestPermission()
            profile.notificationsEnabled = granted
        } else {
            profile.notificationsEnabled = false
            notificationManager.cancelAllNotifications()
        }

        profile.hasCompletedOnboarding = true
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")

        do {
            try modelContext.save()
        } catch {
            GreenAuraLog.persistence.error("Failed saving onboarding profile: \(error.localizedDescription)")
        }
    }
}
