import SwiftData
import SwiftUI

/// Single fullScreenCover coordinator managing Prepare -> Active -> Complete without nested cover stacking.
@MainActor
struct SessionCoordinatorView: View {
    enum Stage {
        case prepare
        case active(practice: Practice, durationMinutes: Int, beforeImage: UIImage?, preMood: MoodState?, soundscapeEnabled: Bool)
        case summary(practice: Practice, durationMinutes: Int, actualSeconds: Int, startedAt: Date, beforeImage: UIImage?, preMood: MoodState?)
    }

    @Environment(\.dismiss) private var dismiss
    @Query private var profiles: [UserProfile]

    let initialPractice: Practice?
    let routine: ScheduledRoutine?
    let startPercentage: Double
    let endPercentage: Double

    @State private var stage: Stage = .prepare

    private var profile: UserProfile? { profiles.first }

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
                    routine: routine,
                    beforeImage: beforeImage,
                    preMood: preMood,
                    gender: profile?.gender ?? .preferNotToSay,
                    startedAt: startedAt,
                    plannedDurationSeconds: max(1, durationMinutes * 60),
                    actualDurationSeconds: actualSeconds,
                    startPercentage: startPercentage,
                    endPercentage: endPercentage,
                    onFinish: {
                        dismiss()
                    }
                )
            }
        }
    }
}
