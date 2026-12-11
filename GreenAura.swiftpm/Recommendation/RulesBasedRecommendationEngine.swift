import Foundation

/// Transparent, explainable rules-based recommendation engine.
/// Always remains available independently and serves as the guaranteed fallback for hybrid ML ranking.
struct RulesBasedRecommendationEngine: RecommendationProviding, PracticeScoring {
    private let planGenerator = WeeklyPlanGenerator()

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
                    text: "Matches your preference for \(practice.activityType.title(for: context.ageGroup).lowercased())"
                )
            )
        } else if context.preferredActivities.isEmpty {
            activityScore = 0.55
        } else {
            activityScore = 0.25
        }

        // 4. Explicit user feedback adaptation (0.15)
        let feedbackScore = evaluateFeedbackFit(practice: practice, context: context, reasons: &reasons)

        // 5. Lifestyle & daily routine suitability (0.07)
        let lifestyleScore = evaluateLifestyleFit(practice: practice, context: context, reasons: &reasons)

        // 6. Experience & duration fit (0.08)
        let experienceScore = evaluateExperienceFit(practice: practice, context: context)
        let duration = AgeSafetyPolicy.defaultDuration(
            for: context.ageGroup,
            availableMinutes: context.availableMinutes
        )

        let ruleScore =
            (goalScore * 0.28) +
            (moodTimeScore * 0.22) +
            (activityScore * 0.20) +
            (feedbackScore * 0.15) +
            (lifestyleScore * 0.07) +
            (experienceScore * 0.08)

        if reasons.isEmpty {
            reasons.append(
                RecommendationReason(
                    category: .schedule,
                    text: "Fits comfortably into a \(duration)-minute \(context.preferredTime.title.lowercased()) pause"
                )
            )
        }

        let summary = buildExplanationSummary(
            duration: duration,
            reasons: reasons,
            ageGroup: context.ageGroup
        )

        return RecommendedPractice(
            practice: practice,
            score: min(1.0, max(0.0, ruleScore)),
            recommendedDurationMinutes: duration,
            reasons: reasons,
            explanationSummary: summary,
            scoreBreakdown: [
                "goal": goalScore,
                "moodAndTime": moodTimeScore,
                "activity": activityScore,
                "feedback": feedbackScore,
                "lifestyle": lifestyleScore,
                "experience": experienceScore
            ]
        )
    }

    private func evaluateMoodAndTimeFit(
        practice: Practice,
        context: RecommendationContext,
        reasons: inout [RecommendationReason]
    ) -> Double {
        var score = 0.55

        switch (context.currentMood, practice.id) {
        case (.restless, 3), (.restless, 1), (.restless, 2), (.restless, 6):
            score += 0.30
            reasons.append(RecommendationReason(category: .mood, text: "Calming pace helps settle a busy moment"))
        case (.tired, 4), (.tired, 5):
            score += 0.25
            reasons.append(RecommendationReason(category: .mood, text: "Gently refreshes energy when feeling low"))
        case (.tired, 2) where context.ageGroup == .child:
            score += 0.25
            reasons.append(RecommendationReason(category: .mood, text: "Fresh-air plant time gently lifts low energy"))
        case (.distracted, 5), (.distracted, 3), (.distracted, 6):
            score += 0.25
            reasons.append(RecommendationReason(category: .mood, text: "Structured rhythm helps gather scattered attention"))
        case (.calm, 1), (.calm, 2), (.calm, 6), (.energized, 1), (.energized, 5):
            score += 0.20
        default:
            break
        }

        switch (context.preferredTime, practice.id) {
        case (.earlyMorning, 4), (.earlyMorning, 5), (.earlyMorning, 2):
            score += 0.15
        case (.duringDay, 2), (.duringDay, 5), (.duringDay, 3), (.duringDay, 6):
            score += 0.15
        case (.afterSchoolOrWork, 2), (.afterSchoolOrWork, 3), (.afterSchoolOrWork, 5), (.afterSchoolOrWork, 6):
            score += 0.15
        case (.evening, 1), (.evening, 3), (.evening, 2), (.evening, 6):
            score += 0.15
        case (.bedtime, 1), (.bedtime, 3), (.bedtime, 6):
            score += 0.20
        case (.bedtime, 4):
            score -= 0.35 // Avoid brisk energizing breath right before sleep.
        case (.flexible, 1), (.flexible, 2), (.flexible, 5), (.flexible, 6):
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
        guard let summary = context.feedbackByPractice[practice.id],
              summary.explicitFeedbackCount > 0,
              let normalizedHelpfulness = summary.averageHelpfulnessNormalized else {
            return 0.55
        }

        let deltaBoost = min(0.15, max(-0.15, summary.averageMoodDelta * 0.06))
        let combined = min(1.0, max(0.0, normalizedHelpfulness + deltaBoost))

        if normalizedHelpfulness >= 0.75 {
            reasons.append(
                RecommendationReason(
                    category: .feedback,
                    text: "You found this practice helpful in recent sessions"
                )
            )
        }
        return combined
    }

    private func evaluateExperienceFit(practice: Practice, context: RecommendationContext) -> Double {
        switch (context.experience, practice.id) {
        case (.brandNew, 1), (.brandNew, 2), (.brandNew, 3), (.brandNew, 6),
             (.triedFewTimes, 1), (.triedFewTimes, 2), (.triedFewTimes, 3), (.triedFewTimes, 6):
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

    private func evaluateLifestyleFit(
        practice: Practice,
        context: RecommendationContext,
        reasons: inout [RecommendationReason]
    ) -> Double {
        switch (context.lifestyle, practice.id) {
        case (.teenExamsPrep, 3), (.teenExamsPrep, 5), (.teenExamsPrep, 6),
             (.teenSchoolStudies, 3), (.teenSchoolStudies, 6),
             (.adultStudent, 3), (.adultStudent, 5), (.adultStudent, 6),
             (.schoolAndHomework, 3), (.schoolAndHomework, 2):
            reasons.append(RecommendationReason(category: .schedule, text: "Supports clear focus and calm recall during study days"))
            return 0.92
        case (.playingAndOutdoors, 2), (.teenSportsClubs, 4), (.teenSportsClubs, 5), (.teenSportsClubs, 2):
            reasons.append(RecommendationReason(category: .schedule, text: "Complements an active, outdoors-friendly routine"))
            return 0.90
        case (.adultOfficeDesk, 2), (.adultOfficeDesk, 3), (.adultOfficeDesk, 5),
             (.adultRemoteWork, 2), (.adultRemoteWork, 3), (.adultRemoteWork, 6):
            reasons.append(RecommendationReason(category: .schedule, text: "Offers a restorative reset away from screens and desk fatigue"))
            return 0.90
        case (.adultHomemakingCaregiving, 1), (.adultHomemakingCaregiving, 6), (.adultHomemakingCaregiving, 2):
            reasons.append(RecommendationReason(category: .schedule, text: "Nurtures gentle self-kindness amidst caregiving days"))
            return 0.92
        case (.adultShiftIrregular, 5), (.adultShiftIrregular, 1), (.adultBusinessSelfEmployed, 5), (.adultBusinessSelfEmployed, 6):
            reasons.append(RecommendationReason(category: .schedule, text: "Helps balance energy smoothly across shifting schedules"))
            return 0.88
        case (.flexibleRoutine, _), (.schoolHobbiesActivities, _), (.teenMixedActivities, _):
            return 0.72
        default:
            return 0.58
        }
    }

    private func buildExplanationSummary(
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
