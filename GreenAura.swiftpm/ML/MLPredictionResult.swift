import Foundation

enum MLPredictionSource: String, Sendable {
    case coreML
    case rulesFallback
}

enum MLFallbackReason: String, Sendable, Equatable {
    case modelNotBundled
    case modelLoadFailed
    case insufficientFeedbackHistory
    case invalidFeatureInput
    case invalidModelOutput
    case inferenceError
    case childPrivacyGuardrail
}

struct MLPredictionResult: Sendable, Equatable {
    let practiceId: Int
    let score: Double?
    let isValid: Bool
    let source: MLPredictionSource
    let fallbackReason: MLFallbackReason?

    static func valid(practiceId: Int, score: Double) -> MLPredictionResult {
        MLPredictionResult(
            practiceId: practiceId,
            score: min(1.0, max(0.0, score)),
            isValid: true,
            source: .coreML,
            fallbackReason: nil
        )
    }

    static func fallback(practiceId: Int, reason: MLFallbackReason) -> MLPredictionResult {
        MLPredictionResult(
            practiceId: practiceId,
            score: nil,
            isValid: false,
            source: .rulesFallback,
            fallbackReason: reason
        )
    }
}

struct HybridRecommendationConfig: Sendable, Equatable {
    /// Minimum explicit feedback-labeled sessions required before ML predictions influence ranking.
    let minimumExplicitFeedbackCount: Int
    /// Weight applied to rules-based score when blending with a valid ML prediction.
    let rulesWeight: Double
    /// Weight applied to valid ML prediction score when blending.
    let mlWeight: Double
    /// Children do not undergo emotional profiling for predictive ranking.
    let enableMLForChildren: Bool

    static let `default` = HybridRecommendationConfig(
        minimumExplicitFeedbackCount: 5,
        rulesWeight: 0.70,
        mlWeight: 0.30,
        enableMLForChildren: false
    )
}
