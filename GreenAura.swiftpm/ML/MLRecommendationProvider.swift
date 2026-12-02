import Foundation

/// Hybrid recommendation provider coordinating transparent rules, AgeSafetyPolicy, and Core ML ranking.
struct MLRecommendationProvider: RecommendationProviding {
    private let rulesEngine: RulesBasedRecommendationEngine
    private let featureExtractor: MLFeatureExtractor
    private let modelManager: MLModelManager
    private let config: HybridRecommendationConfig
    private let planGenerator = WeeklyPlanGenerator()

    init(
        rulesEngine: RulesBasedRecommendationEngine = RulesBasedRecommendationEngine(),
        featureExtractor: MLFeatureExtractor = MLFeatureExtractor(),
        modelManager: MLModelManager = MLModelManager(),
        config: HybridRecommendationConfig = .default
    ) {
        self.rulesEngine = rulesEngine
        self.featureExtractor = featureExtractor
        self.modelManager = modelManager
        self.config = config
    }

    var statusDescription: String {
        modelManager.statusDescription
    }

    func recommendPractices(for context: RecommendationContext) -> [RecommendedPractice] {
        // 1. Rules-based candidates (already filtered by AgeSafetyPolicy).
        let ruleCandidates = rulesEngine.recommendPractices(for: context)
            .filter { AgeSafetyPolicy.isPracticeEligible($0.practice, for: context.ageGroup) }

        let totalExplicitFeedback = context.feedbackByPractice.values.reduce(0) { $0 + $1.explicitFeedbackCount }
        let model = modelManager.model()

        // 2. Check safety, availability, and feedback sufficiency before invoking ML.
        let canAttemptML = model.isModelAvailable
            && totalExplicitFeedback >= config.minimumExplicitFeedbackCount
            && (context.ageGroup != .child || config.enableMLForChildren)

        guard canAttemptML else {
            return ruleCandidates
        }

        // 3. Score eligible candidates with ML and blend safely.
        let blended: [RecommendedPractice] = ruleCandidates.map { candidate in
            guard let features = featureExtractor.makeFeatureVector(for: candidate.practice, context: context) else {
                return candidate
            }
            let prediction = model.predict(features: features)
            guard prediction.isValid, let mlScore = prediction.score else {
                return candidate
            }

            let combinedScore = min(
                1.0,
                max(0.0, (candidate.score * config.rulesWeight) + (mlScore * config.mlWeight))
            )
            var updatedBreakdown = candidate.scoreBreakdown
            updatedBreakdown["ml"] = mlScore

            return RecommendedPractice(
                practice: candidate.practice,
                score: combinedScore,
                recommendedDurationMinutes: candidate.recommendedDurationMinutes,
                reasons: candidate.reasons,
                explanationSummary: candidate.explanationSummary,
                scoreBreakdown: updatedBreakdown
            )
        }

        return blended
            .filter { AgeSafetyPolicy.isPracticeEligible($0.practice, for: context.ageGroup) }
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

    /// Diagnostic helper for tests & offline evaluation verifying fallback reasons cleanly.
    func evaluatePredictionDiagnostic(for practice: Practice, context: RecommendationContext) -> MLPredictionResult {
        if context.ageGroup == .child && !config.enableMLForChildren {
            return .fallback(practiceId: practice.id, reason: .childPrivacyGuardrail)
        }
        let totalExplicitFeedback = context.feedbackByPractice.values.reduce(0) { $0 + $1.explicitFeedbackCount }
        if totalExplicitFeedback < config.minimumExplicitFeedbackCount {
            return .fallback(practiceId: practice.id, reason: .insufficientFeedbackHistory)
        }
        guard let features = featureExtractor.makeFeatureVector(for: practice, context: context) else {
            return .fallback(practiceId: practice.id, reason: .invalidFeatureInput)
        }
        return modelManager.model().predict(features: features)
    }
}
