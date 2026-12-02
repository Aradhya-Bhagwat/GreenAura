import Foundation

/// Deterministic, privacy-preserving feature extractor for on-device ML recommendation ranking.
/// Never reads names, emails, device identifiers, photos, or free-text journal entries.
struct MLFeatureExtractor: MLFeatureBuilding {
    func makeFeatureVector(for practice: Practice, context: RecommendationContext) -> MLFeatureVector? {
        guard AgeSafetyPolicy.isPracticeEligible(practice, for: context.ageGroup) else {
            return nil
        }

        let ageIdx: Double = switch context.ageGroup {
        case .child: 0.0
        case .teen: 1.0
        case .adult: 2.0
        }

        let clampedMinutes = min(20, max(1, context.availableMinutes))
        let minutesNormalized = Double(clampedMinutes) / 20.0

        let timeIdx: Double = switch context.preferredTime {
        case .earlyMorning: 0.0
        case .duringDay: 1.0
        case .afterSchoolOrWork: 2.0
        case .evening: 3.0
        case .bedtime: 4.0
        case .flexible: 5.0
        }

        let expIdx: Double = switch context.experience {
        case .brandNew: 0.0
        case .triedFewTimes: 1.0
        case .occasional: 2.0
        case .regular: 3.0
        }

        // Age safeguard: do not use emotional state for predictive profiling in Child mode.
        let moodValence: Double
        if context.ageGroup == .child {
            moodValence = 0.5
        } else {
            let rawValence = context.currentMood?.valenceScore ?? 3
            moodValence = min(1.0, max(0.0, Double(rawValence) / 5.0))
        }

        let goalOverlap: Double = if context.goals.isEmpty {
            0.0
        } else {
            Double(context.goals.filter { practice.supportedGoals.contains($0) }.count) / Double(context.goals.count)
        }

        let activityMatch = context.preferredActivities.contains(practice.activityType) ? 1.0 : 0.0

        let feedback = context.feedbackByPractice[practice.id]
        // Neutral 0.5 baseline when no explicit feedback exists (never assumes completion == helpfulness).
        let helpfulnessScore = feedback?.averageHelpfulnessNormalized ?? 0.5
        let sessionCountNormalized = min(1.0, Double(feedback?.sessionCount ?? 0) / 10.0)

        let vector = MLFeatureVector(
            ageGroupIndex: ageIdx,
            availableMinutesNormalized: minutesNormalized,
            timeOfDayIndex: timeIdx,
            experienceIndex: expIdx,
            contextualMoodValence: moodValence,
            practiceId: Double(practice.id),
            goalOverlapRatio: goalOverlap,
            activityMatch: activityMatch,
            historicalHelpfulnessScore: helpfulnessScore,
            historicalSessionCountNormalized: sessionCountNormalized
        )

        return vector.isValid ? vector : nil
    }
}
