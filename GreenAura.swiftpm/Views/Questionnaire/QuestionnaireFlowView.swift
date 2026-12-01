import SwiftData
import SwiftUI

@MainActor
struct QuestionnaireFlowView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(NotificationManager.self) private var notificationManager

    @Query(sort: \ScheduledRoutine.scheduledDate) private var existingRoutines: [ScheduledRoutine]
    @Query(sort: \SessionRecord.startedAt, order: .reverse) private var sessionRecords: [SessionRecord]

    let profile: UserProfile
    let existingSnapshot: QuestionnaireSnapshot?
    var isPresentedAsSheet: Bool = false

    @State private var viewModel: QuestionnaireViewModel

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

    var body: some View {
        VStack(spacing: 0) {
            // Top bar with Back, Progress, and Skip
            VStack(spacing: 12) {
                HStack {
                    if viewModel.currentStep != .routineAndTime {
                        Button {
                            withAnimation { viewModel.goBack() }
                        } label: {
                            Image(systemName: "chevron.left")
                                .padding(10)
                                .background(AuraTheme.subtleSurface)
                                .clipShape(Circle())
                        }
                        .foregroundStyle(.primary)
                        .accessibilityLabel("Previous step")
                    } else if isPresentedAsSheet {
                        Button("Cancel") { dismiss() }
                            .foregroundStyle(.secondary)
                    } else {
                        Spacer().frame(width: 36, height: 36)
                    }

                    Spacer()

                    Text("Step \(viewModel.currentStep.rawValue + 1) of \(QuestionnaireViewModel.Step.allCases.count)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Spacer()

                    if viewModel.currentStep.isOptional {
                        Button("Skip") {
                            withAnimation {
                                viewModel.skipOptionalStep(sessionRecords: sessionRecords)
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
            }
            .padding(.horizontal, 24)
            .padding(.top, 14)
            .padding(.bottom, 10)

            ScrollView {
                Group {
                    switch viewModel.currentStep {
                    case .routineAndTime:
                        RoutineAndTimeStepView(viewModel: viewModel)
                    case .goals:
                        GoalsStepView(viewModel: viewModel)
                    case .activitiesAndExperience:
                        ActivitiesAndExperienceStepView(viewModel: viewModel)
                    case .currentFeeling:
                        CurrentFeelingStepView(viewModel: viewModel)
                    case .planPreview:
                        PlanPreviewStepView(viewModel: viewModel)
                    }
                }
                .padding(24)
            }

            // Primary Bottom CTA
            Button {
                if viewModel.currentStep == .planPreview {
                    viewModel.saveQuestionnaireAndApplyPlan(
                        profile: profile,
                        existingRoutines: existingRoutines,
                        modelContext: modelContext,
                        notificationManager: notificationManager
                    )
                    if isPresentedAsSheet {
                        dismiss()
                    }
                } else {
                    withAnimation {
                        viewModel.goNext(sessionRecords: sessionRecords)
                    }
                }
            } label: {
                Text(viewModel.currentStep == .planPreview ? "Save My Plan" : "Continue")
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(AuraTheme.deepCTA)
                    .clipShape(RoundedRectangle(cornerRadius: AuraTheme.buttonCornerRadius))
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
        .background(AuraTheme.background.ignoresSafeArea())
    }
}
