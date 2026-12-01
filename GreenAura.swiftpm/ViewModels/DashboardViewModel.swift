import Foundation
import Observation

struct WellnessInsightsSummary: Sendable {
    let completedSessionsCount: Int
    let totalMindfulMinutes: Int
    let favoritePracticeName: String?
    let positiveShiftRateText: String?
    let engineModeLabel: String
}

@Observable
@MainActor
final class DashboardViewModel {
    private let engine: any RecommendationProviding
    private let mlAdapter: any MLPracticeRankingAdapter

    init(mlAdapter: any MLPracticeRankingAdapter = CoreMLPracticeRankerAdapter()) {
        self.mlAdapter = mlAdapter
        self.engine = RulesBasedRecommendationEngine(mlAdapter: mlAdapter)
    }

    func personalizedGreeting(for profile: UserProfile?, now: Date = Date()) -> String {
        let hour = Calendar.current.component(.hour, from: now)
        let prefix: String
        switch hour {
        case 5..<12: prefix = "Good morning"
        case 12..<17: prefix = "Good afternoon"
        case 17..<22: prefix = "Good evening"
        default: prefix = "Quiet night"
        }

        let name = profile?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if name.isEmpty {
            return prefix
        }
        return "\(prefix), \(name)"
    }

    func recommendations(
        profile: UserProfile?,
        snapshot: QuestionnaireSnapshot?,
        records: [SessionRecord],
        now: Date = Date()
    ) -> [RecommendedPractice] {
        guard let profile else {
            let fallbackContext = RecommendationContext(ageGroup: .adult, referenceDate: now)
            return engine.recommendPractices(for: fallbackContext)
        }
        let context = RecommendationContext(
            profile: profile,
            snapshot: snapshot,
            sessionRecords: records,
            referenceDate: now
        )
        return engine.recommendPractices(for: context)
    }

    func nextUpcomingRoutine(from routines: [ScheduledRoutine], now: Date = Date()) -> ScheduledRoutine? {
        let todayKey = now.dayKey
        let activePendingToday = routines.filter { routine in
            routine.isScheduled(on: now) && !routine.attendedDateKeys.contains(todayKey)
        }
        return activePendingToday.first ?? routines.first(where: \.isActive)
    }

    func insightsSummary(
        from records: [SessionRecord],
        ageGroup: AgeGroup
    ) -> WellnessInsightsSummary {
        let completed = records.filter(\.completed)
        let totalMinutes = completed.reduce(0) { $0 + max(1, $1.actualDurationSeconds / 60) }

        let counts = Dictionary(grouping: completed, by: \.practiceName).mapValues(\.count)
        let favorite = counts.max(by: { $0.value < $1.value })?.key

        let deltas = completed.compactMap { record -> Int? in
            guard let pre = record.preMood, let post = record.postMood else { return nil }
            return post.valenceScore - pre.valenceScore
        }

        let shiftText: String?
        if !deltas.isEmpty {
            let improvedCount = deltas.filter { $0 > 0 }.count
            let pct = Int((Double(improvedCount) / Double(deltas.count)) * 100)
            shiftText = ageGroup == .child
                ? "You felt calmer or brighter after \(pct)% of check-ins."
                : "Felt calmer or steadier after \(pct)% of tracked check-ins."
        } else {
            shiftText = nil
        }

        return WellnessInsightsSummary(
            completedSessionsCount: completed.count,
            totalMindfulMinutes: totalMinutes,
            favoritePracticeName: favorite,
            positiveShiftRateText: shiftText,
            engineModeLabel: mlAdapter.modelDescription
        )
    }

    func fetchCurrentWeek(from referenceDate: Date) -> [Date] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: referenceDate)
        let dayOfWeek = calendar.component(.weekday, from: today)
        guard let sunday = calendar.date(byAdding: .day, value: 1 - dayOfWeek, to: today) else { return [] }
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: sunday) }
    }

    func getStatusForDate(_ date: Date, routines: [ScheduledRoutine], now: Date) -> SessionStatus? {
        let statuses = routines.compactMap { $0.status(for: date, now: now) }
        if statuses.contains(.skipped) { return .skipped }
        if !statuses.isEmpty && statuses.allSatisfy({ $0 == .attended }) { return .attended }
        if !statuses.isEmpty { return .scheduled }
        return nil
    }

    func calculateAuraPercentage(
        routines: [ScheduledRoutine],
        referenceDate: Date,
        includingRoutineID: UUID? = nil
    ) -> Double {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: referenceDate)
        let weekDates = fetchCurrentWeek(from: referenceDate)

        var totalScheduledCount = 0
        var totalAttendedCount = 0

        for date in weekDates {
            let isToday = calendar.isDate(date, inSameDayAs: today)
            let key = date.dayKey
            for routine in routines {
                if routine.status(for: date, now: referenceDate) != nil {
                    totalScheduledCount += 1
                    let wasAttended = routine.attendedDateKeys.contains(key)
                    let isTargetMatch = (includingRoutineID != nil && isToday && routine.id == includingRoutineID)
                    if wasAttended || isTargetMatch {
                        totalAttendedCount += 1
                    }
                }
            }
        }

        guard totalScheduledCount > 0 else { return 0 }
        return Double(totalAttendedCount) / Double(totalScheduledCount)
    }

    func auraMotivation(for pct: Double, ageGroup: AgeGroup) -> String {
        if ageGroup == .child {
            if pct >= 1.0 { return "Super Nature Star! Your green aura is glowing bright! ✨" }
            if pct >= 0.6 { return "Growing Strong! Keep taking peaceful breaths. 🌱" }
            if pct >= 0.2 { return "Nice Start! Every quiet breath helps you shine. 🌿" }
            return "Ready for a gentle breath adventure? 🌬️"
        }

        if pct >= 1.0 { return "Transcendent Harmony: You are steady and grounded. ✨" }
        if pct >= 0.8 { return "Luminous Spirit: Your consistency is shining bright. 🌟" }
        if pct >= 0.6 { return "Flowing Vitality: Your daily rhythm is taking root. 🌊" }
        if pct >= 0.4 { return "Deepening Roots: You're building a calm foundation. 🪵" }
        if pct >= 0.2 { return "Gentle Awakening: Small mindful steps add up. 🌱" }
        return "Your journey begins with a single breath. 🌬️"
    }
}
