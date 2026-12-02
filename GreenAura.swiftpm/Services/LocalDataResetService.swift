import Foundation
import SwiftData

/// Centralizes complete local data deletion across SwiftData, stored photos, notifications, and legacy defaults.
@MainActor
enum LocalDataResetService {
    static func eraseAllLocalData(
        profile: UserProfile,
        modelContext: ModelContext,
        imageStorage: ImageStorageService,
        notificationManager: NotificationManager
    ) {
        notificationManager.cancelAllNotifications()
        imageStorage.deleteAllImages()

        do {
            try modelContext.delete(model: ScheduledRoutine.self)
            try modelContext.delete(model: SessionRecord.self)
            try modelContext.delete(model: MomentEntry.self)
            try modelContext.delete(model: QuestionnaireSnapshot.self)
        } catch {
            GreenAuraLog.persistence.error("Error clearing SwiftData entities: \(error.localizedDescription)")
        }

        profile.name = ""
        profile.email = ""
        profile.ageGroup = .adult
        profile.gender = .preferNotToSay
        profile.guardianConfirmed = false
        profile.reduceMotionEnabled = false
        profile.audioGuidanceEnabled = true
        profile.gentleRemindersEnabled = true
        profile.notificationsEnabled = false
        profile.optInReflectionInsights = false
        profile.avatarFilename = nil
        profile.hasCompletedQuestionnaire = false
        profile.hasCompletedOnboarding = false

        UserDefaults.standard.removeObject(forKey: "hasCompletedOnboarding")
        UserDefaults.standard.removeObject(forKey: "judgeNotificationSent")

        do {
            try modelContext.save()
        } catch {
            GreenAuraLog.persistence.error("Error saving reset profile state: \(error.localizedDescription)")
        }
    }
}
