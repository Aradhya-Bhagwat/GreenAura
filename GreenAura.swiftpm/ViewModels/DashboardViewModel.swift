import Foundation
import Observation
import SwiftData

struct WeeklyProgressSummary: Sendable, Equatable {
    let scheduledCount: Int
    let attendedScheduledCount: Int
    let totalCompletedThisWeek: Int
    let totalMinutesThisWeek: Int
    let resonanceFraction: Double?
}

struct QuickWellnessAction: Identifiable, Sendable {
    enum Kind: Sendable {
        case quickBreath
        case practice(Practice)
    }

    let id: String
    let title: String
    let subtitle: String
    let systemImage: String
    let kind: Kind
}

struct WellnessInsightsSummary: Sendable {
    let completedSessionsCount: Int
    let totalMindfulMinutes: Int
    let weeklySessionsCount: Int
    let weeklyMinutes: Int
    let preferredCategoriesText: String?
    let favoritePracticeName: String?
    let activeDaysThisWeek: Int
    let consistencyText: String
    let positiveShiftRateText: String?
}

@Observable
@MainActor
final class DashboardViewModel {
    private let provider: MLRecommendationProvider

    init(provider: MLRecommendationProvider = MLRecommendationProvider()) {
        self.provider = provider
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
        return name.isEmpty ? prefix : "\(prefix), \(name)"
    }

    func supportiveSubtitle(for ageGroup: AgeGroup, now: Date = Date()) -> String {
        let hour = Calendar.current.component(.hour, from: now)
        switch (ageGroup, hour) {
        case (.child, 5..<12): return "Ready for a gentle morning nature breath?"
        case (.child, 12..<18): return "Take a peaceful little pause whenever you like."
        case (.child, _): return "Time to wind down gently before rest."
        case (_, 5..<12): return "Start gently—even two mindful minutes set the tone."
        case (_, 12..<17): return "A brief pause can refresh your focus mid-day."
        case (_, 17..<22): return "Let the busyness of the day settle at your own pace."
        default: return "Quiet moments are always here when you need them."
        }
    }

    func recommendations(
        profile: UserProfile?,
        snapshot: QuestionnaireSnapshot?,
        records: [SessionRecord],
        now: Date = Date()
    ) -> [RecommendedPractice] {
        guard let profile else {
            let fallbackContext = RecommendationContext(ageGroup: .adult, referenceDate: now)
            return provider.recommendPractices(for: fallbackContext)
        }
        let context = RecommendationContext(
            profile: profile,
            snapshot: snapshot,
            sessionRecords: records,
            referenceDate: now
        )
        return provider.recommendPractices(for: context)
    }

    func generateAndSaveWeeklyPlan(
        profile: UserProfile,
        snapshot: QuestionnaireSnapshot?,
        existingRoutines: [ScheduledRoutine],
        records: [SessionRecord],
        modelContext: ModelContext,
        notificationManager: NotificationManager
    ) {
        let context = RecommendationContext(
            profile: profile,
            snapshot: snapshot,
            sessionRecords: records
        )
        let drafts = provider.buildWeeklyPlan(for: context)
        guard !drafts.isEmpty else { return }

        for routine in existingRoutines {
            notificationManager.cancelNotifications(for: routine.id)
            modelContext.delete(routine)
        }

        let calendar = Calendar.current
        for draft in drafts {
            let scheduledDate = calendar.date(
                bySettingHour: draft.hour,
                minute: draft.minute,
                second: 0,
                of: Date()
            ) ?? Date()

            let routine = ScheduledRoutine(
                title: draft.title,
                practiceId: draft.practice.id,
                scheduleType: .repetitive,
                scheduledDate: scheduledDate,
                repeatWeekdays: draft.weekdays,
                durationMinutes: draft.durationMinutes,
                isActive: true,
                recommendationReason: draft.reasonSummary
            )
            modelContext.insert(routine)

            if profile.notificationsEnabled && profile.gentleRemindersEnabled {
                notificationManager.scheduleNotifications(for: routine)
            }
        }

        try? modelContext.save()
    }

    func quickActivities(for ageGroup: AgeGroup) -> [QuickWellnessAction] {
        var actions: [QuickWellnessAction] = [
            QuickWellnessAction(
                id: "quick-breath",
                title: "Quick Breath",
                subtitle: "1-min calm reset",
                systemImage: "wind",
                kind: .quickBreath
            )
        ]

        let eligible = AgeSafetyPolicy.eligiblePractices(for: ageGroup)
        let quickDescriptions: [Int: (title: String, subtitle: String, icon: String)] = [
            1: ("Guided Calm", "Heartfulness", "heart.circle.fill"),
            6: ("Kind Memory", "Mindfulness", "sparkles"),
            2: ("Nature Pause", "Bio-Dialogue", "leaf.circle.fill"),
            3: ("Sound Relax", "Brahmari", "waveform.circle.fill"),
            5: ("Mindful Break", "Anulom Vilom", "lungs.fill"),
            4: ("Energy Breath", "Kapalbhati", "sun.max.fill")
        ]

        let orderedEligible = [1, 6, 2, 3, 5, 4].compactMap { id in
            eligible.first(where: { $0.id == id })
        }

        for practice in orderedEligible {
            if let meta = quickDescriptions[practice.id] {
                actions.append(
                    QuickWellnessAction(
                        id: "practice-\(practice.id)",
                        title: meta.title,
                        subtitle: meta.subtitle,
                        systemImage: meta.icon,
                        kind: .practice(practice)
                    )
                )
            }
        }
        return actions
    }

    func nextUpcomingRoutine(from routines: [ScheduledRoutine], now: Date = Date()) -> ScheduledRoutine? {
        if let pendingToday = routines.first(where: { $0.canStart(on: now) }) {
            return pendingToday
        }

        let upcomingSorted = routines
            .compactMap { routine -> (routine: ScheduledRoutine, nextDate: Date)? in
                guard let nextDate = routine.nextScheduledDate(from: now) else { return nil }
                return (routine, nextDate)
            }
            .sorted { $0.nextDate < $1.nextDate }

        return upcomingSorted.first?.routine ?? routines.first(where: \.isActive)
    }

    func weeklyProgressSummary(
        routines: [ScheduledRoutine],
        records: [SessionRecord],
        referenceDate: Date = Date()
    ) -> WeeklyProgressSummary {
        let weekDates = fetchCurrentWeek(from: referenceDate)
        let weekKeys = Set(weekDates.map(\.dayKey))

        var scheduledCount = 0
        var attendedScheduledCount = 0

        for date in weekDates {
            let key = date.dayKey
            for routine in routines {
                if routine.status(for: date, now: referenceDate) != nil {
                    scheduledCount += 1
                    if routine.attendedDateKeys.contains(key) {
                        attendedScheduledCount += 1
                    }
                }
            }
        }

        let completedThisWeek = records.filter { record in
            record.completed && !record.isExtraActivity && weekKeys.contains(record.startedAt.dayKey)
        }
        let totalMinutes = completedThisWeek.reduce(0) { $0 + max(1, $1.actualDurationSeconds / 60) }

        let fraction: Double? = scheduledCount > 0
            ? min(1.0, Double(attendedScheduledCount) / Double(scheduledCount))
            : nil

        return WeeklyProgressSummary(
            scheduledCount: scheduledCount,
            attendedScheduledCount: attendedScheduledCount,
            totalCompletedThisWeek: completedThisWeek.count,
            totalMinutesThisWeek: totalMinutes,
            resonanceFraction: fraction
        )
    }

    func hasCompletedTodayRecommendationOrPlan(
        routines: [ScheduledRoutine],
        records: [SessionRecord],
        now: Date = Date()
    ) -> Bool {
        let todayKey = now.dayKey
        if routines.contains(where: { $0.isScheduled(on: now) && $0.attendedDateKeys.contains(todayKey) }) {
            return true
        }
        return records.contains { record in
            record.completed && !record.isExtraActivity && record.startedAt.dayKey == todayKey
        }
    }

    func insightsSummary(
        from records: [SessionRecord],
        ageGroup: AgeGroup,
        now: Date = Date()
    ) -> WellnessInsightsSummary {
        let completed = records.filter { $0.completed && !$0.isExtraActivity }
        let totalMinutes = completed.reduce(0) { $0 + max(1, $1.actualDurationSeconds / 60) }

        let weekKeys = Set(fetchCurrentWeek(from: now).map(\.dayKey))
        let weeklyCompleted = completed.filter { weekKeys.contains($0.startedAt.dayKey) }
        let weeklyMinutes = weeklyCompleted.reduce(0) { $0 + max(1, $1.actualDurationSeconds / 60) }
        let activeDaysThisWeek = Set(weeklyCompleted.map { $0.startedAt.dayKey }).count

        let counts = Dictionary(grouping: completed, by: \.practiceName).mapValues(\.count)
        let favorite = counts.max(by: { $0.value < $1.value })?.key

        let categoryCounts = completed.reduce(into: [String: Int]()) { acc, record in
            if let category = Practice.find(byID: record.practiceId)?.category {
                acc[category, default: 0] += 1
            }
        }
        let topCategories = categoryCounts
            .sorted { $0.value > $1.value }
            .prefix(2)
            .map(\.key)
        let preferredCategoriesText = topCategories.isEmpty ? nil : topCategories.joined(separator: " • ")

        let consistencyText: String
        if completed.isEmpty {
            consistencyText = "Complete your first session to begin tracking your weekly rhythm."
        } else if activeDaysThisWeek == 0 {
            consistencyText = "You have \(completed.count) saved \(completed.count == 1 ? "session" : "sessions")—any day is a good day to return."
        } else {
            consistencyText = "Practised on \(activeDaysThisWeek) \(activeDaysThisWeek == 1 ? "day" : "days") this week (\(weeklyCompleted.count) \(weeklyCompleted.count == 1 ? "session" : "sessions"))."
        }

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
                : "Reported feeling steadier or calmer after \(pct)% of check-ins."
        } else {
            shiftText = nil
        }

        return WellnessInsightsSummary(
            completedSessionsCount: completed.count,
            totalMindfulMinutes: totalMinutes,
            weeklySessionsCount: weeklyCompleted.count,
            weeklyMinutes: weeklyMinutes,
            preferredCategoriesText: preferredCategoriesText,
            favoritePracticeName: favorite,
            activeDaysThisWeek: activeDaysThisWeek,
            consistencyText: consistencyText,
            positiveShiftRateText: shiftText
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
        records: [SessionRecord] = [],
        referenceDate: Date,
        includingRoutineID: UUID? = nil,
        includingUnlinkedPracticeID: Int? = nil
    ) -> Double {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: referenceDate)
        let weekDates = fetchCurrentWeek(from: referenceDate)

        var totalScheduledCount = 0
        var totalAttendedCount = 0
        var matchedRoutineForPractice = false

        for date in weekDates {
            let isToday = calendar.isDate(date, inSameDayAs: today)
            let key = date.dayKey
            for routine in routines {
                if routine.status(for: date, now: referenceDate) != nil {
                    totalScheduledCount += 1
                    let wasAttended = routine.attendedDateKeys.contains(key)
                    let isDirectRoutineMatch = (includingRoutineID != nil && isToday && routine.id == includingRoutineID)
                    let isPracticeRoutineMatch = (
                        includingRoutineID == nil &&
                        includingUnlinkedPracticeID != nil &&
                        isToday &&
                        !wasAttended &&
                        !matchedRoutineForPractice &&
                        routine.practiceId == includingUnlinkedPracticeID
                    )
                    if isPracticeRoutineMatch {
                        matchedRoutineForPractice = true
                    }
                    if wasAttended || isDirectRoutineMatch || isPracticeRoutineMatch {
                        totalAttendedCount += 1
                    }
                }
            }
        }

        if totalScheduledCount > 0 {
            return min(1.0, Double(totalAttendedCount) / Double(totalScheduledCount))
        }

        // If user has no scheduled routines yet, reflect actual unscheduled core weekly activity honestly (up to 5/week).
        let weekKeys = Set(weekDates.map(\.dayKey))
        var completedThisWeek = records.filter { $0.completed && !$0.isExtraActivity && weekKeys.contains($0.startedAt.dayKey) }.count
        if includingRoutineID != nil || includingUnlinkedPracticeID != nil {
            completedThisWeek += 1
        }
        guard completedThisWeek > 0 else { return 0 }
        return min(1.0, Double(completedThisWeek) / 5.0)
    }

    /// Returns the matching pending scheduled routine for today if the user launched a practice from outside the Weekly Plan list.
    func matchingPendingTodayRoutine(
        forPracticeID practiceID: Int?,
        routines: [ScheduledRoutine],
        now: Date = Date()
    ) -> ScheduledRoutine? {
        guard let practiceID else { return nil }
        let todayKey = now.dayKey
        return routines.first { routine in
            routine.practiceId == practiceID &&
            routine.status(for: now, now: now) != nil &&
            !routine.attendedDateKeys.contains(todayKey)
        }
    }

    /// Denominator used for the 1/N weekly aura glow calculation (scheduled weekly count, defaulting to 5 when no plan is set).
    func auraTotalSteps(routines: [ScheduledRoutine], referenceDate: Date = Date()) -> Int {
        let weekDates = fetchCurrentWeek(from: referenceDate)
        var scheduledCount = 0
        for date in weekDates {
            for routine in routines where routine.status(for: date, now: referenceDate) != nil {
                scheduledCount += 1
            }
        }
        return scheduledCount > 0 ? scheduledCount : 5
    }

    func auraMotivation(for progress: WeeklyProgressSummary, ageGroup: AgeGroup) -> String {
        if progress.totalCompletedThisWeek == 0 && progress.scheduledCount == 0 {
            return ageGroup == .child
                ? "Your green aura grows gently with every peaceful breath."
                : "Your journey begins with a single mindful breath."
        }

        let pct = progress.resonanceFraction ?? min(1.0, Double(progress.totalCompletedThisWeek) / 5.0)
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
        return "Every mindful pause nurtures your calm. 🌬️"
    }
}
