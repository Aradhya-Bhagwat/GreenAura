import SwiftUI

@MainActor
struct FocusGoalsStepView: View {
    @Bindable var viewModel: QuestionnaireViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            stepHeader(
                title: viewModel.ageGroup == .child
                    ? "What would you like to explore?"
                    : "What would you like to focus on?",
                subtitle: "Choose as many as feel right for you."
            )

            VStack(spacing: 10) {
                ForEach(WellnessGoal.allCases) { goal in
                    let isSelected = viewModel.selectedGoals.contains(goal)
                    Button {
                        viewModel.toggleGoal(goal)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: goal.systemImage)
                                .foregroundStyle(isSelected ? .white : AuraTheme.primaryGreen)
                                .frame(width: 28)

                            Text(goal.label(for: viewModel.ageGroup))
                                .font(.subheadline.weight(.medium))
                                .multilineTextAlignment(.leading)

                            Spacer()

                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(isSelected ? .white : .secondary)
                        }
                        .padding()
                        .background(isSelected ? AuraTheme.primaryGreen : AuraTheme.cardBackground)
                        .foregroundStyle(isSelected ? .white : .primary)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(isSelected ? AuraTheme.primaryGreen : AuraTheme.borderSubtle, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
    }
}

@MainActor
struct LifestyleBranchStepView: View {
    @Bindable var viewModel: QuestionnaireViewModel

    private var titleText: String {
        switch viewModel.ageGroup {
        case .child: return "What does your day usually look like?"
        case .teen: return "What does your daily routine mainly involve?"
        case .adult: return "Which lifestyle best describes your daily routine?"
        }
    }

    private var subtitleText: String {
        switch viewModel.ageGroup {
        case .child: return "This helps us pick peaceful moments that fit right into your day."
        case .teen: return "We'll adapt your breaks around your school and activity schedule."
        case .adult: return "Every routine is different—pick the one that fits most days."
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            stepHeader(title: titleText, subtitle: subtitleText)

            VStack(spacing: 10) {
                ForEach(LifestyleProfile.options(for: viewModel.ageGroup)) { option in
                    let isSelected = viewModel.lifestyle == option
                    Button {
                        viewModel.lifestyle = option
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: option.systemImage)
                                .foregroundStyle(isSelected ? .white : AuraTheme.primaryGreen)
                                .frame(width: 28)

                            Text(option.title)
                                .font(.subheadline.weight(.medium))
                                .multilineTextAlignment(.leading)

                            Spacer()

                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(isSelected ? .white : .secondary)
                        }
                        .padding(14)
                        .background(isSelected ? AuraTheme.primaryGreen : AuraTheme.cardBackground)
                        .foregroundStyle(isSelected ? .white : .primary)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(isSelected ? AuraTheme.primaryGreen : AuraTheme.borderSubtle, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
    }
}

@MainActor
struct TimeAndScheduleStepView: View {
    @Bindable var viewModel: QuestionnaireViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            stepHeader(
                title: viewModel.ageGroup == .child
                    ? "How long and when would you like to pause?"
                    : "Your Time & Rhythm",
                subtitle: "Pick a comfortable length and time of day—you can adjust anytime."
            )

            if viewModel.ageGroup != .child {
                VStack(alignment: .leading, spacing: 10) {
                    Text("How much time can you comfortably spend each day?")
                        .font(.subheadline.weight(.semibold))

                    LazyVGrid(
                        columns: [
                            GridItem(.flexible(), spacing: 8),
                            GridItem(.flexible(), spacing: 8),
                            GridItem(.flexible(), spacing: 8)
                        ],
                        spacing: 8
                    ) {
                        ForEach(viewModel.dailyTimeOptions, id: \.minutes) { option in
                            let isSelected = viewModel.availableDailyMinutes == option.minutes
                            Button {
                                viewModel.selectDailyTime(option.minutes)
                            } label: {
                                Text(option.label)
                                    .font(.subheadline.bold())
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                                    .frame(maxWidth: .infinity, minHeight: 46)
                                    .padding(.horizontal, 8)
                                    .background(isSelected ? AuraTheme.primaryGreen : AuraTheme.cardBackground)
                                    .foregroundStyle(isSelected ? .white : .primary)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(isSelected ? AuraTheme.primaryGreen : AuraTheme.borderSubtle, lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(viewModel.ageGroup == .child ? "How long would you enjoy a session?" : "Preferred session length")
                    .font(.subheadline.weight(.semibold))

                VStack(spacing: 8) {
                    ForEach(viewModel.preferredLengthOptions, id: \.minutes) { option in
                        SelectableRowCard(
                            title: option.label,
                            isSelected: viewModel.preferredSessionMinutes == option.minutes
                        ) {
                            viewModel.selectSessionLength(option.minutes)
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("When would you prefer to practise?")
                    .font(.subheadline.weight(.semibold))

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(TimeOfDayPreference.allCases) { slot in
                        let isSelected = viewModel.preferredTime == slot
                        Button {
                            viewModel.preferredTime = slot
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: slot.systemImage)
                                    .foregroundStyle(isSelected ? .white : AuraTheme.primaryGreen)
                                Text(slot.title)
                                    .font(.caption.weight(.semibold))
                                    .multilineTextAlignment(.leading)
                            }
                            .frame(maxWidth: .infinity, minHeight: 54, maxHeight: .infinity, alignment: .leading)
                            .padding(12)
                            .background(isSelected ? AuraTheme.primaryGreen : AuraTheme.cardBackground)
                            .foregroundStyle(isSelected ? .white : .primary)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(isSelected ? AuraTheme.primaryGreen : AuraTheme.borderSubtle, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

@MainActor
struct AdultChallengeWindowStepView: View {
    @Bindable var viewModel: QuestionnaireViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            stepHeader(
                title: "When is it hardest to pause?",
                subtitle: "Knowing when your schedule feels tightest helps GreenAura suggest realistic moments (optional)."
            )

            VStack(spacing: 10) {
                ForEach(ChallengeTimeWindow.allCases) { window in
                    let isSelected = viewModel.challengeWindow == window
                    SelectableRowCard(
                        title: window.title,
                        isSelected: isSelected
                    ) {
                        viewModel.challengeWindow = isSelected ? nil : window
                    }
                }
            }
        }
    }
}

@MainActor
struct ActivitiesAndExperienceStepView: View {
    @Bindable var viewModel: QuestionnaireViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            stepHeader(
                title: viewModel.ageGroup == .child
                    ? "What would you enjoy doing?"
                    : "Activities & Experience",
                subtitle: "Choose any activities that sound inviting, and how familiar you feel with mindfulness."
            )

            VStack(alignment: .leading, spacing: 10) {
                Text(viewModel.ageGroup == .child ? "Pick your favorites (Optional)" : "What kind of activities do you enjoy? (Optional)")
                    .font(.subheadline.weight(.semibold))

                ForEach(viewModel.availableActivities) { activity in
                    let isSelected = viewModel.selectedActivities.contains(activity)
                    Button {
                        viewModel.toggleActivity(activity)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: activity.systemImage)
                                .foregroundStyle(isSelected ? .white : AuraTheme.primaryGreen)
                            Text(activity.title(for: viewModel.ageGroup))
                                .font(.subheadline)
                                .multilineTextAlignment(.leading)
                            Spacer()
                            Image(systemName: isSelected ? "checkmark.square.fill" : "square")
                        }
                        .padding(14)
                        .background(isSelected ? AuraTheme.primaryGreen : AuraTheme.cardBackground)
                        .foregroundStyle(isSelected ? .white : .primary)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(isSelected ? AuraTheme.primaryGreen : AuraTheme.borderSubtle, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("How familiar are you with meditation?")
                    .font(.subheadline.weight(.semibold))

                ForEach(ExperienceLevel.allCases) { level in
                    let isSelected = viewModel.experience == level
                    Button {
                        viewModel.experience = level
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(level.title)
                                    .font(.subheadline.weight(.semibold))
                                Text(level.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(isSelected ? .white.opacity(0.85) : .secondary)
                            }
                            Spacer()
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        }
                        .padding()
                        .background(isSelected ? AuraTheme.primaryGreen : AuraTheme.cardBackground)
                        .foregroundStyle(isSelected ? .white : .primary)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(isSelected ? AuraTheme.primaryGreen : AuraTheme.borderSubtle, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

@MainActor
struct CurrentFeelingStepView: View {
    @Bindable var viewModel: QuestionnaireViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            stepHeader(
                title: viewModel.ageGroup == .child
                    ? "How are you feeling right now? (Optional)"
                    : "How would you describe your current energy or mood? (Optional)",
                subtitle: "A friendly check-in—never an assessment. Skip or choose 'Prefer not to say' anytime."
            )

            VStack(spacing: 10) {
                ForEach(MoodState.allCases) { mood in
                    let isSelected = viewModel.currentMood == mood
                    Button {
                        viewModel.currentMood = isSelected ? nil : mood
                    } label: {
                        HStack(spacing: 14) {
                            Text(mood.emoji)
                                .font(.title2)
                            Text(mood.title)
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        }
                        .padding()
                        .background(isSelected ? AuraTheme.primaryGreen : AuraTheme.cardBackground)
                        .foregroundStyle(isSelected ? .white : .primary)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(isSelected ? AuraTheme.primaryGreen : AuraTheme.borderSubtle, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    viewModel.currentMood = nil
                } label: {
                    HStack {
                        Image(systemName: "hand.raised.slash")
                            .foregroundStyle(viewModel.currentMood == nil ? .white : .secondary)
                        Text("Prefer not to say")
                            .font(.subheadline.weight(.medium))
                        Spacer()
                        Image(systemName: viewModel.currentMood == nil ? "checkmark.circle.fill" : "circle")
                    }
                    .padding()
                    .background(viewModel.currentMood == nil ? AuraTheme.primaryGreen : AuraTheme.cardBackground)
                    .foregroundStyle(viewModel.currentMood == nil ? .white : .primary)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(viewModel.currentMood == nil ? AuraTheme.primaryGreen : AuraTheme.borderSubtle, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
}

@MainActor
struct PlanPreviewStepView: View {
    @Bindable var viewModel: QuestionnaireViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            stepHeader(
                title: "Your Wellness Profile Preview",
                subtitle: viewModel.preliminaryWelcomeMessage
            )

            // Summary of saved preferences
            VStack(alignment: .leading, spacing: 14) {
                Label("Your Saved Preferences", systemImage: "leaf.fill")
                    .font(.headline)
                    .foregroundStyle(AuraTheme.primaryGreen)

                summaryRow(label: "Daily Routine", value: viewModel.lifestyle.title)
                summaryRow(label: "Preferred Length", value: "\(viewModel.preferredSessionMinutes) minutes")
                summaryRow(label: "Preferred Time", value: viewModel.preferredTime.title)
                if let challenge = viewModel.challengeWindow, viewModel.ageGroup == .adult {
                    summaryRow(label: "Tightest Window", value: challenge.title)
                }
                summaryRow(label: "Experience", value: viewModel.experience.title)

                if let mood = viewModel.currentMood {
                    summaryRow(label: "Current Energy", value: "\(mood.emoji) \(mood.title)")
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Focus Areas")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    FlowTagList(tags: viewModel.selectedGoals.map { $0.label(for: viewModel.ageGroup) })
                }

                if !viewModel.selectedActivities.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Preferred Activities")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        FlowTagList(tags: viewModel.selectedActivities.map { $0.title(for: viewModel.ageGroup) })
                    }
                }
            }
            .padding()
            .background(AuraTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(AuraTheme.borderSubtle, lineWidth: 1))

            // Preliminary Practice Preview (Explicitly non-ML)
            VStack(alignment: .leading, spacing: 12) {
                Label("Preliminary Practice Preview", systemImage: "sparkles")
                    .font(.subheadline.bold())
                    .foregroundStyle(AuraTheme.primaryGreen)

                Text("GreenAura will use these preferences to tailor your personalised routine recommendations and weekly cadence. Below is a preliminary preview based purely on your selections (no machine learning model is predicting or diagnosing).")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                ForEach(viewModel.preliminaryPracticeMatches) { practice in
                    HStack(spacing: 12) {
                        PracticeArtworkView(
                            imageName: practice.imageName,
                            width: 56,
                            height: 80,
                            cornerRadius: 10
                        )

                        VStack(alignment: .leading, spacing: 3) {
                            Text(practice.name)
                                .font(.subheadline.bold())
                            Text(practice.displayDescription(for: viewModel.ageGroup))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AuraTheme.subtleSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            .padding()
            .background(AuraTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(AuraTheme.borderSubtle, lineWidth: 1))
        }
    }

    private func summaryRow(label: String, value: String) -> some View {
        HStack(alignment: .top) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.caption.weight(.semibold))
                .multilineTextAlignment(.trailing)
        }
    }
}

private struct FlowTagList: View {
    let tags: [String]

    var body: some View {
        LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: 8),
                GridItem(.flexible(), spacing: 8)
            ],
            alignment: .leading,
            spacing: 8
        ) {
            ForEach(tags, id: \.self) { tag in
                Text(tag)
                    .font(.caption2.weight(.semibold))
                    .lineLimit(2)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, minHeight: 38, maxHeight: .infinity, alignment: .leading)
                    .background(AuraTheme.subtleSurface)
                    .foregroundStyle(AuraTheme.primaryGreen)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
    }
}

private struct SelectableRowCard: View {
    let title: String
    let isSelected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .multilineTextAlignment(.leading)
                Spacer()
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
            }
            .padding(14)
            .background(isSelected ? AuraTheme.primaryGreen : AuraTheme.cardBackground)
            .foregroundStyle(isSelected ? .white : .primary)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? AuraTheme.primaryGreen : AuraTheme.borderSubtle, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private func stepHeader(title: String, subtitle: String) -> some View {
    VStack(alignment: .leading, spacing: 6) {
        Text(title)
            .font(.title2.bold())
        Text(subtitle)
            .font(.subheadline)
            .foregroundStyle(.secondary)
    }
}
