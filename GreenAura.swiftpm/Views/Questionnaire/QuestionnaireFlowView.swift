import SwiftData
import SwiftUI

@MainActor
struct QuestionnaireFlowView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(NotificationManager.self) private var notificationManager

    @Query(sort: \ScheduledRoutine.scheduledDate) private var existingRoutines: [ScheduledRoutine]
    @Query(sort: \SessionRecord.startedAt, order: .reverse) private var sessionRecords: [SessionRecord]

    let profile: UserProfile
    let existingSnapshot: QuestionnaireSnapshot?
    var isPresentedAsSheet: Bool = false

    @State private var viewModel: QuestionnaireViewModel
    @State private var dashboardHelper = DashboardViewModel()

    init(
        profile: UserProfile,
        existingSnapshot: QuestionnaireSnapshot? = nil,
        isPresentedAsSheet: Bool = false
    ) {
        self.profile = profile
        self.existingSnapshot = existingSnapshot
        self.isPresentedAsSheet = isPresentedAsSheet
        _viewModel = State(
            initialValue: QuestionnaireViewModel(
                ageGroup: profile.ageGroup,
                existingSnapshot: existingSnapshot
            )
        )
    }

    private var disableMotion: Bool {
        systemReduceMotion || profile.reduceMotionEnabled
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top bar with Back, Progress, and Skip
            VStack(spacing: 12) {
                HStack {
                    if viewModel.currentStepIndex > 0 {
                        Button {
                            performTransition {
                                viewModel.goBack(modelContext: modelContext)
                            }
                        } label: {
                            Image(systemName: "chevron.left")
                                .padding(10)
                                .background(AuraTheme.subtleSurface)
                                .clipShape(Circle())
                        }
                        .foregroundStyle(.primary)
                        .accessibilityLabel("Previous question")
                    } else if isPresentedAsSheet {
                        Button("Cancel") { dismiss() }
                            .foregroundStyle(.secondary)
                    } else {
                        Spacer().frame(width: 36, height: 36)
                    }

                    Spacer()

                    Text("Step \(viewModel.currentStepIndex + 1) of \(viewModel.activeSteps.count)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Spacer()

                    if viewModel.currentStep.isOptional {
                        Button("Skip") {
                            performTransition {
                                viewModel.skipOptionalStep(modelContext: modelContext)
                            }
                        }
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AuraTheme.primaryGreen)
                    } else {
                        Spacer().frame(width: 36, height: 36)
                    }
                }

                ProgressView(value: viewModel.progressFraction)
                    .tint(AuraTheme.primaryGreen)
                    .accessibilityLabel("Questionnaire progress \(Int(viewModel.progressFraction * 100)) percent")
            }
            .padding(.horizontal, 24)
            .padding(.top, 14)
            .padding(.bottom, 10)
            .auraAdaptiveContainer(maxWidth: 680)

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    switch viewModel.currentStep {
                    case .focusGoals:
                        FocusGoalsStepView(viewModel: viewModel)
                    case .lifestyleBranch:
                        LifestyleBranchStepView(viewModel: viewModel)
                    case .timeAndSchedule:
                        TimeAndScheduleStepView(viewModel: viewModel)
                    case .adultChallengeWindow:
                        AdultChallengeWindowStepView(viewModel: viewModel)
                    case .activitiesAndExperience:
                        ActivitiesAndExperienceStepView(viewModel: viewModel)
                    case .currentFeeling:
                        CurrentFeelingStepView(viewModel: viewModel)
                    case .planPreview:
                        PlanPreviewStepView(viewModel: viewModel)
                    }

                    if let message = viewModel.validationMessage {
                        Text(message)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.red)
                    }
                }
                .padding(24)
                .auraAdaptiveContainer(maxWidth: 680)
            }

            // Primary Bottom CTA
            Button {
                if viewModel.currentStep == .planPreview {
                    _ = viewModel.completeQuestionnaire(
                        profile: profile,
                        modelContext: modelContext
                    )
                    dashboardHelper.generateAndSaveWeeklyPlan(
                        profile: profile,
                        snapshot: viewModel.savedSnapshot ?? existingSnapshot,
                        existingRoutines: existingRoutines,
                        records: sessionRecords,
                        modelContext: modelContext,
                        notificationManager: notificationManager
                    )
                    if isPresentedAsSheet {
                        dismiss()
                    }
                } else {
                    performTransition {
                        viewModel.goNext(modelContext: modelContext)
                    }
                }
            } label: {
                Text(viewModel.currentStep == .planPreview ? "Continue to GreenAura" : "Continue")
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(AuraTheme.deepCTA)
                    .clipShape(RoundedRectangle(cornerRadius: AuraTheme.buttonCornerRadius))
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
            .auraAdaptiveContainer(maxWidth: 680)
        }
        .background(AuraTheme.background.ignoresSafeArea())
    }

    private func performTransition(_ updates: () -> Void) {
        if disableMotion {
            updates()
        } else {
            withAnimation(.easeInOut(duration: 0.2)) {
                updates()
            }
        }
    }
}
