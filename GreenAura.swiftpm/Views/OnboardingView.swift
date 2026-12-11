import SwiftData
import SwiftUI

@MainActor
struct OnboardingView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(NotificationManager.self) private var notificationManager

    let profile: UserProfile
    @State private var viewModel = OnboardingViewModel()
    @State private var isSaving = false
    @State private var didLoadProfile = false

    var body: some View {
        VStack(spacing: 0) {
            if viewModel.currentStep != .welcomeSlides {
                stepProgressHeader
            }

            switch viewModel.currentStep {
            case .welcomeSlides:
                welcomeSlidesStep

            case .ageSelection:
                ageSelectionStep

            case .ageIntroduction:
                AgeIntroductionView(
                    ageGroup: viewModel.selectedAgeGroup,
                    onBack: { withAnimation { viewModel.currentStep = .ageSelection } },
                    onContinue: { withAnimation { viewModel.currentStep = .privacyConsent } }
                )

            case .privacyConsent:
                PrivacyConsentView(
                    profile: profile,
                    viewModel: viewModel,
                    onBack: { withAnimation { viewModel.currentStep = .ageIntroduction } },
                    onContinue: { withAnimation { viewModel.currentStep = .accessibilityPreferences } }
                )

            case .accessibilityPreferences:
                AccessibilityPreferencesView(
                    viewModel: viewModel,
                    isSaving: isSaving,
                    onBack: { withAnimation { viewModel.currentStep = .privacyConsent } },
                    onComplete: finishOnboarding
                )
            }
        }
        .background(AuraTheme.background.ignoresSafeArea())
        .onAppear {
            guard !didLoadProfile else { return }
            viewModel.load(from: profile)
            didLoadProfile = true
        }
    }

    private var stepProgressHeader: some View {
        let total = OnboardingViewModel.Step.allCases.count - 1
        let current = max(1, viewModel.currentStep.rawValue)
        return VStack(spacing: 6) {
            ProgressView(value: Double(current), total: Double(total))
                .tint(AuraTheme.primaryGreen)
            Text("Setup \(current) of \(total)")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .auraAdaptiveContainer(maxWidth: 640)
    }

    private var welcomeSlidesStep: some View {
        VStack {
            HStack {
                Spacer()
                Button("Skip to Setup") {
                    withAnimation { viewModel.currentStep = .ageSelection }
                }
                .foregroundStyle(.secondary)
                .padding(.trailing, 24)
                .padding(.top, 12)
            }

            TabView(selection: $viewModel.slideIndex) {
                OnboardingPageView(
                    imageName: "start_1",
                    title: "The GreenAura",
                    description: "A calm energy that grows when you slow down, breathe, and reconnect with nature."
                )
                .tag(0)

                OnboardingPageView(
                    imageName: "start_2",
                    title: "The Blend",
                    description: "Mindful sessions crafted around your rhythm, age, and everyday well-being."
                )
                .tag(1)

                OnboardingPageView(
                    imageName: "start_3",
                    title: "Moments",
                    description: "Each pause with nature leaves a trace. Here, your personal story gently unfolds."
                )
                .tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .never))

            Button {
                if viewModel.slideIndex < 2 {
                    withAnimation { viewModel.slideIndex += 1 }
                } else {
                    withAnimation { viewModel.currentStep = .ageSelection }
                }
            } label: {
                Text(viewModel.slideIndex == 2 ? "Begin Your Journey" : "Next")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(AuraTheme.deepCTA)
                    .clipShape(RoundedRectangle(cornerRadius: AuraTheme.buttonCornerRadius))
            }
            .padding(.horizontal, 36)
            .padding(.bottom, 40)
            .auraAdaptiveContainer(maxWidth: 520)
        }
    }

    private var ageSelectionStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    Button {
                        withAnimation { viewModel.currentStep = .welcomeSlides }
                    } label: {
                        Image(systemName: "chevron.left")
                            .padding(10)
                            .background(AuraTheme.subtleSurface)
                            .clipShape(Circle())
                    }
                    .foregroundStyle(.primary)
                    .accessibilityLabel("Back to welcome")
                    Spacer()
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Who is GreenAura supporting?")
                        .font(.title2.bold())
                    Text("Choose an age group so GreenAura speaks in the right voice and applies thoughtful safeguards.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                VStack(spacing: 12) {
                    ForEach(AgeGroup.allCases) { group in
                        let isSelected = viewModel.selectedAgeGroup == group
                        Button {
                            viewModel.selectedAgeGroup = group
                            if group != .child {
                                viewModel.guardianConfirmed = false
                            }
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: iconForAgeGroup(group))
                                    .font(.title2)
                                    .foregroundStyle(isSelected ? AuraTheme.primaryGreen : .secondary)
                                    .frame(width: 36)

                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(group.displayName)
                                            .font(.headline)
                                        Text(group.ageRangeLabel)
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(AuraTheme.primaryGreen)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 2)
                                            .background(AuraTheme.primaryGreen.opacity(0.12))
                                            .clipShape(Capsule())
                                    }
                                    Text(group.onboardingSubtitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .multilineTextAlignment(.leading)
                                }

                                Spacer()

                                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(isSelected ? AuraTheme.primaryGreen : .secondary)
                            }
                            .padding()
                            .background(isSelected ? AuraTheme.subtleSurface : AuraTheme.cardBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(isSelected ? AuraTheme.primaryGreen : AuraTheme.borderSubtle, lineWidth: isSelected ? 1.5 : 1)
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(group.displayName), \(group.ageRangeLabel)")
                    }
                }

                VStack(alignment: .leading, spacing: 14) {
                    Text(viewModel.selectedAgeGroup == .child ? "First Name or Nickname (Optional)" : "Preferred Name (Optional)")
                        .font(.subheadline.weight(.semibold))

                    TextField("Enter a first name or nickname", text: $viewModel.name)
                        .textFieldStyle(.roundedBorder)

                    LabeledContent {
                        Picker("Aura Figure", selection: $viewModel.selectedGender) {
                            ForEach(GenderOption.allCases) { option in
                                Text(option.rawValue).tag(option)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(AuraTheme.primaryGreen)
                    } label: {
                        Text("Aura Figure")
                            .font(.subheadline.weight(.semibold))
                    }
                    .padding(.top, 4)
                }
                .padding()
                .background(AuraTheme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.borderSubtle, lineWidth: 1))

                Button {
                    withAnimation { viewModel.currentStep = .ageIntroduction }
                } label: {
                    Text("Continue")
                        .font(.headline.bold())
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(AuraTheme.deepCTA)
                        .clipShape(RoundedRectangle(cornerRadius: AuraTheme.buttonCornerRadius))
                }
            }
            .padding(24)
            .auraAdaptiveContainer(maxWidth: 640)
        }
    }

    private func iconForAgeGroup(_ group: AgeGroup) -> String {
        switch group {
        case .child: return "sun.max.fill"
        case .teen: return "sparkles"
        case .adult: return "leaf.fill"
        }
    }

    private func finishOnboarding() {
        isSaving = true
        Task {
            await viewModel.applyAndSave(
                to: profile,
                modelContext: modelContext,
                notificationManager: notificationManager
            )
            isSaving = false
        }
    }
}

struct OnboardingPageView: View {
    let imageName: String
    let title: String
    let description: String

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            Image(imageName)
                .resizable()
                .scaledToFit()
                .frame(maxHeight: 280)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .padding(.horizontal, 24)

            Text(title)
                .font(.title2.bold())

            Text(description)
                .multilineTextAlignment(.center)
                .font(.body)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 36)
                .auraAdaptiveContainer(maxWidth: 520)

            Spacer()
        }
    }
}
