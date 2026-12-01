import SwiftUI

@MainActor
struct PrivacyConsentView: View {
    @Bindable var viewModel: OnboardingViewModel
    let isSaving: Bool
    var onBack: () -> Void
    var onComplete: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    Button(action: onBack) {
                        Image(systemName: "chevron.left")
                            .padding(10)
                            .background(AuraTheme.subtleSurface)
                            .clipShape(Circle())
                    }
                    .foregroundStyle(.primary)
                    .accessibilityLabel("Back to age and profile")
                    Spacer()
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(viewModel.selectedAgeGroup == .child ? "Parent & Comfort Check" : "Comfort & Privacy")
                        .font(.title2.bold())
                    Text(AgeSafetyPolicy.privacySummary(for: viewModel.selectedAgeGroup))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                // Child Guardian Safeguard
                if viewModel.selectedAgeGroup.requiresGuardianConfirmation {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Parent or Guardian Acknowledgment", systemImage: "figure.and.child.holdinghands")
                            .font(.headline)
                            .foregroundStyle(AuraTheme.primaryGreen)

                        Text("For children ages 6–12, GreenAura uses gentle 2–5 minute activities, keeps all data on this device, and disables open-ended journaling and intense breath holds.")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Toggle("I am a parent or guardian setting this up together", isOn: $viewModel.guardianConfirmed)
                            .font(.subheadline.weight(.medium))
                            .tint(AuraTheme.primaryGreen)
                    }
                    .padding()
                    .background(AuraTheme.subtleSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.primaryGreen.opacity(0.35), lineWidth: 1))
                }

                // Accessibility & Comfort
                VStack(alignment: .leading, spacing: 16) {
                    Text("Accessibility & Preferences")
                        .font(.headline)

                    Toggle(isOn: $viewModel.reduceMotionEnabled) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Gentler Motion")
                            Text("Reduces expanding animations and celebration confetti.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(AuraTheme.primaryGreen)

                    Divider()

                    Toggle(isOn: $viewModel.notificationsEnabled) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Gentle Reminders")
                            Text("Optional local notifications for your scheduled routines.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(AuraTheme.primaryGreen)

                    if AgeSafetyPolicy.allowsReflectionInsights(for: viewModel.selectedAgeGroup) {
                        Divider()
                        Toggle(isOn: $viewModel.optInReflectionInsights) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("On-Device Reflection Themes")
                                Text("Optionally summarize recurring themes from your own notes locally on-device.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .tint(AuraTheme.primaryGreen)
                    }
                }
                .padding()
                .background(AuraTheme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.borderSubtle, lineWidth: 1))

                // Non-clinical Wellness Disclaimer
                VStack(alignment: .leading, spacing: 8) {
                    Label("Mindful Companion Notice", systemImage: "lock.shield.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AuraTheme.primaryGreen)
                    Text(AgeSafetyPolicy.nonClinicalDisclaimer)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
                .background(AuraTheme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.borderSubtle, lineWidth: 1))

                Button(action: onComplete) {
                    HStack {
                        if isSaving {
                            ProgressView()
                                .tint(.white)
                        }
                        Text("Continue to Personalization")
                            .font(.headline.bold())
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(viewModel.canComplete ? AuraTheme.deepCTA : Color.gray.opacity(0.4))
                    .clipShape(RoundedRectangle(cornerRadius: AuraTheme.buttonCornerRadius))
                }
                .disabled(!viewModel.canComplete || isSaving)
            }
            .padding(24)
        }
    }
}
