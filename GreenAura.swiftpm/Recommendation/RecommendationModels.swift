import Foundation

struct PracticeFeedbackSummary: Sendable {
    let practiceId: Int
    let sessionCount: Int
    let explicitFeedbackCount: Int
    let averageRating: Double? // 1.0 ... 5.0 (nil if no explicit feedback provided)
    let averageHelpfulnessNormalized: Double? // 0.0 ... 1.0 (nil if no explicit feedback provided)
    let averageMoodDelta: Double // postMood.valence - preMood.valence
    let similarInterestCount: Int
    let lastCompletedAt: Date?

    static func aggregate(from records: [SessionRecord]) -> [Int: PracticeFeedbackSummary] {
        let grouped = Dictionary(grouping: records.filter(\.completed), by: \.practiceId)
        var result: [Int: PracticeFeedbackSummary] = [:]

        for (practiceId, items) in grouped {
            let explicitScores = items.compactMap(\.explicitHelpfulnessScore)
            let avgNormalized: Double? = explicitScores.isEmpty
                ? nil
                : (explicitScores.reduce(0, +) / Double(explicitScores.count))

            let ratings = items.compactMap { record -> Double? in
                if let r = record.helpfulnessRating { return Double(r) }
                if let fb = record.helpfulnessFeedback { return Double(fb.starEquivalent) }
                return nil
            }
            let avgRating: Double? = ratings.isEmpty
                ? nil
                : (ratings.reduce(0, +) / Double(ratings.count))

            let deltas: [Double] = items.compactMap { record in
                guard let pre = record.preMood, let post = record.postMood else { return nil }
                return Double(post.valenceScore - pre.valenceScore)
            }
            let avgDelta = deltas.isEmpty ? 0.0 : (deltas.reduce(0, +) / Double(deltas.count))

            let similarCount = items.filter { $0.interestedInSimilar == true }.count

            result[practiceId] = PracticeFeedbackSummary(
                practiceId: practiceId,
                sessionCount: items.count,
                explicitFeedbackCount: explicitScores.count,
                averageRating: avgRating,
                averageHelpfulnessNormalized: avgNormalized,
                averageMoodDelta: avgDelta,
                similarInterestCount: similarCount,
                lastCompletedAt: items.map(\.endedAt).max()
            )
        }
        return result
    }
}

struct RecommendationContext: Sendable {
    let ageGroup: AgeGroup
    let lifestyle: LifestyleProfile
    let challengeWindow: ChallengeTimeWindow?
    let availableMinutes: Int
    let preferredTime: TimeOfDayPreference
    let experience: ExperienceLevel
    let goals: [WellnessGoal]
    let preferredActivities: [ActivityPreference]
    let currentMood: MoodState?
    let feedbackByPractice: [Int: PracticeFeedbackSummary]
    let referenceDate: Date

    init(
        ageGroup: AgeGroup,
        lifestyle: LifestyleProfile = .flexibleRoutine,
        challengeWindow: ChallengeTimeWindow? = nil,
        availableMinutes: Int = 5,
        preferredTime: TimeOfDayPreference = .evening,
        experience: ExperienceLevel = .brandNew,
        goals: [WellnessGoal] = [.stressRelief],
        preferredActivities: [ActivityPreference] = [],
        currentMood: MoodState? = nil,
        feedbackByPractice: [Int: PracticeFeedbackSummary] = [:],
        referenceDate: Date = Date()
    ) {
        self.ageGroup = ageGroup
        self.lifestyle = lifestyle
        self.challengeWindow = challengeWindow
        self.availableMinutes = availableMinutes
        self.preferredTime = preferredTime
        self.experience = experience
        self.goals = goals
        self.preferredActivities = preferredActivities
        self.currentMood = currentMood
        self.feedbackByPractice = feedbackByPractice
        self.referenceDate = referenceDate
    }

    init(
        profile: UserProfile,
        snapshot: QuestionnaireSnapshot?,
        sessionRecords: [SessionRecord],
        currentMood: MoodState? = nil,
        referenceDate: Date = Date()
    ) {
        self.ageGroup = profile.ageGroup
        self.lifestyle = snapshot?.lifestyle ?? .flexibleRoutine
        self.challengeWindow = snapshot?.challengeWindow
        self.availableMinutes = snapshot?.preferredDurationMinutes ?? snapshot?.availableMinutes ?? 5
        self.preferredTime = snapshot?.preferredTime ?? .evening
        self.experience = snapshot?.experience ?? .brandNew
        self.goals = snapshot?.goals.isEmpty == false ? (snapshot?.goals ?? [.stressRelief]) : [.stressRelief]
        self.preferredActivities = snapshot?.preferredActivities ?? []
        self.currentMood = currentMood ?? snapshot?.baselineMood
        self.feedbackByPractice = PracticeFeedbackSummary.aggregate(from: sessionRecords)
        self.referenceDate = referenceDate
    }
}

struct RecommendationReason: Identifiable, Hashable, Sendable {
    enum Category: String, Sendable {
        case goal
        case mood
        case activity
        case schedule
        case feedback
        case safety
    }

    let id = UUID()
    let category: Category
    let text: String
}

struct RecommendedPractice: Identifiable, Sendable {
    var id: Int { practice.id }
    let practice: Practice
    let score: Double
    let recommendedDurationMinutes: Int
    let reasons: [RecommendationReason]
    let explanationSummary: String
    let scoreBreakdown: [String: Double]
}

struct PlanDraft: Identifiable, Sendable {
    let id = UUID()
    let title: String
    let practice: Practice
    let weekdays: [Int]
    let hour: Int
    let minute: Int
    let durationMinutes: Int
    let reasonSummary: String
}

/// Numeric, privacy-preserving feature vector designed for on-device Core ML tabular ranking.
/// Never includes names, emails, free-text reflections, or child emotional profiling.
struct MLFeatureVector: Sendable, Equatable {
    let ageGroupIndex: Double
    let availableMinutesNormalized: Double
    let timeOfDayIndex: Double
    let experienceIndex: Double
    let contextualMoodValence: Double
    let practiceId: Double
    let goalOverlapRatio: Double
    let activityMatch: Double
    let historicalHelpfulnessScore: Double
    let historicalSessionCountNormalized: Double

    static let requiredFeatureNames: [String] = [
        "ageGroupIndex",
        "availableMinutesNormalized",
        "timeOfDayIndex",
        "experienceIndex",
        "contextualMoodValence",
        "practiceId",
        "goalOverlapRatio",
        "activityMatch",
        "historicalHelpfulnessScore",
        "historicalSessionCountNormalized"
    ]

    var isValid: Bool {
        let values = [
            ageGroupIndex,
            availableMinutesNormalized,
            timeOfDayIndex,
            experienceIndex,
            contextualMoodValence,
            practiceId,
            goalOverlapRatio,
            activityMatch,
            historicalHelpfulnessScore,
            historicalSessionCountNormalized
        ]
        guard values.allSatisfy(\.isFinite) else { return false }
        return (0.0...1.0).contains(availableMinutesNormalized)
            && (0.0...1.0).contains(contextualMoodValence)
            && (0.0...1.0).contains(goalOverlapRatio)
            && (0.0...1.0).contains(activityMatch)
            && (0.0...1.0).contains(historicalHelpfulnessScore)
            && (0.0...1.0).contains(historicalSessionCountNormalized)
            && (1.0...Double(max(1, allPractices.count))).contains(practiceId)
    }
}
