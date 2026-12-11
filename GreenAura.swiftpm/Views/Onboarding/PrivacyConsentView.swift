import SwiftData
import SwiftUI

@MainActor
struct PrivacyConsentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(ImageStorageService.self) private var imageStorage
    @Environment(NotificationManager.self) private var notificationManager

    let profile: UserProfile
    @Bindable var viewModel: OnboardingViewModel
    var onBack: () -> Void
    var onContinue: () -> Void

    @State private var showEraseAlert = false
    @State private var didEraseMessage = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Button(action: onBack) {
                        Image(systemName: "chevron.left")
                            .padding(10)
                            .background(AuraTheme.subtleSurface)
                            .clipShape(Circle())
                    }
                    .foregroundStyle(.primary)
                    .accessibilityLabel("Back to introduction")
                    Spacer()
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(viewModel.selectedAgeGroup == .child ? "Parent & Privacy Guide" : "Your Privacy & Consent")
                        .font(.title2.bold())
                    Text(AgeSafetyPolicy.privacySummary(for: viewModel.selectedAgeGroup))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                PrivacyDetailsContent(ageGroup: viewModel.selectedAgeGroup)

                if viewModel.selectedAgeGroup.requiresGuardianConfirmation {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Parent or Guardian Involvement", systemImage: "figure.and.child.holdinghands")
                            .font(.headline)
                            .foregroundStyle(AuraTheme.primaryGreen)

                        Text("Because this profile is for a child (6–12), a parent or guardian should review these local storage settings together. Open-ended journaling and vigorous breath holds remain off for child profiles.")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Toggle("I am a parent or guardian setting this up with my child", isOn: $viewModel.guardianConfirmed)
                            .font(.subheadline.weight(.medium))
                            .tint(AuraTheme.primaryGreen)
                    }
                    .padding()
                    .background(AuraTheme.subtleSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.primaryGreen.opacity(0.35), lineWidth: 1))
                }

                if AgeSafetyPolicy.allowsReflectionInsights(for: viewModel.selectedAgeGroup) {
                    VStack(alignment: .leading, spacing: 8) {
                        Toggle(isOn: $viewModel.optInReflectionInsights) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Optional On-Device Reflection Themes")
                                    .font(.subheadline.weight(.semibold))
                                Text("Tag recurring themes locally from your own optional post-session notes.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .tint(AuraTheme.primaryGreen)
                    }
                    .padding()
                    .background(AuraTheme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.borderSubtle, lineWidth: 1))
                }

                Button(role: .destructive) {
                    showEraseAlert = true
                } label: {
                    Label("Erase Locally Stored Data", systemImage: "trash")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(14)
                        .background(Color.red.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                if didEraseMessage {
                    Text("Local GreenAura records, saved photos, and pending notifications have been cleared.")
                        .font(.caption)
                        .foregroundStyle(AuraTheme.primaryGreen)
                }

                Button(action: onContinue) {
                    Text("Continue to Comfort & Accessibility")
                        .font(.headline.bold())
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(viewModel.canAdvanceFromPrivacy ? AuraTheme.deepCTA : Color.gray.opacity(0.4))
                        .clipShape(RoundedRectangle(cornerRadius: AuraTheme.buttonCornerRadius))
                }
                .disabled(!viewModel.canAdvanceFromPrivacy)
            }
            .padding(24)
            .auraAdaptiveContainer(maxWidth: 640)
        }
        .alert("Erase All Local Data?", isPresented: $showEraseAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Erase Everything", role: .destructive) {
                LocalDataResetService.eraseAllLocalData(
                    profile: profile,
                    modelContext: modelContext,
                    imageStorage: imageStorage,
                    notificationManager: notificationManager
                )
                viewModel.load(from: profile)
                didEraseMessage = true
            }
        } message: {
            Text("This removes any locally saved sessions, photos, routines, and preferences on this device.")
        }
    }
}

/// Reusable privacy disclosure card shared by Onboarding and Profile Privacy Sheet.
@MainActor
struct PrivacyDetailsContent: View {
    let ageGroup: AgeGroup

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            privacyRow(
                icon: "iphone",
                title: "Stored Locally on Your Device",
                detail: "Your age group, preferences, routine schedule, session history, and captured Moments are saved locally on-device using SwiftData and private app storage—never uploaded to external servers."
            )

            Divider()

            privacyRow(
                icon: "person.badge.shield.checkmark",
                title: "No Unnecessary Personal Details",
                detail: "GreenAura does not ask for your birth date, phone number, email address, or an external account. Even a nickname is optional."
            )

            Divider()

            privacyRow(
                icon: "camera.fill",
                title: "Optional Extras & Full Control",
                detail: ageGroup == .child
                    ? "Before/After photos and reminder notifications are completely optional and can be changed or erased anytime in Profile."
                    : "Before/After photos, mood check-ins, reflection notes, and notifications are optional. You can adjust or erase all data anytime in Profile."
            )

            Divider()

            privacyRow(
                icon: "heart.circle",
                title: "General Wellness Only",
                detail: AgeSafetyPolicy.nonClinicalDisclaimer
            )
        }
        .padding()
        .background(AuraTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.borderSubtle, lineWidth: 1))
    }

    private func privacyRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(AuraTheme.primaryGreen)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.bold())
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
