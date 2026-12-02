import Foundation

/// Transparent, explainable rules-based recommendation engine with an optional Core ML blend hook.
struct RulesBasedRecommendationEngine: RecommendationProviding, PracticeScoring, MLFeatureBuilding {
    private let mlAdapter: (any MLPracticeRankingAdapter)?
    private let planGenerator = WeeklyPlanGenerator()

    init(mlAdapter: (any MLPracticeRankingAdapter)? = nil) {
        self.mlAdapter = mlAdapter
    }

    func recommendPractices(for context: RecommendationContext) -> [RecommendedPractice] {
        let eligible = AgeSafetyPolicy.eligiblePractices(for: context.ageGroup)
        return eligible
            .map { score(practice: $0, context: context) }
            .sorted { lhs, rhs in
                if abs(lhs.score - rhs.score) > 0.001 {
                    return lhs.score > rhs.score
                }
                return lhs.practice.id < rhs.practice.id
            }
    }

    func buildWeeklyPlan(for context: RecommendationContext) -> [PlanDraft] {
        let ranked = recommendPractices(for: context)
        return planGenerator.generatePlan(from: ranked, context: context)
    }

    func score(practice: Practice, context: RecommendationContext) -> RecommendedPractice {
        var reasons: [RecommendationReason] = []

        // 1. Goal alignment (0.30)
        let matchingGoals = context.goals.filter { practice.supportedGoals.contains($0) }
        let goalScore: Double
        if context.goals.isEmpty {
            goalScore = 0.5
        } else {
            let ratio = Double(matchingGoals.count) / Double(context.goals.count)
            goalScore = min(1.0, 0.25 + (ratio * 0.75))
        }
        if let topGoal = matchingGoals.first {
            reasons.append(
                RecommendationReason(
                    category: .goal,
                    text: "Supports your goal: \(topGoal.label(for: context.ageGroup))"
                )
            )
        }

        // 2. Emotional state & time-of-day suitability (0.25)
        let moodTimeScore = evaluateMoodAndTimeFit(practice: practice, context: context, reasons: &reasons)

        // 3. Activity preference match (0.20)
        let activityScore: Double
        if context.preferredActivities.contains(practice.activityType) {
            activityScore = 1.0
            reasons.append(
                RecommendationReason(
                    category: .activity,
                    text: "Matches your preference for \(practice.activityType.title.lowercased())"
                )
            )
        } else if context.preferredActivities.isEmpty {
            activityScore = 0.55
        } else {
            activityScore = 0.25
        }

        // 4. User feedback adaptation (0.15)
        let feedbackScore = evaluateFeedbackFit(practice: practice, context: context, reasons: &reasons)

        // 5. Experience & duration fit (0.10)
        let experienceScore = evaluateExperienceFit(practice: practice, context: context)
        let duration = AgeSafetyPolicy.defaultDuration(
            for: context.ageGroup,
            availableMinutes: context.availableMinutes
        )

        let ruleScore =
            (goalScore * 0.30) +
            (moodTimeScore * 0.25) +
            (activityScore * 0.20) +
            (feedbackScore * 0.15) +
            (experienceScore * 0.10)

        let finalScore: Double
        if let mlAdapter,
           mlAdapter.isModelAvailable,
           let mlPrediction = mlAdapter.predictedSuitabilityScore(for: makeFeatureVector(for: practice, context: context)) {
            let clampedML = min(1.0, max(0.0, mlPrediction))
            finalScore = (ruleScore * 0.7) + (clampedML * 0.3)
        } else {
            finalScore = ruleScore
        }

        if reasons.isEmpty {
            reasons.append(
                RecommendationReason(
                    category: .schedule,
                    text: "Fits comfortably into a \(duration)-minute \(context.preferredTime.title.lowercased()) pause"
                )
            )
        }

        let summary = buildExplanationSummary(
            practice: practice,
            duration: duration,
            reasons: reasons,
            ageGroup: context.ageGroup
        )

        return RecommendedPractice(
            practice: practice,
            score: min(1.0, max(0.0, finalScore)),
            recommendedDurationMinutes: duration,
            reasons: reasons,
            explanationSummary: summary,
            scoreBreakdown: [
                "goal": goalScore,
                "moodAndTime": moodTimeScore,
                "activity": activityScore,
                "feedback": feedbackScore,
                "experience": experienceScore
            ]
        )
    }

    func makeFeatureVector(for practice: Practice, context: RecommendationContext) -> MLFeatureVector {
        let ageIdx: Double = switch context.ageGroup {
        case .child: 0
        case .teen: 1
        case .adult: 2
        }

        let timeIdx: Double = switch context.preferredTime {
        case .earlyMorning: 0
        case .duringDay: 1
        case .afterSchoolOrWork: 2
        case .evening: 3
        case .bedtime: 4
        case .flexible: 5
        }

        let expIdx: Double = switch context.experience {
        case .brandNew: 0
        case .triedFewTimes: 1
        case .occasional: 2
        case .regular: 3
        }

        let goalOverlap = context.goals.isEmpty
            ? 0.0
            : Double(context.goals.filter { practice.supportedGoals.contains($0) }.count) / Double(context.goals.count)

        let feedback = context.feedbackByPractice[practice.id]

        return MLFeatureVector(
            ageGroupIndex: ageIdx,
            availableMinutesNormalized: min(1.0, Double(context.availableMinutes) / 20.0),
            timeOfDayIndex: timeIdx,
            experienceIndex: expIdx,
            currentMoodValence: Double(context.currentMood?.valenceScore ?? 3) / 5.0,
            practiceId: Double(practice.id),
            goalOverlapRatio: goalOverlap,
            activityMatch: context.preferredActivities.contains(practice.activityType) ? 1.0 : 0.0,
            historicalAverageRating: (feedback?.averageRating ?? 3.5) / 5.0,
            historicalMoodDelta: feedback?.averageMoodDelta ?? 0.0
        )
    }

    private func evaluateMoodAndTimeFit(
        practice: Practice,
        context: RecommendationContext,
        reasons: inout [RecommendationReason]
    ) -> Double {
        var score = 0.55

        switch (context.currentMood, practice.id) {
        case (.restless, 3), (.restless, 1), (.restless, 2):
            score += 0.30
            reasons.append(RecommendationReason(category: .mood, text: "Calming pace helps settle a busy or tense moment"))
        case (.tired, 4), (.tired, 5):
            score += 0.25
            reasons.append(RecommendationReason(category: .mood, text: "Gently refreshes energy when feeling low"))
        case (.tired, 2) where context.ageGroup == .child:
            score += 0.25
            reasons.append(RecommendationReason(category: .mood, text: "Fresh-air plant time gently lifts low energy"))
        case (.distracted, 5), (.distracted, 3):
            score += 0.25
            reasons.append(RecommendationReason(category: .mood, text: "Structured rhythm helps gather scattered attention"))
        case (.calm, 1), (.calm, 2), (.energized, 1), (.energized, 5):
            score += 0.20
        default:
            break
        }

        switch (context.preferredTime, practice.id) {
        case (.earlyMorning, 4), (.earlyMorning, 5), (.earlyMorning, 2):
            score += 0.15
        case (.duringDay, 2), (.duringDay, 5), (.duringDay, 3):
            score += 0.15
        case (.afterSchoolOrWork, 2), (.afterSchoolOrWork, 3), (.afterSchoolOrWork, 5):
            score += 0.15
        case (.evening, 1), (.evening, 3), (.evening, 2):
            score += 0.15
        case (.bedtime, 1), (.bedtime, 3):
            score += 0.20
        case (.bedtime, 4):
            score -= 0.35 // Avoid brisk energizing breath right before sleep.
        case (.flexible, 1), (.flexible, 2), (.flexible, 5):
            score += 0.10
        default:
            break
        }

        return min(1.0, max(0.0, score))
    }

    private func evaluateFeedbackFit(
        practice: Practice,
        context: RecommendationContext,
        reasons: inout [RecommendationReason]
    ) -> Double {
        guard let summary = context.feedbackByPractice[practice.id], summary.sessionCount > 0 else {
            return 0.55
        }

        let ratingNorm = (summary.averageRating - 1.0) / 4.0 // 0...1
        let deltaBoost = min(0.2, max(-0.2, summary.averageMoodDelta * 0.08))
        let combined = min(1.0, max(0.0, ratingNorm + deltaBoost))

        if summary.averageRating >= 4.0 {
            reasons.append(
                RecommendationReason(
                    category: .feedback,
                    text: "You rated this practice \(String(format: "%.1f", summary.averageRating))★ in past sessions"
                )
            )
        }
        return combined
    }

    private func evaluateExperienceFit(practice: Practice, context: RecommendationContext) -> Double {
        switch (context.experience, practice.id) {
        case (.brandNew, 1), (.brandNew, 2), (.brandNew, 3),
             (.triedFewTimes, 1), (.triedFewTimes, 2), (.triedFewTimes, 3):
            return 0.95
        case (.brandNew, 4), (.triedFewTimes, 4):
            return 0.45
        case (.occasional, _):
            return 0.80
        case (.regular, _):
            return 0.90
        default:
            return 0.70
        }
    }

    private func buildExplanationSummary(
        practice: Practice,
        duration: Int,
        reasons: [RecommendationReason],
        ageGroup: AgeGroup
    ) -> String {
        let primary = reasons.first?.text ?? "Balanced fit for your routine"
        if ageGroup == .child {
            return "\(primary). Try \(duration) peaceful minutes."
        }
        return "\(primary). Suggested for \(duration) minutes."
    }
}
