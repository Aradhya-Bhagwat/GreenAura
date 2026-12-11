import SwiftUI

enum AgeGroup: String, Codable, CaseIterable, Identifiable, Sendable {
    case child
    case teen
    case adult

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .child: return "Child"
        case .teen: return "Teen"
        case .adult: return "Adult"
        }
    }

    var ageRangeLabel: String {
        switch self {
        case .child: return "Ages 6–12"
        case .teen: return "Ages 13–17"
        case .adult: return "Ages 18+"
        }
    }

    var onboardingSubtitle: String {
        switch self {
        case .child: return "Playful, short nature & breathing adventures with a parent or guardian."
        case .teen: return "Calm focus for school, study breaks, and everyday balance."
        case .adult: return "Personalized routines for stress relief, clarity, and daily rest."
        }
    }

    var requiresGuardianConfirmation: Bool { self == .child }
    var supportsFreeTextJournaling: Bool { self != .child }
    var defaultMaxRecommendedMinutes: Int {
        switch self {
        case .child: return 5
        case .teen: return 15
        case .adult: return 20
        }
    }
}

enum GenderOption: String, Codable, CaseIterable, Identifiable, Sendable {
    case female = "Female"
    case male = "Male"
    case nonBinary = "Non-Binary"
    case preferNotToSay = "Prefer Not to Say"

    var id: String { rawValue }

    /// Asset name for the aura figure; returns nil for inclusive neutral nature emblem.
    var auraImageName: String? {
        switch self {
        case .female: return "female"
        case .male: return "male"
        case .nonBinary, .preferNotToSay: return nil
        }
    }
}

enum WellnessGoal: String, Codable, CaseIterable, Identifiable, Sendable {
    case stressRelief
    case focus
    case betterSleep
    case natureConnection
    case buildHabit
    case emotionalBalance
    case dailyEnergy
    case screenBreak

    var id: String { rawValue }

    func label(for ageGroup: AgeGroup) -> String {
        switch (self, ageGroup) {
        case (.stressRelief, .child): return "Feel calmer and relaxed"
        case (.stressRelief, .teen): return "Relax after a busy day"
        case (.stressRelief, .adult): return "Manage everyday stress"

        case (.focus, .child): return "Steady listening and focus"
        case (.focus, .teen): return "Stay focused while studying"
        case (.focus, .adult): return "Improve focus and productivity"

        case (.betterSleep, .child): return "Wind down calmly before bedtime"
        case (.betterSleep, .teen): return "Improve sleep"
        case (.betterSleep, .adult): return "Sleep better and relax before bed"

        case (.natureConnection, .child): return "Explore and connect with plants"
        case (.natureConnection, _): return "Feel more connected with nature"

        case (.buildHabit, .child): return "Build a gentle daily habit"
        case (.buildHabit, .teen): return "Build a mindfulness routine"
        case (.buildHabit, .adult): return "Build consistency and self-care"

        case (.emotionalBalance, .child): return "Feel steady and balanced"
        case (.emotionalBalance, .teen): return "Feel more balanced"
        case (.emotionalBalance, .adult): return "Improve everyday emotional balance"

        case (.dailyEnergy, .child): return "Bright, calm morning energy"
        case (.dailyEnergy, _): return "Feel more energetic"

        case (.screenBreak, _): return "Take short breaks from screens"
        }
    }

    var systemImage: String {
        switch self {
        case .stressRelief: return "wind"
        case .focus: return "sparkles"
        case .betterSleep: return "moon.stars.fill"
        case .natureConnection: return "leaf.fill"
        case .buildHabit: return "calendar.badge.checkmark"
        case .emotionalBalance: return "heart.fill"
        case .dailyEnergy: return "sun.max.fill"
        case .screenBreak: return "iphone.slash"
        }
    }
}

enum LifestyleProfile: String, Codable, CaseIterable, Identifiable, Sendable {
    // Child options
    case schoolAndHomework
    case playingAndOutdoors
    case schoolHobbiesActivities

    // Teen options
    case teenSchoolStudies
    case teenExamsPrep
    case teenSportsClubs
    case teenMixedActivities

    // Adult options
    case adultOfficeDesk
    case adultRemoteWork
    case adultHomemakingCaregiving
    case adultStudent
    case adultBusinessSelfEmployed
    case adultShiftIrregular

    // Shared flexible option
    case flexibleRoutine

    var id: String { rawValue }

    var title: String {
        switch self {
        case .schoolAndHomework: return "School and homework"
        case .playingAndOutdoors: return "Playing and outdoor activities"
        case .schoolHobbiesActivities: return "School, hobbies and activities"

        case .teenSchoolStudies: return "School and studies"
        case .teenExamsPrep: return "Exams and academic preparation"
        case .teenSportsClubs: return "Sports and extracurricular activities"
        case .teenMixedActivities: return "A combination of different activities"

        case .adultOfficeDesk: return "Office or desk-based work"
        case .adultRemoteWork: return "Remote or work-from-home"
        case .adultHomemakingCaregiving: return "Homemaking and caregiving"
        case .adultStudent: return "Student"
        case .adultBusinessSelfEmployed: return "Self-employed or business"
        case .adultShiftIrregular: return "Shift-based or irregular work"

        case .flexibleRoutine: return "Other / flexible routine"
        }
    }

    var systemImage: String {
        switch self {
        case .schoolAndHomework, .teenSchoolStudies, .teenExamsPrep, .adultStudent:
            return "book.closed.fill"
        case .playingAndOutdoors:
            return "sun.max.fill"
        case .schoolHobbiesActivities, .teenMixedActivities:
            return "sparkles"
        case .teenSportsClubs:
            return "figure.run"
        case .adultOfficeDesk:
            return "desktopcomputer"
        case .adultRemoteWork:
            return "laptopcomputer"
        case .adultHomemakingCaregiving:
            return "house.fill"
        case .adultBusinessSelfEmployed:
            return "briefcase.fill"
        case .adultShiftIrregular:
            return "clock.arrow.2.circlepath"
        case .flexibleRoutine:
            return "leaf.fill"
        }
    }

    static func options(for ageGroup: AgeGroup) -> [LifestyleProfile] {
        switch ageGroup {
        case .child:
            return [.schoolAndHomework, .playingAndOutdoors, .schoolHobbiesActivities, .flexibleRoutine]
        case .teen:
            return [.teenSchoolStudies, .teenExamsPrep, .teenSportsClubs, .teenMixedActivities]
        case .adult:
            return [
                .adultOfficeDesk,
                .adultRemoteWork,
                .adultHomemakingCaregiving,
                .adultStudent,
                .adultBusinessSelfEmployed,
                .adultShiftIrregular,
                .flexibleRoutine
            ]
        }
    }
}

enum TimeOfDayPreference: String, Codable, CaseIterable, Identifiable, Sendable {
    case earlyMorning
    case duringDay
    case afterSchoolOrWork
    case evening
    case bedtime
    case flexible

    var id: String { rawValue }

    var title: String {
        switch self {
        case .earlyMorning: return "Early morning"
        case .duringDay: return "During the day"
        case .afterSchoolOrWork: return "After school or work"
        case .evening: return "Evening"
        case .bedtime: return "Before bedtime"
        case .flexible: return "Flexible / whenever I get time"
        }
    }

    var defaultHour: Int {
        switch self {
        case .earlyMorning: return 7
        case .duringDay: return 13
        case .afterSchoolOrWork: return 17
        case .evening: return 19
        case .bedtime: return 21
        case .flexible: return 18
        }
    }

    var systemImage: String {
        switch self {
        case .earlyMorning: return "sunrise.fill"
        case .duringDay: return "sun.max.fill"
        case .afterSchoolOrWork: return "clock.fill"
        case .evening: return "sunset.fill"
        case .bedtime: return "moon.stars.fill"
        case .flexible: return "sparkles"
        }
    }
}

enum ChallengeTimeWindow: String, Codable, CaseIterable, Identifiable, Sendable {
    case morning
    case duringWorkOrDuties
    case evening
    case beforeBedtime
    case irregularSchedule

    var id: String { rawValue }

    var title: String {
        switch self {
        case .morning: return "Morning"
        case .duringWorkOrDuties: return "During work or daily responsibilities"
        case .evening: return "Evening"
        case .beforeBedtime: return "Before bedtime"
        case .irregularSchedule: return "My schedule changes frequently"
        }
    }
}

enum ExperienceLevel: String, Codable, CaseIterable, Identifiable, Sendable {
    case brandNew
    case triedFewTimes
    case occasional
    case regular

    var id: String { rawValue }

    var title: String {
        switch self {
        case .brandNew: return "I am completely new"
        case .triedFewTimes: return "I have tried it a few times"
        case .occasional: return "I practise occasionally"
        case .regular: return "I have a regular meditation habit"
        }
    }

    var subtitle: String {
        switch self {
        case .brandNew: return "Simple, welcoming guidance from step one."
        case .triedFewTimes: return "Comfortable with short guided sessions."
        case .occasional: return "Ready to build a steadier weekly rhythm."
        case .regular: return "Open to deeper or longer routines."
        }
    }
}

enum ActivityPreference: String, Codable, CaseIterable, Identifiable, Sendable {
    case quietBreathing
    case guidedMeditation
    case natureConnection
    case hummingSound
    case quietReflection
    case energizingBreath

    var id: String { rawValue }

    func title(for ageGroup: AgeGroup) -> String {
        switch (self, ageGroup) {
        case (.quietBreathing, .child): return "Quiet breathing"
        case (.quietBreathing, _): return "Gentle breathing exercises"

        case (.guidedMeditation, .child): return "Short calming activity before bedtime"
        case (.guidedMeditation, _): return "Guided meditation"

        case (.natureConnection, .child): return "Spending time with plants"
        case (.natureConnection, _): return "Nature and plant connection"

        case (.hummingSound, .child): return "Listening to nature & humming sounds"
        case (.hummingSound, _): return "Humming and sound-based relaxation"

        case (.quietReflection, _): return "Quiet reflection"
        case (.energizingBreath, _): return "Short energising activities"
        }
    }

    var title: String {
        title(for: .adult)
    }

    var systemImage: String {
        switch self {
        case .quietBreathing: return "lungs.fill"
        case .guidedMeditation: return "heart.circle.fill"
        case .natureConnection: return "leaf.circle.fill"
        case .hummingSound: return "waveform.circle.fill"
        case .quietReflection: return "sparkles"
        case .energizingBreath: return "flame.circle.fill"
        }
    }

    static func options(for ageGroup: AgeGroup) -> [ActivityPreference] {
        switch ageGroup {
        case .child:
            // Children receive safe, playful options without intense breathwork or open-ended reflection prompts.
            return [.quietBreathing, .hummingSound, .natureConnection, .guidedMeditation]
        case .teen, .adult:
            return ActivityPreference.allCases
        }
    }
}

enum MoodState: String, Codable, CaseIterable, Identifiable, Sendable {
    case restless
    case tired
    case distracted
    case calm
    case energized

    var id: String { rawValue }

    var title: String {
        switch self {
        case .restless: return "Restless or tense"
        case .tired: return "Tired or low energy"
        case .distracted: return "Distracted or overwhelmed"
        case .calm: return "Calm and peaceful"
        case .energized: return "Happy and energetic"
        }
    }

    var emoji: String {
        switch self {
        case .restless: return "🌊"
        case .tired: return "🌥️"
        case .distracted: return "🍃"
        case .calm: return "🌿"
        case .energized: return "☀️"
        }
    }

    var valenceScore: Int {
        switch self {
        case .restless: return 1
        case .tired: return 2
        case .distracted: return 2
        case .calm: return 4
        case .energized: return 5
        }
    }
}

enum ScheduleType: String, Codable, CaseIterable, Sendable {
    case oneTime
    case repetitive
}

enum SessionHelpfulnessFeedback: String, Codable, CaseIterable, Identifiable, Sendable {
    case helpful
    case somewhatHelpful
    case notHelpful

    var id: String { rawValue }

    var title: String {
        switch self {
        case .helpful: return "Helpful"
        case .somewhatHelpful: return "Somewhat helpful"
        case .notHelpful: return "Not helpful"
        }
    }

    var normalizedScore: Double {
        switch self {
        case .helpful: return 1.0
        case .somewhatHelpful: return 0.6
        case .notHelpful: return 0.15
        }
    }

    var starEquivalent: Int {
        switch self {
        case .helpful: return 5
        case .somewhatHelpful: return 3
        case .notHelpful: return 1
        }
    }
}

enum DurationFeedback: String, Codable, CaseIterable, Identifiable, Sendable {
    case tooShort
    case justRight
    case tooLong

    var id: String { rawValue }

    var title: String {
        switch self {
        case .tooShort: return "Too short"
        case .justRight: return "Just right"
        case .tooLong: return "Too long"
        }
    }
}

enum PredefinedReflectionTag: String, Codable, CaseIterable, Identifiable, Sendable {
    case feltPeaceful
    case easierToFocus
    case readyToRest
    case enjoyedNatureCalm
    case feltSteadier
    case restlessToday

    var id: String { rawValue }

    func label(for ageGroup: AgeGroup) -> String {
        switch (self, ageGroup) {
        case (.feltPeaceful, .child): return "Felt cozy & calm"
        case (.feltPeaceful, _): return "Felt peaceful"

        case (.easierToFocus, .child): return "Mind feels quieter"
        case (.easierToFocus, _): return "Easier to focus"

        case (.readyToRest, .child): return "Ready for rest"
        case (.readyToRest, _): return "Ready to unwind or sleep"

        case (.enjoyedNatureCalm, .child): return "Liked the nature calm"
        case (.enjoyedNatureCalm, _): return "Felt connected with nature"

        case (.feltSteadier, .child): return "Felt brave & steady"
        case (.feltSteadier, _): return "Felt more grounded"

        case (.restlessToday, _): return "Still a bit busy today"
        }
    }

    static func options(for ageGroup: AgeGroup) -> [PredefinedReflectionTag] {
        switch ageGroup {
        case .child:
            return [.feltPeaceful, .easierToFocus, .enjoyedNatureCalm, .readyToRest, .feltSteadier]
        case .teen, .adult:
            return PredefinedReflectionTag.allCases
        }
    }
}

enum SessionStatus: String, Codable, Sendable {
    case scheduled
    case attended
    case skipped

    var color: Color {
        switch self {
        case .scheduled: return .yellow
        case .attended: return .green
        case .skipped: return .red
        }
    }

    var accessibilityLabel: String {
        switch self {
        case .scheduled: return "Scheduled"
        case .attended: return "Completed"
        case .skipped: return "Missed"
        }
    }
}

enum SessionLaunchOrigin: Sendable, Equatable {
    case todaysRecommendation
    case weeklyPlan
    case explorePractice
    case quickWellness
}
