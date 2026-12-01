import SwiftData
import SwiftUI

@MainActor
struct OnboardingView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(NotificationManager.self) private var notificationManager

    let profile: UserProfile
    @State private var viewModel = OnboardingViewModel()
    @State private var isSaving = false

    var body: some View {
        VStack(spacing: 0) {
            switch viewModel.currentStep {
            case .welcomeSlides:
                welcomeSlidesStep
            case .ageAndProfile:
                ageAndProfileStep
            case .comfortAndPrivacy:
                PrivacyConsentView(
                    viewModel: viewModel,
                    isSaving: isSaving,
                    onBack: { withAnimation { viewModel.currentStep = .ageAndProfile } },
                    onComplete: finishOnboarding
                )
            }
        }
        .background(AuraTheme.background.ignoresSafeArea())
    }

    private var welcomeSlidesStep: some View {
        VStack {
            HStack {
                Spacer()
                Button("Skip to Setup") {
                    withAnimation { viewModel.currentStep = .ageAndProfile }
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
                    description: "Personalized mindfulness routines shaped around your rhythm, age, and energy."
                )
                .tag(1)

                OnboardingPageView(
                    imageName: "start_3",
                    title: "Moments",
                    description: "Each pause leaves a trace—capture reflections and watch your branch grow."
                )
                .tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .never))

            Button {
                if viewModel.slideIndex < 2 {
                    withAnimation { viewModel.slideIndex += 1 }
                } else {
                    withAnimation { viewModel.currentStep = .ageAndProfile }
                }
            } label: {
                Text(viewModel.slideIndex == 2 ? "Personalize Your Space" : "Next")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(AuraTheme.deepCTA)
                    .clipShape(RoundedRectangle(cornerRadius: AuraTheme.buttonCornerRadius))
            }
            .padding(.horizontal, 36)
            .padding(.bottom, 40)
        }
    }

    private var ageAndProfileStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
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
                    Text("Who is GreenAura for today?")
                        .font(.title2.bold())
                    Text("We tailor language, session lengths, and safety settings to fit your stage of life.")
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
                    }
                }

                VStack(alignment: .leading, spacing: 14) {
                    Text(viewModel.selectedAgeGroup == .child ? "First Name or Nickname (Optional)" : "What should we call you? (Optional)")
                        .font(.subheadline.weight(.semibold))

                    TextField("Enter a first name or nickname", text: $viewModel.name)
                        .textFieldStyle(.roundedBorder)

                    Text("Aura Figure")
                        .font(.subheadline.weight(.semibold))
                        .padding(.top, 4)

                    Picker("Aura Figure", selection: $viewModel.selectedGender) {
                        ForEach(GenderOption.allCases) { option in
                            Text(option.rawValue).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                .padding()
                .background(AuraTheme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.borderSubtle, lineWidth: 1))

                Button {
                    withAnimation { viewModel.currentStep = .comfortAndPrivacy }
                } label: {
                    Text("Continue")
                        .font(.headline.bold())
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(AuraTheme.deepCTA)
                        .clipShape(RoundedRectangle(cornerRadius: AuraTheme.buttonCornerRadius))
                }
                .padding(.top, 6)
            }
            .padding(24)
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

            Text(title)
                .font(.title2.bold())

            Text(description)
                .multilineTextAlignment(.center)
                .font(.body)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 36)

            Spacer()
        }
    }
}
