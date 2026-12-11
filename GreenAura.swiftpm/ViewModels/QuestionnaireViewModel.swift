import Foundation
import Observation
import SwiftData

@Observable
@MainActor
final class QuestionnaireViewModel {
    enum Step: String, CaseIterable, Identifiable {
        case focusGoals
        case lifestyleBranch
        case timeAndSchedule
        case adultChallengeWindow
        case activitiesAndExperience
        case currentFeeling
        case planPreview

        var id: String { rawValue }

        var isOptional: Bool {
            self == .activitiesAndExperience || self == .currentFeeling || self == .adultChallengeWindow
        }
    }

    let ageGroup: AgeGroup
    var currentStepIndex: Int = 0

    // Answers
    var selectedGoals: Set<WellnessGoal> = [.stressRelief]
    var lifestyle: LifestyleProfile
    var availableDailyMinutes: Int
    var preferredSessionMinutes: Int
    var preferredTime: TimeOfDayPreference = .evening
    var challengeWindow: ChallengeTimeWindow? = nil
    var selectedActivities: Set<ActivityPreference> = []
    var experience: ExperienceLevel = .brandNew
    var currentMood: MoodState? = nil
    var validationMessage: String? = nil

    private var activeSnapshot: QuestionnaireSnapshot?

    var savedSnapshot: QuestionnaireSnapshot? {
        activeSnapshot
    }

    init(
        ageGroup: AgeGroup,
        existingSnapshot: QuestionnaireSnapshot? = nil
    ) {
        self.ageGroup = ageGroup
        self.activeSnapshot = existingSnapshot

        let validLifestyles = LifestyleProfile.options(for: ageGroup)
        if let existingSnapshot {
            let loadedGoals = existingSnapshot.goals
            self.selectedGoals = loadedGoals.isEmpty ? [.stressRelief] : Set(loadedGoals)
            self.lifestyle = validLifestyles.contains(existingSnapshot.lifestyle)
                ? existingSnapshot.lifestyle
                : (validLifestyles.first ?? .flexibleRoutine)
            self.availableDailyMinutes = existingSnapshot.availableMinutes
            self.preferredSessionMinutes = Self.clampDuration(
                existingSnapshot.preferredDurationMinutes,
                for: ageGroup
            )
            self.preferredTime = existingSnapshot.preferredTime
            self.challengeWindow = ageGroup == .adult ? existingSnapshot.challengeWindow : nil
            let allowedActivities = Set(ActivityPreference.options(for: ageGroup))
            self.selectedActivities = Set(existingSnapshot.preferredActivities).intersection(allowedActivities)
            self.experience = existingSnapshot.experience
            self.currentMood = existingSnapshot.baselineMood

            if !existingSnapshot.isCompleted {
                let maxIdx = max(0, Self.steps(for: ageGroup).count - 1)
                self.currentStepIndex = min(max(0, existingSnapshot.lastStepIndex), maxIdx)
            }
        } else {
            self.lifestyle = validLifestyles.first ?? .flexibleRoutine
            let defaultMins = Self.defaultDuration(for: ageGroup)
            self.availableDailyMinutes = defaultMins
            self.preferredSessionMinutes = defaultMins
        }
    }

    static func steps(for ageGroup: AgeGroup) -> [Step] {
        switch ageGroup {
        case .child, .teen:
            return [
                .focusGoals,
                .lifestyleBranch,
                .timeAndSchedule,
                .activitiesAndExperience,
                .currentFeeling,
                .planPreview
            ]
        case .adult:
            return [
                .focusGoals,
                .lifestyleBranch,
                .timeAndSchedule,
                .adultChallengeWindow,
                .activitiesAndExperience,
                .currentFeeling,
                .planPreview
            ]
        }
    }

    var activeSteps: [Step] {
        Self.steps(for: ageGroup)
    }

    var currentStep: Step {
        let steps = activeSteps
        guard currentStepIndex >= 0 && currentStepIndex < steps.count else {
            return steps.first ?? .focusGoals
        }
        return steps[currentStepIndex]
    }

    var progressFraction: Double {
        guard !activeSteps.isEmpty else { return 1.0 }
        return Double(currentStepIndex + 1) / Double(activeSteps.count)
    }

    var dailyTimeOptions: [(minutes: Int, label: String)] {
        switch ageGroup {
        case .child:
            return [(2, "2 min"), (3, "3 min"), (5, "5 min")]
        case .teen:
            return [(3, "3 min"), (5, "5 min"), (10, "10 min"), (15, "15 min")]
        case .adult:
            return [(3, "2–3 min"), (5, "5 min"), (10, "10 min"), (15, "15 min"), (20, "20+ min")]
        }
    }

    var preferredLengthOptions: [(minutes: Int, label: String)] {
        switch ageGroup {
        case .child:
            return [(2, "2 minutes"), (3, "3 minutes"), (5, "5 minutes")]
        case .teen:
            return [(3, "3 minutes"), (5, "5 minutes"), (10, "10 minutes"), (15, "15 minutes")]
        case .adult:
            return [(5, "5 minutes"), (10, "10 minutes"), (15, "15 minutes"), (20, "20 minutes or more")]
        }
    }

    var availableActivities: [ActivityPreference] {
        ActivityPreference.options(for: ageGroup)
    }

    var preliminaryWelcomeMessage: String {
        switch ageGroup {
        case .child:
            return "Hooray! Your calm GreenAura space is ready for gentle nature pauses."
        case .teen:
            return "You're all set—your preferences will help GreenAura keep things calm, focused, and practical."
        case .adult:
            return "Your GreenAura preferences are saved and ready to guide your personal wellness plan."
        }
    }

    /// Preliminary rules-matched practice suggestions for Milestone 3 preview framing (no ML inference).
    var preliminaryPracticeMatches: [Practice] {
        let context = RecommendationContext(
            ageGroup: ageGroup,
            lifestyle: lifestyle,
            challengeWindow: challengeWindow,
            availableMinutes: preferredSessionMinutes,
            preferredTime: preferredTime,
            experience: experience,
            goals: selectedGoals.isEmpty ? [.stressRelief] : Array(selectedGoals),
            preferredActivities: Array(selectedActivities),
            currentMood: currentMood
        )
        let ranked = RulesBasedRecommendationEngine().recommendPractices(for: context)
        return Array(ranked.prefix(2).map(\.practice))
    }

    func toggleGoal(_ goal: WellnessGoal) {
        validationMessage = nil
        if selectedGoals.contains(goal) {
            selectedGoals.remove(goal)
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

    func selectDailyTime(_ minutes: Int) {
        availableDailyMinutes = minutes
        // Keep session length realistic relative to daily availability.
        if preferredSessionMinutes > minutes {
            preferredSessionMinutes = Self.clampDuration(minutes, for: ageGroup)
        }
    }

    func selectSessionLength(_ minutes: Int) {
        preferredSessionMinutes = Self.clampDuration(minutes, for: ageGroup)
        if availableDailyMinutes < preferredSessionMinutes {
            availableDailyMinutes = preferredSessionMinutes
        }
    }

    func canProceedFromCurrentStep() -> Bool {
        validationMessage = nil
        if currentStep == .focusGoals && selectedGoals.isEmpty {
            validationMessage = "Please choose at least one focus area to continue."
            return false
        }
        return true
    }

    func goNext(modelContext: ModelContext) {
        guard canProceedFromCurrentStep() else { return }
        if currentStepIndex + 1 < activeSteps.count {
            currentStepIndex += 1
            persistDraft(modelContext: modelContext)
        }
    }

    func skipOptionalStep(modelContext: ModelContext) {
        validationMessage = nil
        switch currentStep {
        case .adultChallengeWindow:
            challengeWindow = nil
        case .activitiesAndExperience:
            selectedActivities.removeAll()
        case .currentFeeling:
            currentMood = nil
        default:
            break
        }
        if currentStepIndex + 1 < activeSteps.count {
            currentStepIndex += 1
            persistDraft(modelContext: modelContext)
        }
    }

    func goBack(modelContext: ModelContext) {
        validationMessage = nil
        if currentStepIndex > 0 {
            currentStepIndex -= 1
            persistDraft(modelContext: modelContext)
        }
    }

    func persistDraft(modelContext: ModelContext) {
        let snapshot = upsertSnapshot(in: modelContext)
        snapshot.isCompleted = activeSnapshot?.isCompleted ?? false
        snapshot.lastStepIndex = currentStepIndex
        applyAnswers(to: snapshot)
        try? modelContext.save()
    }

    @discardableResult
    func completeQuestionnaire(
        profile: UserProfile,
        modelContext: ModelContext
    ) -> QuestionnaireResponse {
        let snapshot = upsertSnapshot(in: modelContext)
        if snapshot.isCompleted {
            snapshot.version += 1
        }
        snapshot.isCompleted = true
        snapshot.lastStepIndex = max(0, activeSteps.count - 1)
        snapshot.completedAt = Date()
        applyAnswers(to: snapshot)

        profile.hasCompletedQuestionnaire = true
        try? modelContext.save()

        return snapshot.toStructuredResponse()
    }

    func buildResponse() -> QuestionnaireResponse {
        QuestionnaireResponse(
            ageGroup: ageGroup,
            lifestyle: lifestyle,
            goals: selectedGoals.sorted(by: { $0.rawValue < $1.rawValue }),
            availableDailyMinutes: availableDailyMinutes,
            preferredDurationMinutes: preferredSessionMinutes,
            preferredTime: preferredTime,
            challengeWindow: ageGroup == .adult ? challengeWindow : nil,
            preferredActivities: selectedActivities.sorted(by: { $0.rawValue < $1.rawValue }),
            experience: experience,
            currentMood: currentMood,
            completedAt: Date(),
            version: activeSnapshot?.version ?? 1
        )
    }

    private func upsertSnapshot(in modelContext: ModelContext) -> QuestionnaireSnapshot {
        if let activeSnapshot {
            return activeSnapshot
        }
        let created = QuestionnaireSnapshot(isCompleted: false, lastStepIndex: currentStepIndex, ageGroup: ageGroup)
        modelContext.insert(created)
        activeSnapshot = created
        return created
    }

    private func applyAnswers(to snapshot: QuestionnaireSnapshot) {
        snapshot.ageGroup = ageGroup
        snapshot.lifestyle = lifestyle
        snapshot.availableMinutes = availableDailyMinutes
        snapshot.preferredDurationMinutes = preferredSessionMinutes
        snapshot.preferredTime = preferredTime
        snapshot.challengeWindow = ageGroup == .adult ? challengeWindow : nil
        snapshot.experience = experience
        snapshot.goals = selectedGoals.sorted(by: { $0.rawValue < $1.rawValue })
        snapshot.preferredActivities = selectedActivities.sorted(by: { $0.rawValue < $1.rawValue })
        snapshot.baselineMood = currentMood
    }

    private static func defaultDuration(for ageGroup: AgeGroup) -> Int {
        switch ageGroup {
        case .child: return 3
        case .teen: return 5
        case .adult: return 10
        }
    }

    private static func clampDuration(_ minutes: Int, for ageGroup: AgeGroup) -> Int {
        switch ageGroup {
        case .child:
            return [2, 3, 5].last(where: { $0 <= minutes }) ?? 3
        case .teen:
            return [3, 5, 10, 15].last(where: { $0 <= minutes }) ?? 5
        case .adult:
            return [5, 10, 15, 20].last(where: { $0 <= minutes }) ?? 5
        }
    }
}
