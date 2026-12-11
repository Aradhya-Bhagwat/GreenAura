import SwiftUI

@MainActor
struct AccessibilityPreferencesView: View {
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion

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
                    .accessibilityLabel("Back to privacy and consent")
                    Spacer()
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Accessibility & Comfort")
                        .font(.title2.bold())
                    Text("Tailor motion, audio guidance, and reminders. Everything here can be changed anytime in Profile.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 16) {
                    if systemReduceMotion {
                        HStack(spacing: 10) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(AuraTheme.primaryGreen)
                            Text("iOS System Reduce Motion is active—GreenAura automatically honors it.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(AuraTheme.subtleSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    Toggle(isOn: $viewModel.reduceMotionEnabled) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Reduce Motion in GreenAura")
                                .font(.subheadline.weight(.semibold))
                            Text("Replaces expanding rings and celebration confetti with calm static visuals.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(AuraTheme.primaryGreen)

                    Divider()

                    Toggle(isOn: $viewModel.audioGuidanceEnabled) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Audio & Guided Prompts")
                                .font(.subheadline.weight(.semibold))
                            Text("Plays nature soundscape audio and step-by-step breath prompts during sessions.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(AuraTheme.primaryGreen)

                    Divider()

                    Toggle(isOn: $viewModel.gentleRemindersEnabled) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Gentle Routine Reminders")
                                .font(.subheadline.weight(.semibold))
                            Text("Allow calm check-in nudges for routines you choose to schedule.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tint(AuraTheme.primaryGreen)
                    .onChange(of: viewModel.gentleRemindersEnabled) { _, enabled in
                        if !enabled {
                            viewModel.notificationsEnabled = false
                        }
                    }

                    if viewModel.gentleRemindersEnabled {
                        Divider()

                        Toggle(isOn: $viewModel.notificationsEnabled) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Enable Notification Alerts (Optional)")
                                    .font(.subheadline.weight(.semibold))
                                Text("Requests local notification permission when you finish setup.")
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

                Button(action: onComplete) {
                    HStack(spacing: 10) {
                        if isSaving {
                            ProgressView()
                                .tint(.white)
                        }
                        Text("Enter GreenAura")
                            .font(.headline.bold())
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(AuraTheme.deepCTA)
                    .clipShape(RoundedRectangle(cornerRadius: AuraTheme.buttonCornerRadius))
                }
                .disabled(isSaving)
            }
            .padding(24)
            .auraAdaptiveContainer(maxWidth: 640)
        }
    }
}
