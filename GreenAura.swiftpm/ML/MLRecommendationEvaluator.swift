import Foundation

struct MLEvaluationReport: Sendable, Equatable {
    enum Status: String, Sendable {
        case insufficientData
        case evaluated
    }

    let status: Status
    let sampleCount: Int
    let baselineHitAt1: Double?
    let hybridHitAt1: Double?
    let baselineMAE: Double?
    let hybridMAE: Double?
    let notes: String
}

/// Offline on-device evaluator comparing rules-based baseline against hybrid ML ranking using explicit session feedback.
struct MLRecommendationEvaluator: Sendable {
    let minimumEvaluationSamples: Int

    init(minimumEvaluationSamples: Int = 5) {
        self.minimumEvaluationSamples = minimumEvaluationSamples
    }

    func evaluate(
        profile: UserProfile,
        snapshot: QuestionnaireSnapshot?,
        labeledRecords: [SessionRecord],
        baselineEngine: RulesBasedRecommendationEngine = RulesBasedRecommendationEngine(),
        hybridProvider: MLRecommendationProvider = MLRecommendationProvider()
    ) -> MLEvaluationReport {
        let explicitRecords = labeledRecords.filter { $0.completed && $0.explicitHelpfulnessScore != nil }
        guard explicitRecords.count >= minimumEvaluationSamples else {
            return MLEvaluationReport(
                status: .insufficientData,
                sampleCount: explicitRecords.count,
                baselineHitAt1: nil,
                hybridHitAt1: nil,
                baselineMAE: nil,
                hybridMAE: nil,
                notes: "Requires at least \(minimumEvaluationSamples) sessions with explicit helpfulness feedback before evaluation."
            )
        }

        var baselineHits = 0
        var hybridHits = 0
        var baselineAbsErrorSum = 0.0
        var hybridAbsErrorSum = 0.0

        for (idx, targetRecord) in explicitRecords.enumerated() {
            guard let targetLabel = targetRecord.explicitHelpfulnessScore else { continue }

            // Leave-one-out history so evaluation avoids leaking the target session's own feedback.
            let priorRecords = explicitRecords.enumerated().compactMap { $0.offset == idx ? nil : $0.element }
            let context = RecommendationContext(
                profile: profile,
                snapshot: snapshot,
                sessionRecords: priorRecords,
                currentMood: targetRecord.preMood,
                referenceDate: targetRecord.startedAt
            )

            let baselineRanked = baselineEngine.recommendPractices(for: context)
            let hybridRanked = hybridProvider.recommendPractices(for: context)

            if baselineRanked.first?.practice.id == targetRecord.practiceId && targetLabel >= 0.6 {
                baselineHits += 1
            }
            if hybridRanked.first?.practice.id == targetRecord.practiceId && targetLabel >= 0.6 {
                hybridHits += 1
            }

            if let baseScore = baselineRanked.first(where: { $0.practice.id == targetRecord.practiceId })?.score {
                baselineAbsErrorSum += abs(baseScore - targetLabel)
            }
            if let hybridScore = hybridRanked.first(where: { $0.practice.id == targetRecord.practiceId })?.score {
                hybridAbsErrorSum += abs(hybridScore - targetLabel)
            }
        }

        let count = Double(explicitRecords.count)
        return MLEvaluationReport(
            status: .evaluated,
            sampleCount: explicitRecords.count,
            baselineHitAt1: Double(baselineHits) / count,
            hybridHitAt1: Double(hybridHits) / count,
            baselineMAE: baselineAbsErrorSum / count,
            hybridMAE: hybridAbsErrorSum / count,
            notes: "Evaluated leave-one-out against \(explicitRecords.count) explicit on-device feedback records."
        )
    }
}
