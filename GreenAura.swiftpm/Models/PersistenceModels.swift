import Foundation
import SwiftData

@Model
final class UserProfile {
    var id: UUID
    var name: String
    var email: String
    var ageGroupRaw: String
    var genderRaw: String
    var guardianConfirmed: Bool
    var reduceMotionEnabled: Bool
    var audioGuidanceEnabled: Bool
    var gentleRemindersEnabled: Bool
    var notificationsEnabled: Bool
    var optInReflectionInsights: Bool
    var avatarFilename: String?
    var hasCompletedOnboarding: Bool
    var hasCompletedQuestionnaire: Bool
    var createdAt: Date

    init(
        id: UUID = UUID(),
        name: String = "",
        email: String = "",
        ageGroup: AgeGroup = .adult,
        gender: GenderOption = .preferNotToSay,
        guardianConfirmed: Bool = false,
        reduceMotionEnabled: Bool = false,
        audioGuidanceEnabled: Bool = true,
        gentleRemindersEnabled: Bool = true,
        notificationsEnabled: Bool = false,
        optInReflectionInsights: Bool = false,
        avatarFilename: String? = nil,
        hasCompletedOnboarding: Bool = false,
        hasCompletedQuestionnaire: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.email = email
        self.ageGroupRaw = ageGroup.rawValue
        self.genderRaw = gender.rawValue
        self.guardianConfirmed = guardianConfirmed
        self.reduceMotionEnabled = reduceMotionEnabled
        self.audioGuidanceEnabled = audioGuidanceEnabled
        self.gentleRemindersEnabled = gentleRemindersEnabled
        self.notificationsEnabled = notificationsEnabled
        self.optInReflectionInsights = optInReflectionInsights
        self.avatarFilename = avatarFilename
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.hasCompletedQuestionnaire = hasCompletedQuestionnaire
        self.createdAt = createdAt
    }

    var ageGroup: AgeGroup {
        get { AgeGroup(rawValue: ageGroupRaw) ?? .adult }
        set { ageGroupRaw = newValue.rawValue }
    }

    var gender: GenderOption {
        get { GenderOption(rawValue: genderRaw) ?? .preferNotToSay }
        set { genderRaw = newValue.rawValue }
    }
}

/// Clean, strongly-typed questionnaire output prepared for Milestone 4 RecommendationProviding.
struct QuestionnaireResponse: Sendable {
    let ageGroup: AgeGroup
    let lifestyle: LifestyleProfile
    let goals: [WellnessGoal]
    let availableDailyMinutes: Int
    let preferredDurationMinutes: Int
    let preferredTime: TimeOfDayPreference
    let challengeWindow: ChallengeTimeWindow?
    let preferredActivities: [ActivityPreference]
    let experience: ExperienceLevel
    let currentMood: MoodState?
    let completedAt: Date
    let version: Int
}

@Model
final class QuestionnaireSnapshot {
    var id: UUID
    var version: Int
    var isCompleted: Bool
    var lastStepIndex: Int
    var completedAt: Date
    var ageGroupRaw: String
    var lifestyleRaw: String
    var availableMinutes: Int
    var preferredDurationMinutes: Int
    var preferredTimeRaw: String
    var challengeWindowRaw: String?
    var experienceRaw: String
    var goalsRaw: [String]
    var preferredActivitiesRaw: [String]
    var baselineMoodRaw: String?

    init(
        id: UUID = UUID(),
        version: Int = 1,
        isCompleted: Bool = true,
        lastStepIndex: Int = 0,
        completedAt: Date = Date(),
        ageGroup: AgeGroup = .adult,
        lifestyle: LifestyleProfile = .flexibleRoutine,
        availableMinutes: Int = 5,
        preferredDurationMinutes: Int = 5,
        preferredTime: TimeOfDayPreference = .evening,
        challengeWindow: ChallengeTimeWindow? = nil,
        experience: ExperienceLevel = .brandNew,
        goals: [WellnessGoal] = [.stressRelief],
        preferredActivities: [ActivityPreference] = [],
        baselineMood: MoodState? = nil
    ) {
        self.id = id
        self.version = version
        self.isCompleted = isCompleted
        self.lastStepIndex = lastStepIndex
        self.completedAt = completedAt
        self.ageGroupRaw = ageGroup.rawValue
        self.lifestyleRaw = lifestyle.rawValue
        self.availableMinutes = availableMinutes
        self.preferredDurationMinutes = preferredDurationMinutes
        self.preferredTimeRaw = preferredTime.rawValue
        self.challengeWindowRaw = challengeWindow?.rawValue
        self.experienceRaw = experience.rawValue
        self.goalsRaw = goals.map(\.rawValue)
        self.preferredActivitiesRaw = preferredActivities.map(\.rawValue)
        self.baselineMoodRaw = baselineMood?.rawValue
    }

    var ageGroup: AgeGroup {
        get { AgeGroup(rawValue: ageGroupRaw) ?? .adult }
        set { ageGroupRaw = newValue.rawValue }
    }

    var lifestyle: LifestyleProfile {
        get { LifestyleProfile(rawValue: lifestyleRaw) ?? .flexibleRoutine }
        set { lifestyleRaw = newValue.rawValue }
    }

    var preferredTime: TimeOfDayPreference {
        get { TimeOfDayPreference(rawValue: preferredTimeRaw) ?? .evening }
        set { preferredTimeRaw = newValue.rawValue }
    }

    var challengeWindow: ChallengeTimeWindow? {
        get { challengeWindowRaw.flatMap(ChallengeTimeWindow.init(rawValue:)) }
        set { challengeWindowRaw = newValue?.rawValue }
    }

    var experience: ExperienceLevel {
        get { ExperienceLevel(rawValue: experienceRaw) ?? .brandNew }
        set { experienceRaw = newValue.rawValue }
    }

    var goals: [WellnessGoal] {
        get { goalsRaw.compactMap(WellnessGoal.init(rawValue:)) }
        set { goalsRaw = newValue.map(\.rawValue) }
    }

    var preferredActivities: [ActivityPreference] {
        get { preferredActivitiesRaw.compactMap(ActivityPreference.init(rawValue:)) }
        set { preferredActivitiesRaw = newValue.map(\.rawValue) }
    }

    var baselineMood: MoodState? {
        get { baselineMoodRaw.flatMap(MoodState.init(rawValue:)) }
        set { baselineMoodRaw = newValue?.rawValue }
    }

    func toStructuredResponse() -> QuestionnaireResponse {
        QuestionnaireResponse(
            ageGroup: ageGroup,
            lifestyle: lifestyle,
            goals: goals,
            availableDailyMinutes: availableMinutes,
            preferredDurationMinutes: preferredDurationMinutes,
            preferredTime: preferredTime,
            challengeWindow: challengeWindow,
            preferredActivities: preferredActivities,
            experience: experience,
            currentMood: baselineMood,
            completedAt: completedAt,
            version: version
        )
    }
}

@Model
final class ScheduledRoutine {
    var id: UUID
    var title: String
    var practiceId: Int
    var scheduleTypeRaw: String
    var scheduledDate: Date
    var repeatWeekdays: [Int]
    var durationMinutes: Int
    var isActive: Bool
    var recommendationReason: String
    var attendedDateKeys: [String]
    var skippedDateKeys: [String]

    init(
        id: UUID = UUID(),
        title: String,
        practiceId: Int = 1,
        scheduleType: ScheduleType = .oneTime,
        scheduledDate: Date = Date(),
        repeatWeekdays: [Int] = [],
        durationMinutes: Int = 5,
        isActive: Bool = true,
        recommendationReason: String = "",
        attendedDateKeys: [String] = [],
        skippedDateKeys: [String] = []
    ) {
        self.id = id
        self.title = title
        self.practiceId = practiceId
        self.scheduleTypeRaw = scheduleType.rawValue
        self.scheduledDate = scheduledDate
        self.repeatWeekdays = repeatWeekdays.filter { (1...7).contains($0) }.sorted()
        self.durationMinutes = durationMinutes
        self.isActive = isActive
        self.recommendationReason = recommendationReason
        self.attendedDateKeys = attendedDateKeys
        self.skippedDateKeys = skippedDateKeys
    }

    var scheduleType: ScheduleType {
        get { ScheduleType(rawValue: scheduleTypeRaw) ?? .oneTime }
        set { scheduleTypeRaw = newValue.rawValue }
    }

    var practice: Practice? {
        Practice.find(byID: practiceId)
    }

    var formattedDays: String {
        let symbols = ["S", "M", "T", "W", "T", "F", "S"]
        return repeatWeekdays
            .filter { (1...7).contains($0) }
            .sorted()
            .map { symbols[$0 - 1] }
            .joined(separator: " ")
    }

    func isScheduled(on date: Date, calendar: Calendar = .current) -> Bool {
        guard isActive else { return false }
        if scheduleType == .oneTime {
            return calendar.isDate(date, inSameDayAs: scheduledDate)
        }
        let weekday = calendar.component(.weekday, from: date)
        return repeatWeekdays.contains(weekday)
    }

    /// Evaluates whether the routine is currently within its recommended reminder window (+/- 30 min) and pending today.
    func isWithinRecommendedWindow(now: Date = Date(), calendar: Calendar = .current) -> Bool {
        guard canStart(on: now, calendar: calendar) else { return false }
        let comps = calendar.dateComponents([.hour, .minute], from: scheduledDate)
        guard let targetToday = calendar.date(
            bySettingHour: comps.hour ?? 8,
            minute: comps.minute ?? 0,
            second: 0,
            of: now
        ) else { return false }

        let windowStart = targetToday.addingTimeInterval(-15 * 60)
        let windowEnd = targetToday.addingTimeInterval(30 * 60)
        return now >= windowStart && now <= windowEnd
    }

    /// True only when the routine is scheduled on `now`'s calendar day/date and has not yet been completed today.
    func canStart(on now: Date = Date(), calendar: Calendar = .current) -> Bool {
        guard isScheduled(on: now, calendar: calendar) else { return false }
        return !attendedDateKeys.contains(now.dayKey)
    }

    /// Returns the next upcoming scheduled date (including today if pending), or nil if a one-time routine is in the past.
    func nextScheduledDate(from now: Date = Date(), calendar: Calendar = .current) -> Date? {
        guard isActive else { return nil }
        let todayStart = calendar.startOfDay(for: now)
        let timeComps = calendar.dateComponents([.hour, .minute], from: scheduledDate)
        let hour = timeComps.hour ?? 8
        let minute = timeComps.minute ?? 0

        if scheduleType == .oneTime {
            let targetStart = calendar.startOfDay(for: scheduledDate)
            if targetStart < todayStart {
                return nil
            }
            if targetStart == todayStart && attendedDateKeys.contains(now.dayKey) {
                return nil
            }
            return scheduledDate
        }

        for offset in 0...7 {
            guard let candidateDay = calendar.date(byAdding: .day, value: offset, to: todayStart) else { continue }
            if isScheduled(on: candidateDay, calendar: calendar) {
                if offset == 0 && attendedDateKeys.contains(candidateDay.dayKey) {
                    continue
                }
                return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: candidateDay) ?? candidateDay
            }
        }
        return nil
    }

    func availabilityLabel(on now: Date = Date(), calendar: Calendar = .current) -> String {
        if isScheduled(on: now, calendar: calendar) {
            return attendedDateKeys.contains(now.dayKey) ? "Done for today" : "Available anytime today"
        }
        if let nextDate = nextScheduledDate(from: now, calendar: calendar) {
            if scheduleType == .oneTime {
                return "Scheduled: \(nextDate.weekdayShortString), \(nextDate.dayNumberString)"
            }
            return "Next: \(nextDate.weekdayFullString)"
        }
        return "Schedule ended"
    }

    func status(for date: Date, now: Date = Date(), calendar: Calendar = .current) -> SessionStatus? {
        guard isScheduled(on: date, calendar: calendar) else { return nil }
        let key = date.dayKey
        if attendedDateKeys.contains(key) { return .attended }
        if skippedDateKeys.contains(key) { return .skipped }

        // A scheduled session stays open for the entire calendar day; it becomes missed (.skipped) once that day passes.
        if calendar.startOfDay(for: date) < calendar.startOfDay(for: now) {
            return .skipped
        }
        return .scheduled
    }

    func markAttended(on date: Date = Date()) {
        let key = date.dayKey
        if !attendedDateKeys.contains(key) {
            attendedDateKeys.append(key)
        }
        skippedDateKeys.removeAll { $0 == key }
    }
}

@Model
final class SessionRecord {
    var id: UUID
    var practiceId: Int
    var practiceName: String
    var startedAt: Date
    var endedAt: Date
    var plannedDurationSeconds: Int
    var actualDurationSeconds: Int
    var completed: Bool
    var preMoodRaw: String?
    var postMoodRaw: String?
    var helpfulnessRating: Int?
    var helpfulnessFeedbackRaw: String?
    var durationFeedbackRaw: String?
    var interestedInSimilar: Bool?
    var isExtraActivity: Bool = false

    init(
        id: UUID = UUID(),
        practiceId: Int,
        practiceName: String,
        startedAt: Date,
        endedAt: Date = Date(),
        plannedDurationSeconds: Int,
        actualDurationSeconds: Int,
        completed: Bool,
        preMood: MoodState? = nil,
        postMood: MoodState? = nil,
        helpfulnessRating: Int? = nil,
        helpfulnessFeedback: SessionHelpfulnessFeedback? = nil,
        durationFeedback: DurationFeedback? = nil,
        interestedInSimilar: Bool? = nil,
        isExtraActivity: Bool = false
    ) {
        self.id = id
        self.practiceId = practiceId
        self.practiceName = practiceName
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.plannedDurationSeconds = plannedDurationSeconds
        self.actualDurationSeconds = actualDurationSeconds
        self.completed = completed
        self.preMoodRaw = preMood?.rawValue
        self.postMoodRaw = postMood?.rawValue
        self.helpfulnessRating = helpfulnessRating ?? helpfulnessFeedback?.starEquivalent
        self.helpfulnessFeedbackRaw = helpfulnessFeedback?.rawValue
        self.durationFeedbackRaw = durationFeedback?.rawValue
        self.interestedInSimilar = interestedInSimilar
        self.isExtraActivity = isExtraActivity
    }

    var preMood: MoodState? {
        get { preMoodRaw.flatMap(MoodState.init(rawValue:)) }
        set { preMoodRaw = newValue?.rawValue }
    }

    var postMood: MoodState? {
        get { postMoodRaw.flatMap(MoodState.init(rawValue:)) }
        set { postMoodRaw = newValue?.rawValue }
    }

    var helpfulnessFeedback: SessionHelpfulnessFeedback? {
        get { helpfulnessFeedbackRaw.flatMap(SessionHelpfulnessFeedback.init(rawValue:)) }
        set {
            helpfulnessFeedbackRaw = newValue?.rawValue
            if let newValue {
                helpfulnessRating = newValue.starEquivalent
            }
        }
    }

    var durationFeedback: DurationFeedback? {
        get { durationFeedbackRaw.flatMap(DurationFeedback.init(rawValue:)) }
        set { durationFeedbackRaw = newValue?.rawValue }
    }

    /// Returns a normalized explicit helpfulness label (0...1), or nil if the user skipped feedback.
    /// Never infers helpfulness purely from session completion.
    var explicitHelpfulnessScore: Double? {
        if let feedback = helpfulnessFeedback {
            return feedback.normalizedScore
        }
        if let rating = helpfulnessRating, (1...5).contains(rating) {
            return Double(rating - 1) / 4.0
        }
        return nil
    }
}

@Model
final class MomentEntry {
    var id: UUID
    var title: String
    var practiceId: Int
    var practiceName: String
    var date: Date
    var startTimeText: String
    var endTimeText: String
    var durationMinutes: Int
    var beforePhotoFilename: String?
    var afterPhotoFilename: String?
    var preMoodRaw: String?
    var postMoodRaw: String?
    var predefinedReflections: [String]
    var reflectionText: String?
    var extractedThemes: [String]
    var isExtraActivity: Bool = false

    init(
        id: UUID = UUID(),
        title: String,
        practiceId: Int,
        practiceName: String,
        date: Date = Date(),
        startTimeText: String,
        endTimeText: String,
        durationMinutes: Int,
        beforePhotoFilename: String? = nil,
        afterPhotoFilename: String? = nil,
        preMood: MoodState? = nil,
        postMood: MoodState? = nil,
        predefinedReflections: [String] = [],
        reflectionText: String? = nil,
        extractedThemes: [String] = [],
        isExtraActivity: Bool = false
    ) {
        self.id = id
        self.title = title
        self.practiceId = practiceId
        self.practiceName = practiceName
        self.date = date
        self.startTimeText = startTimeText
        self.endTimeText = endTimeText
        self.durationMinutes = durationMinutes
        self.beforePhotoFilename = beforePhotoFilename
        self.afterPhotoFilename = afterPhotoFilename
        self.preMoodRaw = preMood?.rawValue
        self.postMoodRaw = postMood?.rawValue
        self.predefinedReflections = predefinedReflections
        self.reflectionText = reflectionText
        self.extractedThemes = extractedThemes
        self.isExtraActivity = isExtraActivity
    }

    var categoryName: String {
        if practiceId == 0 {
            return "Quick Breath"
        }
        return Practice.find(byID: practiceId)?.category ?? "Wellness"
    }

    var preMood: MoodState? { preMoodRaw.flatMap(MoodState.init(rawValue:)) }
    var postMood: MoodState? { postMoodRaw.flatMap(MoodState.init(rawValue:)) }

    var moodShiftSummary: String? {
        switch (preMood, postMood) {
        case let (pre?, post?):
            return "\(pre.emoji) \(pre.title) → \(post.emoji) \(post.title)"
        case let (_, post?):
            return "Felt \(post.emoji) \(post.title)"
        case let (pre?, _):
            return "Started \(pre.emoji) \(pre.title)"
        case (nil, nil):
            return nil
        }
    }
}
