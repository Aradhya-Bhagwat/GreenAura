import SwiftData
import SwiftUI

/// Single fullScreenCover coordinator managing Prepare -> Active -> Complete without nested cover stacking.
@MainActor
struct SessionCoordinatorView: View {
    enum Stage {
        case prepare
        case devicePrep(practice: Practice, durationMinutes: Int, beforeImage: UIImage?, preMood: MoodState?, soundscapeEnabled: Bool)
        case active(practice: Practice, durationMinutes: Int, beforeImage: UIImage?, preMood: MoodState?, soundscapeEnabled: Bool)
        case summary(practice: Practice, durationMinutes: Int, actualSeconds: Int, startedAt: Date, beforeImage: UIImage?, preMood: MoodState?)
    }

    @Environment(\.dismiss) private var dismiss
    @Query private var profiles: [UserProfile]
    @Query private var routines: [ScheduledRoutine]
    @Query private var sessionRecords: [SessionRecord]

    let initialPractice: Practice?
    let routine: ScheduledRoutine?
    var origin: SessionLaunchOrigin = .explorePractice
    var startPercentage: Double? = nil
    var endPercentage: Double? = nil

    @State private var stage: Stage = .prepare
    @State private var progressCalculator = DashboardViewModel()

    private var profile: UserProfile? { profiles.first }

    private var resolvedStartPercentage: Double {
        if let startPercentage { return startPercentage }
        return progressCalculator.calculateAuraPercentage(
            routines: routines,
            records: sessionRecords,
            referenceDate: Date()
        )
    }

    private func resolvedEndPercentage(for practice: Practice) -> Double {
        if origin == .quickWellness {
            return resolvedStartPercentage
        }
        if let endPercentage, endPercentage > resolvedStartPercentage {
            return endPercentage
        }
        let targetRoutine = resolvedRoutine(for: practice)
        return progressCalculator.calculateAuraPercentage(
            routines: routines,
            records: sessionRecords,
            referenceDate: Date(),
            includingRoutineID: targetRoutine?.id,
            includingUnlinkedPracticeID: practice.id
        )
    }

    private func resolvedRoutine(for practice: Practice) -> ScheduledRoutine? {
        if origin == .quickWellness {
            return nil
        }
        if let routine { return routine }
        return progressCalculator.matchingPendingTodayRoutine(
            forPracticeID: practice.id,
            routines: routines,
            now: Date()
        )
    }

    private var auraTotalSteps: Int {
        progressCalculator.auraTotalSteps(routines: routines, referenceDate: Date())
    }

    var body: some View {
        Group {
            switch stage {
            case .prepare:
                SessionOnboardView(
                    initialPractice: initialPractice,
                    routine: routine,
                    onCancel: { dismiss() },
                    onStart: { practice, durationMinutes, beforeImage, preMood, soundscapeEnabled in
                        withAnimation(.easeInOut(duration: 0.25)) {
                            stage = .devicePrep(
                                practice: practice,
                                durationMinutes: durationMinutes,
                                beforeImage: beforeImage,
                                preMood: preMood,
                                soundscapeEnabled: soundscapeEnabled
                            )
                        }
                    }
                )

            case let .devicePrep(practice, durationMinutes, beforeImage, preMood, soundscapeEnabled):
                SessionDevicePrepView(
                    practice: practice,
                    ageGroup: profile?.ageGroup ?? .adult,
                    durationMinutes: durationMinutes,
                    onBack: {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            stage = .prepare
                        }
                    },
                    onBegin: {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            stage = .active(
                                practice: practice,
                                durationMinutes: durationMinutes,
                                beforeImage: beforeImage,
                                preMood: preMood,
                                soundscapeEnabled: soundscapeEnabled
                            )
                        }
                    }
                )

            case let .active(practice, durationMinutes, beforeImage, preMood, soundscapeEnabled):
                SessionStartView(
                    practice: practice,
                    ageGroup: profile?.ageGroup ?? .adult,
                    durationMinutes: durationMinutes,
                    soundscapeEnabled: soundscapeEnabled,
                    initialShowGuidance: profile?.audioGuidanceEnabled ?? true,
                    reduceMotionPreference: profile?.reduceMotionEnabled ?? false,
                    onCancelSession: {
                        dismiss()
                    },
                    onCompleteSession: { startedAt, actualSeconds in
                        withAnimation(.easeInOut(duration: 0.25)) {
                            stage = .summary(
                                practice: practice,
                                durationMinutes: durationMinutes,
                                actualSeconds: actualSeconds,
                                startedAt: startedAt,
                                beforeImage: beforeImage,
                                preMood: preMood
                            )
                        }
                    }
                )

            case let .summary(practice, durationMinutes, actualSeconds, startedAt, beforeImage, preMood):
                SessionEndView(
                    practice: practice,
                    routine: resolvedRoutine(for: practice),
                    beforeImage: beforeImage,
                    preMood: preMood,
                    gender: profile?.gender ?? .preferNotToSay,
                    startedAt: startedAt,
                    plannedDurationSeconds: max(1, durationMinutes * 60),
                    actualDurationSeconds: actualSeconds,
                    startPercentage: resolvedStartPercentage,
                    endPercentage: resolvedEndPercentage(for: practice),
                    weeklyTotalSteps: auraTotalSteps,
                    isExtraQuickActivity: origin == .quickWellness,
                    onFinish: {
                        dismiss()
                    }
                )
            }
        }
    }
}
