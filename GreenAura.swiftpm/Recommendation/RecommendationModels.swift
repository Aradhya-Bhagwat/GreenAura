import Foundation

struct PracticeFeedbackSummary: Sendable {
    let practiceId: Int
    let sessionCount: Int
    let averageRating: Double // 1.0 ... 5.0
    let averageMoodDelta: Double // postMood.valence - preMood.valence
    let lastCompletedAt: Date?

    static func aggregate(from records: [SessionRecord]) -> [Int: PracticeFeedbackSummary] {
        let grouped = Dictionary(grouping: records.filter(\.completed), by: \.practiceId)
        var result: [Int: PracticeFeedbackSummary] = [:]

        for (practiceId, items) in grouped {
            let ratings = items.compactMap(\.helpfulnessRating).map(Double.init)
            let avgRating = ratings.isEmpty ? 3.5 : (ratings.reduce(0, +) / Double(ratings.count))

            let deltas: [Double] = items.compactMap { record in
                guard let pre = record.preMood, let post = record.postMood else { return nil }
                return Double(post.valenceScore - pre.valenceScore)
            }
            let avgDelta = deltas.isEmpty ? 0.0 : (deltas.reduce(0, +) / Double(deltas.count))

            result[practiceId] = PracticeFeedbackSummary(
                practiceId: practiceId,
                sessionCount: items.count,
                averageRating: avgRating,
                averageMoodDelta: avgDelta,
                lastCompletedAt: items.map(\.endedAt).max()
            )
        }
        return result
    }
}

struct RecommendationContext: Sendable {
    let ageGroup: AgeGroup
    let lifestyle: LifestyleProfile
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

/// Numeric, privacy-preserving feature vector designed for future Core ML tabular ranking integration.
struct MLFeatureVector: Sendable {
    let ageGroupIndex: Double
    let availableMinutesNormalized: Double
    let timeOfDayIndex: Double
    let experienceIndex: Double
    let currentMoodValence: Double
    let practiceId: Double
    let goalOverlapRatio: Double
    let activityMatch: Double
    let historicalAverageRating: Double
    let historicalMoodDelta: Double
}
