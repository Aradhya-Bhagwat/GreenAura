import Foundation
import Observation
import SwiftData

@Observable
@MainActor
final class QuestionnaireViewModel {
    enum Step: Int, CaseIterable {
        case routineAndTime = 0
        case goals = 1
        case activitiesAndExperience = 2
        case currentFeeling = 3
        case planPreview = 4

        var isOptional: Bool {
            self == .activitiesAndExperience || self == .currentFeeling
        }
    }

    let ageGroup: AgeGroup
    var currentStep: Step = .routineAndTime

    var lifestyle: LifestyleProfile
    var availableMinutes: Int
    var preferredTime: TimeOfDayPreference = .evening
    var selectedGoals: Set<WellnessGoal> = [.stressRelief]
    var selectedActivities: Set<ActivityPreference> = []
    var experience: ExperienceLevel = .beginner
    var currentMood: MoodState? = nil

    var generatedRecommendations: [RecommendedPractice] = []
    var generatedPlan: [PlanDraft] = []

    private let engine: any RecommendationProviding

    init(
        ageGroup: AgeGroup,
        existingSnapshot: QuestionnaireSnapshot? = nil,
        engine: any RecommendationProviding = RulesBasedRecommendationEngine()
    ) {
        self.ageGroup = ageGroup
        self.engine = engine

        let validLifestyles = LifestyleProfile.options(for: ageGroup)
        if let existingSnapshot {
            self.lifestyle = validLifestyles.contains(existingSnapshot.lifestyle)
                ? existingSnapshot.lifestyle
                : (validLifestyles.first ?? .flexibleRoutine)
            self.availableMinutes = existingSnapshot.availableMinutes
            self.preferredTime = existingSnapshot.preferredTime
            self.selectedGoals = Set(existingSnapshot.goals.isEmpty ? [.stressRelief] : existingSnapshot.goals)
            self.selectedActivities = Set(existingSnapshot.preferredActivities)
            self.experience = existingSnapshot.experience
            self.currentMood = existingSnapshot.baselineMood
        } else {
            self.lifestyle = validLifestyles.first ?? .flexibleRoutine
            self.availableMinutes = ageGroup == .child ? 3 : 5
        }
    }

    var timeOptions: [Int] {
        switch ageGroup {
        case .child: return [2, 3, 5]
        case .teen: return [3, 5, 10, 15]
        case .adult: return [3, 5, 10, 15, 20]
        }
    }

    var availableActivities: [ActivityPreference] {
        if ageGroup == .child {
            return ActivityPreference.allCases.filter { $0 != .energizingBreath }
        }
        return ActivityPreference.allCases
    }

    var progressFraction: Double {
        Double(currentStep.rawValue + 1) / Double(Step.allCases.count)
    }

    func toggleGoal(_ goal: WellnessGoal) {
        if selectedGoals.contains(goal) {
            if selectedGoals.count > 1 {
                selectedGoals.remove(goal)
            }
        } else {
            selectedGoals.insert(goal)
        }
    }

    func toggleActivity(_ activity: ActivityPreference) {
        if selectedActivities.contains(activity) {
            selectedActivities.remove(activity)
        } else {
            selectedActivities.insert(activity)
        }
    }

    func goNext(sessionRecords: [SessionRecord]) {
        if currentStep == .currentFeeling {
            generatePreview(sessionRecords: sessionRecords)
            currentStep = .planPreview
        } else if let next = Step(rawValue: currentStep.rawValue + 1) {
            currentStep = next
        }
    }

    func skipOptionalStep(sessionRecords: [SessionRecord]) {
        switch currentStep {
        case .activitiesAndExperience:
            selectedActivities.removeAll()
        case .currentFeeling:
            currentMood = nil
        default:
            break
        }
        goNext(sessionRecords: sessionRecords)
    }

    func goBack() {
        if let prev = Step(rawValue: currentStep.rawValue - 1) {
            currentStep = prev
        }
    }

    func generatePreview(sessionRecords: [SessionRecord]) {
        let context = RecommendationContext(
            ageGroup: ageGroup,
            lifestyle: lifestyle,
            availableMinutes: availableMinutes,
            preferredTime: preferredTime,
            experience: experience,
            goals: Array(selectedGoals),
            preferredActivities: Array(selectedActivities),
            currentMood: currentMood,
            feedbackByPractice: PracticeFeedbackSummary.aggregate(from: sessionRecords)
        )
        generatedRecommendations = engine.recommendPractices(for: context)
        generatedPlan = engine.buildWeeklyPlan(for: context)
    }

    func saveQuestionnaireAndApplyPlan(
        profile: UserProfile,
        existingRoutines: [ScheduledRoutine],
        modelContext: ModelContext,
        notificationManager: NotificationManager,
        replaceExistingRoutines: Bool = true
    ) {
        let snapshot = QuestionnaireSnapshot(
            lifestyle: lifestyle,
            availableMinutes: availableMinutes,
            preferredTime: preferredTime,
            experience: experience,
            goals: Array(selectedGoals),
            preferredActivities: Array(selectedActivities),
            baselineMood: currentMood
        )
        modelContext.insert(snapshot)

        if replaceExistingRoutines {
            for routine in existingRoutines {
                notificationManager.cancelNotifications(for: routine.id)
                modelContext.delete(routine)
            }
        }

        let calendar = Calendar.current
        for draft in generatedPlan {
            let scheduledDate = calendar.date(
                bySettingHour: draft.hour,
                minute: draft.minute,
                second: 0,
                of: Date()
            ) ?? Date()

            let routine = ScheduledRoutine(
                title: draft.title,
                practiceId: draft.practice.id,
                scheduleType: .repetitive,
                scheduledDate: scheduledDate,
                repeatWeekdays: draft.weekdays,
                durationMinutes: draft.durationMinutes,
                isActive: true,
                recommendationReason: draft.reasonSummary
            )
            modelContext.insert(routine)
            if profile.notificationsEnabled {
                notificationManager.scheduleNotifications(for: routine)
            }
        }

        profile.hasCompletedQuestionnaire = true
        try? modelContext.save()
    }
}
