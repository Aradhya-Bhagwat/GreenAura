import Foundation

struct WeeklyPlanGenerator: Sendable {
    func generatePlan(
        from rankedPractices: [RecommendedPractice],
        context: RecommendationContext
    ) -> [PlanDraft] {
        guard let primary = rankedPractices.first else { return [] }

        // Select a complementary secondary practice (prefer distinct activity type) and tertiary variety practice.
        let secondary = rankedPractices.dropFirst().first(where: {
            $0.practice.activityType != primary.practice.activityType && $0.practice.id != primary.practice.id
        }) ?? rankedPractices.dropFirst().first ?? primary

        let primaryDuration = AgeSafetyPolicy.defaultDuration(
            for: context.ageGroup,
            availableMinutes: context.availableMinutes
        )
        let secondaryDuration = AgeSafetyPolicy.defaultDuration(
            for: context.ageGroup,
            availableMinutes: secondary.practice.id == 4 ? min(context.availableMinutes, 5) : context.availableMinutes
        )

        let primarySlot = optimalSlot(for: primary.practice, context: context)
        let secondarySlot = optimalSlot(for: secondary.practice, context: context, isWeekendPreferred: true)

        switch (context.ageGroup, context.experience) {
        case (.child, _), (_, .brandNew), (_, .triedFewTimes):
            // 5 balanced sessions/week across 2 complementary routines (matches the 5-step My Aura glow cleanly).
            return [
                PlanDraft(
                    title: "\(primary.practice.name) Anchor",
                    practice: primary.practice,
                    weekdays: [2, 4, 6], // Mon, Wed, Fri
                    hour: primarySlot.hour,
                    minute: primarySlot.minute,
                    durationMinutes: primaryDuration,
                    reasonSummary: primary.explanationSummary
                ),
                PlanDraft(
                    title: "\(secondary.practice.name) Balance",
                    practice: secondary.practice,
                    weekdays: [1, 7], // Sun, Sat
                    hour: secondarySlot.hour,
                    minute: secondarySlot.minute,
                    durationMinutes: secondaryDuration,
                    reasonSummary: secondary.explanationSummary
                )
            ]

        case (_, .occasional):
            // 6 balanced sessions/week across 2 complementary routines without weekday collisions.
            return [
                PlanDraft(
                    title: "Weekday \(primary.practice.name)",
                    practice: primary.practice,
                    weekdays: [2, 3, 5, 6], // Mon, Tue, Thu, Fri
                    hour: primarySlot.hour,
                    minute: primarySlot.minute,
                    durationMinutes: primaryDuration,
                    reasonSummary: primary.explanationSummary
                ),
                PlanDraft(
                    title: "\(secondary.practice.name) Reset",
                    practice: secondary.practice,
                    weekdays: [4, 7], // Wed, Sat
                    hour: secondarySlot.hour,
                    minute: secondarySlot.minute,
                    durationMinutes: secondaryDuration,
                    reasonSummary: secondary.explanationSummary
                )
            ]

        case (_, .regular):
            // 7-day structured rhythm across 2 complementary routines tailored by practice energy & time of day.
            return [
                PlanDraft(
                    title: "Core \(primary.practice.name)",
                    practice: primary.practice,
                    weekdays: [2, 3, 4, 5, 6], // Mon–Fri
                    hour: primarySlot.hour,
                    minute: primarySlot.minute,
                    durationMinutes: primaryDuration,
                    reasonSummary: primary.explanationSummary
                ),
                PlanDraft(
                    title: "Weekend \(secondary.practice.name)",
                    practice: secondary.practice,
                    weekdays: [1, 7], // Sun, Sat
                    hour: secondarySlot.hour,
                    minute: secondarySlot.minute,
                    durationMinutes: min(context.ageGroup.defaultMaxRecommendedMinutes, secondaryDuration + 2),
                    reasonSummary: secondary.explanationSummary
                )
            ]
        }
    }

    /// Ensures each pranayama is scheduled at a physiologically supportive time of day
    /// (e.g., Kapalbhati in morning/daytime, Bio-Dialogue in natural daylight, calming practices honoring evening/bedtime).
    private func optimalSlot(
        for practice: Practice,
        context: RecommendationContext,
        isWeekendPreferred: Bool = false
    ) -> (hour: Int, minute: Int) {
        var hour = context.preferredTime.defaultHour
        var minute = isWeekendPreferred ? 30 : 0

        if context.preferredTime == .flexible, let challenge = context.challengeWindow {
            switch challenge {
            case .morning: hour = 18
            case .duringWorkOrDuties: hour = 19
            case .evening: hour = 8
            case .beforeBedtime: hour = 17
            case .irregularSchedule: hour = 18
            }
        }

        switch practice.id {
        case 4: // Kapalbhati: brisk energizing breath belongs in morning/afternoon, never late bedtime.
            hour = min(16, max(7, hour))
            minute = 0
        case 2: // Bio-Dialogue (Bio-Talk): daylight hours beside plants.
            hour = min(17, max(8, hour))
        case 1, 3, 6: // Heartfulness, Brahmari, Mindfulness: great any time, softly capped for late night.
            hour = min(21, max(7, hour))
        default: // Anulom Vilom: balanced day or evening window.
            hour = min(20, max(7, hour))
        }

        return (hour, minute)
    }
}
