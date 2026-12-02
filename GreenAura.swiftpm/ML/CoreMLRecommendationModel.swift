import CoreML
import Foundation

/// Loads and validates a genuine on-device Core ML model (`GreenAuraPracticeRanker.mlmodelc` or `.mlmodel`).
/// Never synthesizes predictions when no validated model is present.
final class CoreMLRecommendationModel: CoreMLModelPredicting, @unchecked Sendable {
    static let bundledModelName = "GreenAuraPracticeRanker"
    static let expectedOutputFeatureName = "predictedSuitability"

    private let model: MLModel?
    private let loadFailureReason: MLFallbackReason?

    var isModelAvailable: Bool {
        model != nil
    }

    var modelDescription: String {
        if model != nil {
            return "On-device Core ML ranking model ready."
        }
        return "Rules-based recommendations active (no trained Core ML model bundled yet)."
    }

    init(bundle: Bundle = .main, modelURL: URL? = nil) {
        if let explicitURL = modelURL {
            let loaded = Self.loadAndValidateModel(at: explicitURL)
            self.model = loaded.model
            self.loadFailureReason = loaded.failureReason
            return
        }

        if let compiledURL = bundle.url(forResource: Self.bundledModelName, withExtension: "mlmodelc") {
            let loaded = Self.loadAndValidateModel(at: compiledURL)
            self.model = loaded.model
            self.loadFailureReason = loaded.failureReason
            return
        }

        if let sourceURL = bundle.url(forResource: Self.bundledModelName, withExtension: "mlmodel"),
           let compiledURL = try? MLModel.compileModel(at: sourceURL) {
            let loaded = Self.loadAndValidateModel(at: compiledURL)
            self.model = loaded.model
            self.loadFailureReason = loaded.failureReason
            return
        }

        self.model = nil
        self.loadFailureReason = .modelNotBundled
    }

    func predict(features: MLFeatureVector) -> MLPredictionResult {
        let practiceId = Int(features.practiceId)
        guard features.isValid else {
            return .fallback(practiceId: practiceId, reason: .invalidFeatureInput)
        }
        guard let model else {
            return .fallback(practiceId: practiceId, reason: loadFailureReason ?? .modelNotBundled)
        }

        do {
            let provider = try MLDictionaryFeatureProvider(dictionary: [
                "ageGroupIndex": MLFeatureValue(double: features.ageGroupIndex),
                "availableMinutesNormalized": MLFeatureValue(double: features.availableMinutesNormalized),
                "timeOfDayIndex": MLFeatureValue(double: features.timeOfDayIndex),
                "experienceIndex": MLFeatureValue(double: features.experienceIndex),
                "contextualMoodValence": MLFeatureValue(double: features.contextualMoodValence),
                "practiceId": MLFeatureValue(double: features.practiceId),
                "goalOverlapRatio": MLFeatureValue(double: features.goalOverlapRatio),
                "activityMatch": MLFeatureValue(double: features.activityMatch),
                "historicalHelpfulnessScore": MLFeatureValue(double: features.historicalHelpfulnessScore),
                "historicalSessionCountNormalized": MLFeatureValue(double: features.historicalSessionCountNormalized)
            ])
            let output = try model.prediction(from: provider)
            guard let rawValue = output.featureValue(for: Self.expectedOutputFeatureName)?.doubleValue,
                  rawValue.isFinite,
                  (0.0...1.0).contains(rawValue) else {
                return .fallback(practiceId: practiceId, reason: .invalidModelOutput)
            }
            return .valid(practiceId: practiceId, score: rawValue)
        } catch {
            GreenAuraLog.ml.error("Core ML inference failed; falling back to rules: \(error.localizedDescription)")
            return .fallback(practiceId: practiceId, reason: .inferenceError)
        }
    }

    private static func loadAndValidateModel(at url: URL) -> (model: MLModel?, failureReason: MLFallbackReason?) {
        let config = MLModelConfiguration()
        config.computeUnits = .cpuAndNeuralEngine
        do {
            let loaded = try MLModel(contentsOf: url, configuration: config)
            let inputNames = Set(loaded.modelDescription.inputDescriptionsByName.keys)
            let outputNames = Set(loaded.modelDescription.outputDescriptionsByName.keys)
            let requiredInputs = Set(MLFeatureVector.requiredFeatureNames)

            guard requiredInputs.isSubset(of: inputNames),
                  outputNames.contains(expectedOutputFeatureName) else {
                GreenAuraLog.ml.error("Core ML schema mismatch; falling back to rules.")
                return (nil, .modelLoadFailed)
            }
            return (loaded, nil)
        } catch {
            GreenAuraLog.ml.error("Failed loading Core ML model: \(error.localizedDescription)")
            return (nil, .modelLoadFailed)
        }
    }
}

/// Manages lifecycle and status reporting for GreenAura's on-device Core ML model.
final class MLModelManager: @unchecked Sendable {
    private let lock = NSLock()
    private var cachedModel: (any CoreMLModelPredicting)?
    private let factory: @Sendable () -> any CoreMLModelPredicting

    init(factory: @escaping @Sendable () -> any CoreMLModelPredicting = { CoreMLRecommendationModel() }) {
        self.factory = factory
    }

    func model() -> any CoreMLModelPredicting {
        lock.lock()
        defer { lock.unlock() }
        if let cachedModel {
            return cachedModel
        }
        let created = factory()
        cachedModel = created
        return created
    }

    var isModelAvailable: Bool {
        model().isModelAvailable
    }

    var statusDescription: String {
        model().modelDescription
    }
}
