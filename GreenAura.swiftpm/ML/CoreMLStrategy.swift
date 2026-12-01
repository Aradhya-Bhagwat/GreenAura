import CoreML
import Foundation

/// On-device Core ML ranking adapter.
/// Honestly reports unavailability until a validated, compiled `GreenAuraPracticeRanker.mlmodelc` is bundled.
final class CoreMLPracticeRankerAdapter: MLPracticeRankingAdapter, @unchecked Sendable {
    static let bundledModelName = "GreenAuraPracticeRanker"

    private let model: MLModel?

    var isModelAvailable: Bool {
        model != nil
    }

    var modelDescription: String {
        if model != nil {
            return "On-device Core ML practice ranker active (blended with transparent rules)."
        }
        return "Transparent rules-based engine active (Core ML adapter ready for future validated model)."
    }

    init(bundle: Bundle = .main) {
        guard let modelURL = bundle.url(forResource: Self.bundledModelName, withExtension: "mlmodelc") else {
            self.model = nil
            return
        }

        let config = MLModelConfiguration()
        config.computeUnits = .cpuAndNeuralEngine
        do {
            self.model = try MLModel(contentsOf: modelURL, configuration: config)
        } catch {
            GreenAuraLog.ml.error("Failed loading Core ML model: \(error.localizedDescription)")
            self.model = nil
        }
    }

    func predictedSuitabilityScore(for features: MLFeatureVector) -> Double? {
        guard let model else { return nil }
        do {
            let input = try MLDictionaryFeatureProvider(dictionary: [
                "ageGroupIndex": MLFeatureValue(double: features.ageGroupIndex),
                "availableMinutesNormalized": MLFeatureValue(double: features.availableMinutesNormalized),
                "timeOfDayIndex": MLFeatureValue(double: features.timeOfDayIndex),
                "experienceIndex": MLFeatureValue(double: features.experienceIndex),
                "currentMoodValence": MLFeatureValue(double: features.currentMoodValence),
                "practiceId": MLFeatureValue(double: features.practiceId),
                "goalOverlapRatio": MLFeatureValue(double: features.goalOverlapRatio),
                "activityMatch": MLFeatureValue(double: features.activityMatch),
                "historicalAverageRating": MLFeatureValue(double: features.historicalAverageRating),
                "historicalMoodDelta": MLFeatureValue(double: features.historicalMoodDelta)
            ])
            let output = try model.prediction(from: input)
            guard let score = output.featureValue(for: "predictedSuitability")?.doubleValue else {
                return nil
            }
            return min(1.0, max(0.0, score))
        } catch {
            GreenAuraLog.ml.error("Core ML prediction failed; falling back to rules: \(error.localizedDescription)")
            return nil
        }
    }
}
