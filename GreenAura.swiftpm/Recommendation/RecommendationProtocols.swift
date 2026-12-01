import Foundation

protocol RecommendationProviding: Sendable {
    func recommendPractices(for context: RecommendationContext) -> [RecommendedPractice]
    func buildWeeklyPlan(for context: RecommendationContext) -> [PlanDraft]
}

protocol PracticeScoring: Sendable {
    func score(practice: Practice, context: RecommendationContext) -> RecommendedPractice
}

protocol MLFeatureBuilding: Sendable {
    func makeFeatureVector(for practice: Practice, context: RecommendationContext) -> MLFeatureVector
}

protocol MLPracticeRankingAdapter: Sendable {
    var isModelAvailable: Bool { get }
    var modelDescription: String { get }
    func predictedSuitabilityScore(for features: MLFeatureVector) -> Double?
}
