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
        case .teen: return 10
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
    case emotionalBalance
    case dailyEnergy
    case natureConnection
    case calmMind

    var id: String { rawValue }

    func label(for ageGroup: AgeGroup) -> String {
        switch (self, ageGroup) {
        case (.stressRelief, .child): return "Calm Big Feelings"
        case (.stressRelief, .teen): return "Ease Study & Exam Stress"
        case (.stressRelief, .adult): return "Unwind Everyday Stress"

        case (.focus, .child): return "Steady Listening & Focus"
        case (.focus, .teen): return "Sharper Study Focus"
        case (.focus, .adult): return "Improve Focus & Clarity"

        case (.betterSleep, .child): return "Cozy Bedtime Wind-Down"
        case (.betterSleep, _): return "Restful Evening Sleep"

        case (.emotionalBalance, .child): return "Feel Brave & Steady"
        case (.emotionalBalance, _): return "Emotional Balance"

        case (.dailyEnergy, .child): return "Bright Morning Energy"
        case (.dailyEnergy, _): return "Refresh Energy & Clear Fog"

        case (.natureConnection, .child): return "Explore & Talk with Plants"
        case (.natureConnection, _): return "Deepen Connection with Nature"

        case (.calmMind, .child): return "Quiet a Busy Mind"
        case (.calmMind, _): return "Quiet Mental Chatter"
        }
    }

    var systemImage: String {
        switch self {
        case .stressRelief: return "wind"
        case .focus: return "sparkles"
        case .betterSleep: return "moon.stars.fill"
        case .emotionalBalance: return "heart.fill"
        case .dailyEnergy: return "sun.max.fill"
        case .natureConnection: return "leaf.fill"
        case .calmMind: return "drop.fill"
        }
    }
}

enum LifestyleProfile: String, Codable, CaseIterable, Identifiable, Sendable {
    case schoolChild
    case teenStudent
    case workingAdult
    case caregiver
    case flexibleRoutine

    var id: String { rawValue }

    var title: String {
        switch self {
        case .schoolChild: return "School & Playtime Routine"
        case .teenStudent: return "Classes, Homework & Activities"
        case .workingAdult: return "Workday & Screen-Heavy Schedule"
        case .caregiver: return "Caring for Family or Others"
        case .flexibleRoutine: return "Flexible / Changing Schedule"
        }
    }

    static func options(for ageGroup: AgeGroup) -> [LifestyleProfile] {
        switch ageGroup {
        case .child: return [.schoolChild, .flexibleRoutine]
        case .teen: return [.teenStudent, .flexibleRoutine]
        case .adult: return [.workingAdult, .teenStudent, .caregiver, .flexibleRoutine]
        }
    }
}

enum TimeOfDayPreference: String, Codable, CaseIterable, Identifiable, Sendable {
    case morning
    case afternoon
    case evening
    case bedtime

    var id: String { rawValue }

    var title: String {
        switch self {
        case .morning: return "Morning Start"
        case .afternoon: return "Afternoon Reset"
        case .evening: return "Evening Wind-Down"
        case .bedtime: return "Before Sleep"
        }
    }

    var defaultHour: Int {
        switch self {
        case .morning: return 8
        case .afternoon: return 16
        case .evening: return 19
        case .bedtime: return 21
        }
    }

    var systemImage: String {
        switch self {
        case .morning: return "sunrise.fill"
        case .afternoon: return "sun.min.fill"
        case .evening: return "sunset.fill"
        case .bedtime: return "moon.fill"
        }
    }
}

enum ExperienceLevel: String, Codable, CaseIterable, Identifiable, Sendable {
    case beginner
    case occasional
    case regular

    var id: String { rawValue }

    var title: String {
        switch self {
        case .beginner: return "Brand New"
        case .occasional: return "Tried a Few Times"
        case .regular: return "Regular Practice"
        }
    }

    var subtitle: String {
        switch self {
        case .beginner: return "Keep steps simple and short."
        case .occasional: return "Ready for gentle guided routines."
        case .regular: return "Comfortable with longer sessions."
        }
    }
}

enum ActivityPreference: String, Codable, CaseIterable, Identifiable, Sendable {
    case heartCalm
    case natureConnection
    case hummingSound
    case energizingBreath
    case quietBreathing

    var id: String { rawValue }

    var title: String {
        switch self {
        case .heartCalm: return "Heart-Centered Stillness"
        case .natureConnection: return "Connecting with a Plant"
        case .hummingSound: return "Soothing Bee Humming"
        case .energizingBreath: return "Energizing Breathwork"
        case .quietBreathing: return "Gentle Balanced Breathing"
        }
    }

    var systemImage: String {
        switch self {
        case .heartCalm: return "heart.circle.fill"
        case .natureConnection: return "leaf.circle.fill"
        case .hummingSound: return "waveform.circle.fill"
        case .energizingBreath: return "flame.circle.fill"
        case .quietBreathing: return "lungs.fill"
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
        case .restless: return "Tense / Busy"
        case .tired: return "Low Energy"
        case .distracted: return "Scattered"
        case .calm: return "Steady / Calm"
        case .energized: return "Bright / Rested"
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

    /// Numeric calm/energy valence used solely for on-device feedback trend comparisons.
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
