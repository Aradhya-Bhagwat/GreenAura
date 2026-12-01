import SwiftUI

@MainActor
struct RoutineAndTimeStepView: View {
    @Bindable var viewModel: QuestionnaireViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            stepHeader(
                title: viewModel.ageGroup == .child
                    ? "When is your favorite time to pause?"
                    : "Shape GreenAura around your day",
                subtitle: "Pick your daily rhythm, comfortable duration, and preferred time."
            )

            // Lifestyle Branch
            VStack(alignment: .leading, spacing: 10) {
                Text("Daily Rhythm")
                    .font(.subheadline.weight(.semibold))
                ForEach(LifestyleProfile.options(for: viewModel.ageGroup)) { option in
                    SelectableRowCard(
                        title: option.title,
                        isSelected: viewModel.lifestyle == option
                    ) {
                        viewModel.lifestyle = option
                    }
                }
            }

            // Available Time
            VStack(alignment: .leading, spacing: 10) {
                Text("Available Time Per Session")
                    .font(.subheadline.weight(.semibold))

                HStack(spacing: 10) {
                    ForEach(viewModel.timeOptions, id: \.self) { mins in
                        let isSelected = viewModel.availableMinutes == mins
                        Button {
                            viewModel.availableMinutes = mins
                        } label: {
                            Text("\(mins)m")
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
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

            // Time of Day
            VStack(alignment: .leading, spacing: 10) {
                Text("Preferred Time of Day")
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
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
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
struct GoalsStepView: View {
    @Bindable var viewModel: QuestionnaireViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            stepHeader(
                title: viewModel.ageGroup == .child
                    ? "What would you like to explore?"
                    : "What brings you here?",
                subtitle: "Choose one or more intentions so we can match practices to you."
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
                title: "Experience & Favorite Styles",
                subtitle: "Optional: tell us your familiarity and which activities sound inviting."
            )

            VStack(alignment: .leading, spacing: 10) {
                Text("Mindfulness Experience")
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

            VStack(alignment: .leading, spacing: 10) {
                Text("Activities You Might Enjoy (Optional)")
                    .font(.subheadline.weight(.semibold))

                ForEach(viewModel.availableActivities) { activity in
                    let isSelected = viewModel.selectedActivities.contains(activity)
                    Button {
                        viewModel.toggleActivity(activity)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: activity.systemImage)
                                .foregroundStyle(isSelected ? .white : AuraTheme.primaryGreen)
                            Text(activity.title)
                                .font(.subheadline)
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
        }
    }
}

@MainActor
struct CurrentFeelingStepView: View {
    @Bindable var viewModel: QuestionnaireViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            stepHeader(
                title: viewModel.ageGroup == .child
                    ? "How does your body feel right now?"
                    : "How are you feeling today?",
                subtitle: "A gentle, optional snapshot to pick the best starting session. You can skip this anytime."
            )

            VStack(spacing: 12) {
                ForEach(MoodState.allCases) { mood in
                    let isSelected = viewModel.currentMood == mood
                    Button {
                        viewModel.currentMood = isSelected ? nil : mood
                    } label: {
                        HStack(spacing: 14) {
                            Text(mood.emoji)
                                .font(.title2)
                            Text(mood.title)
                                .font(.headline)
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
struct PlanPreviewStepView: View {
    @Bindable var viewModel: QuestionnaireViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            stepHeader(
                title: "Your Personalized Blend",
                subtitle: "Here is a gentle routine crafted on-device around your answers, with clear reasons why."
            )

            if let top = viewModel.generatedRecommendations.first {
                VStack(alignment: .leading, spacing: 10) {
                    Label("Top Recommended Practice", systemImage: "sparkles")
                        .font(.caption.bold())
                        .foregroundStyle(AuraTheme.primaryGreen)

                    Text(top.practice.name)
                        .font(.title3.bold())

                    Text(top.explanationSummary)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AuraTheme.subtleSurface)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("Proposed Weekly Rhythm")
                    .font(.headline)

                ForEach(viewModel.generatedPlan) { draft in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(draft.title)
                                .font(.subheadline.bold())
                            Spacer()
                            Text("\(draft.durationMinutes) min")
                                .font(.caption.bold())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(AuraTheme.primaryGreen.opacity(0.14))
                                .foregroundStyle(AuraTheme.primaryGreen)
                                .clipShape(Capsule())
                        }
                        Text("\(draft.practice.name) • \(weekdaySummary(draft.weekdays))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(draft.reasonSummary)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                    .background(AuraTheme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(AuraTheme.borderSubtle, lineWidth: 1))
                }
            }
        }
    }

    private func weekdaySummary(_ weekdays: [Int]) -> String {
        let names = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        return weekdays.filter { (1...7).contains($0) }.sorted().map { names[$0 - 1] }.joined(separator: ", ")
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
