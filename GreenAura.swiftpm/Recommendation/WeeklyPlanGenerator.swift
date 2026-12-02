import Foundation

struct WeeklyPlanGenerator: Sendable {
    func generatePlan(
        from rankedPractices: [RecommendedPractice],
        context: RecommendationContext
    ) -> [PlanDraft] {
        guard let primary = rankedPractices.first else { return [] }
        let secondary = rankedPractices.dropFirst().first ?? primary

        let hour = context.preferredTime.defaultHour
        let duration = AgeSafetyPolicy.defaultDuration(
            for: context.ageGroup,
            availableMinutes: context.availableMinutes
        )

        switch (context.ageGroup, context.experience) {
        case (.child, _), (_, .brandNew), (_, .triedFewTimes):
            // 3 gentle anchor days + 1 weekend nature pause to build habit without pressure.
            return [
                PlanDraft(
                    title: "\(primary.practice.name) Anchor",
                    practice: primary.practice,
                    weekdays: [2, 4, 6], // Mon, Wed, Fri
                    hour: hour,
                    minute: 0,
                    durationMinutes: duration,
                    reasonSummary: primary.explanationSummary
                ),
                PlanDraft(
                    title: "Weekend \(secondary.practice.name)",
                    practice: secondary.practice,
                    weekdays: [1], // Sunday
                    hour: min(19, max(9, hour)),
                    minute: 30,
                    durationMinutes: duration,
                    reasonSummary: secondary.explanationSummary
                )
            ]

        case (_, .occasional):
            return [
                PlanDraft(
                    title: "Weekday \(primary.practice.name)",
                    practice: primary.practice,
                    weekdays: [2, 3, 5, 6], // Mon, Tue, Thu, Fri
                    hour: hour,
                    minute: 0,
                    durationMinutes: duration,
                    reasonSummary: primary.explanationSummary
                ),
                PlanDraft(
                    title: "\(secondary.practice.name) Reset",
                    practice: secondary.practice,
                    weekdays: [4, 7], // Wed, Sat
                    hour: hour,
                    minute: 0,
                    durationMinutes: duration,
                    reasonSummary: secondary.explanationSummary
                )
            ]

        case (_, .regular):
            return [
                PlanDraft(
                    title: "Core \(primary.practice.name)",
                    practice: primary.practice,
                    weekdays: [2, 3, 4, 5, 6], // Mon-Fri
                    hour: hour,
                    minute: 0,
                    durationMinutes: duration,
                    reasonSummary: primary.explanationSummary
                ),
                PlanDraft(
                    title: "Weekend \(secondary.practice.name)",
                    practice: secondary.practice,
                    weekdays: [1, 7], // Sun, Sat
                    hour: min(20, max(9, hour)),
                    minute: 0,
                    durationMinutes: min(20, duration + 2),
                    reasonSummary: secondary.explanationSummary
                )
            ]
        }
    }
}
