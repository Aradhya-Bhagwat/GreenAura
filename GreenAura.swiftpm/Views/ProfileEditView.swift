import SwiftData
import SwiftUI

@MainActor
struct ProfileEditView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(ImageStorageService.self) private var imageStorage
    @Environment(NotificationManager.self) private var notificationManager

    @Bindable var profile: UserProfile

    @State private var nameText: String = ""
    @State private var selectedGender: GenderOption = .preferNotToSay
    @State private var selectedAgeGroup: AgeGroup = .adult
    @State private var guardianConfirmed: Bool = false
    @State private var reduceMotionEnabled: Bool = false
    @State private var audioGuidanceEnabled: Bool = true
    @State private var gentleRemindersEnabled: Bool = true
    @State private var notificationsEnabled: Bool = false
    @State private var optInReflectionInsights: Bool = false
    @State private var inputImage: UIImage?
    @State private var showPhotoOptions = false
    @State private var currentAvatarImage: UIImage?
    @State private var showPrivacySheet = false
    @State private var showRetakeQuestionnaire = false
    @State private var showRerunOnboardingAlert = false
    @State private var showResetAlert = false
    @State private var showNotificationDeniedAlert = false

    @Query(sort: \QuestionnaireSnapshot.completedAt, order: .reverse) private var snapshots: [QuestionnaireSnapshot]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    Button {
                        showPhotoOptions = true
                    } label: {
                        VStack(spacing: 10) {
                            avatarDisplay
                                .frame(width: 120, height: 120)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(AuraTheme.borderSubtle, lineWidth: 2))
                                .overlay(alignment: .bottomTrailing) {
                                    Image(systemName: "photo.badge.plus")
                                        .foregroundStyle(AuraTheme.primaryGreen)
                                        .padding(8)
                                        .background(Circle().fill(.ultraThinMaterial))
                                }

                            Text("Tap to Change Photo")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityLabel("Change profile photo")

                    // Identity & Age Group Card (No unnecessary PII like email/birthdate/phone)
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Identity & Age Experience")
                            .font(.headline)

                        LabeledContent("Name") {
                            TextField("Optional nickname", text: $nameText)
                                .multilineTextAlignment(.trailing)
                        }

                        LabeledContent("Age Group") {
                            Picker("Age Group", selection: $selectedAgeGroup) {
                                ForEach(AgeGroup.allCases) { group in
                                    Text("\(group.displayName) (\(group.ageRangeLabel))").tag(group)
                                }
                            }
                            .pickerStyle(.menu)
                        }

                        if selectedAgeGroup.requiresGuardianConfirmation {
                            Toggle("Parent / Guardian Confirmed", isOn: $guardianConfirmed)
                                .font(.subheadline)
                                .tint(AuraTheme.primaryGreen)
                        }

                        LabeledContent("Aura Figure") {
                            Picker("Aura Figure", selection: $selectedGender) {
                                ForEach(GenderOption.allCases) { option in
                                    Text(option.rawValue).tag(option)
                                }
                            }
                            .pickerStyle(.menu)
                        }
                    }
                    .padding()
                    .background(AuraTheme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.borderSubtle, lineWidth: 1))

                    // Accessibility & Comfort Preferences
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Accessibility & Comfort")
                            .font(.headline)

                        if systemReduceMotion {
                            Text("System Reduce Motion is enabled on this device.")
                                .font(.caption)
                                .foregroundStyle(AuraTheme.primaryGreen)
                        }

                        Toggle("Reduce Motion in GreenAura", isOn: $reduceMotionEnabled)
                            .tint(AuraTheme.primaryGreen)

                        Toggle("Audio & Guided Prompts", isOn: $audioGuidanceEnabled)
                            .tint(AuraTheme.primaryGreen)

                        Toggle("Gentle Routine Reminders", isOn: $gentleRemindersEnabled)
                            .tint(AuraTheme.primaryGreen)
                            .onChange(of: gentleRemindersEnabled) { _, enabled in
                                if !enabled {
                                    notificationsEnabled = false
                                }
                            }

                        if gentleRemindersEnabled {
                            Toggle("Notification Alerts", isOn: $notificationsEnabled)
                                .tint(AuraTheme.primaryGreen)
                        }

                        if AgeSafetyPolicy.allowsReflectionInsights(for: selectedAgeGroup) {
                            Toggle("On-Device Reflection Themes", isOn: $optInReflectionInsights)
                                .tint(AuraTheme.primaryGreen)
                        }
                    }
                    .padding()
                    .background(AuraTheme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.borderSubtle, lineWidth: 1))

                    // Privacy, Onboarding & Data Controls
                    VStack(spacing: 12) {
                        Button {
                            showRetakeQuestionnaire = true
                        } label: {
                            Label("Retake Wellness Questionnaire", systemImage: "slider.horizontal.3")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(AuraTheme.subtleSurface)
                                .foregroundStyle(AuraTheme.primaryGreen)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }

                        Button {
                            showPrivacySheet = true
                        } label: {
                            Label("View Privacy & Wellness Info", systemImage: "lock.shield")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(AuraTheme.cardBackground)
                                .foregroundStyle(.primary)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(AuraTheme.borderSubtle, lineWidth: 1))
                        }

                        Button {
                            showRerunOnboardingAlert = true
                        } label: {
                            Label("Re-run Onboarding", systemImage: "arrow.counterclockwise")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(AuraTheme.cardBackground)
                                .foregroundStyle(.primary)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(AuraTheme.borderSubtle, lineWidth: 1))
                        }

                        Button(role: .destructive) {
                            showResetAlert = true
                        } label: {
                            Label("Erase All Local Data", systemImage: "trash")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.red.opacity(0.08))
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                    }
                }
                .padding()
                .auraAdaptiveContainer(maxWidth: 680)
            }
            .background(AuraTheme.background.ignoresSafeArea())
            .navigationTitle("Your Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            await saveChanges()
                            dismiss()
                        }
                    }
                    .fontWeight(.bold)
                    .foregroundStyle(AuraTheme.primaryGreen)
                }
            }
        }
        .onAppear {
            nameText = profile.name
            selectedGender = profile.gender
            selectedAgeGroup = profile.ageGroup
            guardianConfirmed = profile.guardianConfirmed
            reduceMotionEnabled = profile.reduceMotionEnabled
            audioGuidanceEnabled = profile.audioGuidanceEnabled
            gentleRemindersEnabled = profile.gentleRemindersEnabled
            notificationsEnabled = profile.notificationsEnabled
            optInReflectionInsights = profile.optInReflectionInsights
            currentAvatarImage = imageStorage.loadImage(named: profile.avatarFilename)
        }
        .photoSourcePicker(isPresented: $showPhotoOptions, image: $inputImage)
        .onChange(of: inputImage) { _, newValue in
            if let newValue {
                currentAvatarImage = newValue
            }
        }
        .sheet(isPresented: $showRetakeQuestionnaire) {
            QuestionnaireFlowView(
                profile: profile,
                existingSnapshot: snapshots.first,
                isPresentedAsSheet: true
            )
        }
        .sheet(isPresented: $showPrivacySheet) {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        Text(AgeSafetyPolicy.privacySummary(for: selectedAgeGroup))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        PrivacyDetailsContent(ageGroup: selectedAgeGroup)
                    }
                    .padding()
                    .auraAdaptiveContainer(maxWidth: 680)
                }
                .background(AuraTheme.background.ignoresSafeArea())
                .navigationTitle("Privacy & Wellness")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { showPrivacySheet = false }
                    }
                }
            }
        }
        .alert("Re-run Onboarding?", isPresented: $showRerunOnboardingAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Re-run Onboarding") {
                profile.hasCompletedOnboarding = false
                try? modelContext.save()
                dismiss()
            }
        } message: {
            Text("You can walk through age group, privacy, and comfort setup again without erasing your saved sessions or Moments.")
        }
        .alert("Notifications Disabled in Settings", isPresented: $showNotificationDeniedAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("GreenAura does not currently have notification permission in iOS Settings. You can enable it anytime in Settings.")
        }
        .alert("Erase All Local Data?", isPresented: $showResetAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Erase Everything", role: .destructive) {
                LocalDataResetService.eraseAllLocalData(
                    profile: profile,
                    modelContext: modelContext,
                    imageStorage: imageStorage,
                    notificationManager: notificationManager
                )
                dismiss()
            }
        } message: {
            Text("This removes your profile, scheduled routines, session history, photos, and pending notifications from this device.")
        }
    }

    @ViewBuilder
    private var avatarDisplay: some View {
        if let currentAvatarImage {
            Image(uiImage: currentAvatarImage)
                .resizable()
                .scaledToFill()
        } else {
            Image(systemName: "person.crop.circle.fill")
                .resizable()
                .scaledToFit()
                .foregroundStyle(AuraTheme.primaryGreen.opacity(0.75))
        }
    }

    private func saveChanges() async {
        profile.name = nameText.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.email = ""
        profile.ageGroup = selectedAgeGroup
        profile.guardianConfirmed = selectedAgeGroup == .child ? guardianConfirmed : false
        profile.gender = selectedGender
        profile.reduceMotionEnabled = reduceMotionEnabled
        profile.audioGuidanceEnabled = audioGuidanceEnabled
        profile.gentleRemindersEnabled = gentleRemindersEnabled
        profile.optInReflectionInsights = AgeSafetyPolicy.allowsReflectionInsights(for: selectedAgeGroup)
            ? optInReflectionInsights
            : false

        if let newImage = inputImage {
            imageStorage.deleteImage(named: profile.avatarFilename)
            profile.avatarFilename = imageStorage.saveImage(newImage)
        }

        if notificationsEnabled && gentleRemindersEnabled {
            let granted = await notificationManager.requestPermission()
            profile.notificationsEnabled = granted
            if !granted {
                showNotificationDeniedAlert = true
            }
        } else {
            profile.notificationsEnabled = false
            notificationManager.cancelAllNotifications()
        }

        try? modelContext.save()
    }
}
