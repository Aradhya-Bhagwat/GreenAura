import SwiftData
import SwiftUI

@MainActor
struct ProfileEditView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(ImageStorageService.self) private var imageStorage
    @Environment(NotificationManager.self) private var notificationManager

    @Bindable var profile: UserProfile

    @State private var nameText: String = ""
    @State private var emailText: String = ""
    @State private var selectedGender: GenderOption = .preferNotToSay
    @State private var selectedAgeGroup: AgeGroup = .adult
    @State private var reduceMotionEnabled: Bool = false
    @State private var notificationsEnabled: Bool = true
    @State private var optInReflectionInsights: Bool = false
    @State private var inputImage: UIImage?
    @State private var showPhotoOptions = false
    @State private var currentAvatarImage: UIImage?
    @State private var showResetAlert = false
    @State private var showSupportInfo = false

    var onRetakeQuestionnaire: (() -> Void)? = nil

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

                    // Basic Profile Card
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Identity")
                            .font(.headline)

                        LabeledContent("Name") {
                            TextField("First name or nickname", text: $nameText)
                                .multilineTextAlignment(.trailing)
                        }

                        if selectedAgeGroup != .child {
                            LabeledContent("Email") {
                                TextField("Optional", text: $emailText)
                                    .keyboardType(.emailAddress)
                                    .textInputAutocapitalization(.never)
                                    .multilineTextAlignment(.trailing)
                            }
                        }

                        LabeledContent("Age Group") {
                            Picker("Age Group", selection: $selectedAgeGroup) {
                                ForEach(AgeGroup.allCases) { group in
                                    Text("\(group.displayName) (\(group.ageRangeLabel))").tag(group)
                                }
                            }
                            .pickerStyle(.menu)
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

                    // Comfort & Privacy Card
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Comfort & Privacy")
                            .font(.headline)

                        Toggle("Gentler Motion", isOn: $reduceMotionEnabled)
                            .tint(AuraTheme.primaryGreen)

                        Toggle("Routine Reminders", isOn: $notificationsEnabled)
                            .tint(AuraTheme.primaryGreen)

                        if AgeSafetyPolicy.allowsReflectionInsights(for: selectedAgeGroup) {
                            Toggle("On-Device Reflection Themes", isOn: $optInReflectionInsights)
                                .tint(AuraTheme.primaryGreen)
                        }

                        Text(AgeSafetyPolicy.privacySummary(for: selectedAgeGroup))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                    .background(AuraTheme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.borderSubtle, lineWidth: 1))

                    // Actions
                    VStack(spacing: 12) {
                        if let onRetakeQuestionnaire {
                            Button {
                                saveChanges()
                                dismiss()
                                onRetakeQuestionnaire()
                            } label: {
                                Label("Update Wellness Questionnaire", systemImage: "slider.horizontal.3")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(AuraTheme.subtleSurface)
                                    .foregroundStyle(AuraTheme.primaryGreen)
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                            }
                        }

                        Button {
                            showSupportInfo = true
                        } label: {
                            Label("Wellness & Support Information", systemImage: "heart.text.square")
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
                        saveChanges()
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .foregroundStyle(AuraTheme.primaryGreen)
                }
            }
        }
        .onAppear {
            nameText = profile.name
            emailText = profile.email
            selectedGender = profile.gender
            selectedAgeGroup = profile.ageGroup
            reduceMotionEnabled = profile.reduceMotionEnabled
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
        .alert("Wellness & Support", isPresented: $showSupportInfo) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("\(AgeSafetyPolicy.nonClinicalDisclaimer)\n\n\(AgeSafetyPolicy.supportiveCareGuidance)")
        }
        .alert("Erase All Local Data?", isPresented: $showResetAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Erase Everything", role: .destructive) {
                eraseAllLocalData()
            }
        } message: {
            Text("This removes your profile, scheduled routines, session history, photos, and questionnaire answers from this device.")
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

    private func saveChanges() {
        profile.name = nameText.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.email = selectedAgeGroup == .child
            ? ""
            : emailText.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.ageGroup = selectedAgeGroup
        profile.gender = selectedGender
        profile.reduceMotionEnabled = reduceMotionEnabled
        profile.notificationsEnabled = notificationsEnabled
        profile.optInReflectionInsights = AgeSafetyPolicy.allowsReflectionInsights(for: selectedAgeGroup)
            ? optInReflectionInsights
            : false

        if let newImage = inputImage {
            imageStorage.deleteImage(named: profile.avatarFilename)
            profile.avatarFilename = imageStorage.saveImage(newImage)
        }

        if !notificationsEnabled {
            notificationManager.cancelAllNotifications()
        } else {
            Task {
                _ = await notificationManager.requestPermission()
            }
        }

        try? modelContext.save()
    }

    private func eraseAllLocalData() {
        notificationManager.cancelAllNotifications()
        imageStorage.deleteAllImages()

        try? modelContext.delete(model: ScheduledRoutine.self)
        try? modelContext.delete(model: SessionRecord.self)
        try? modelContext.delete(model: MomentEntry.self)
        try? modelContext.delete(model: QuestionnaireSnapshot.self)

        profile.name = ""
        profile.email = ""
        profile.ageGroup = .adult
        profile.gender = .preferNotToSay
        profile.guardianConfirmed = false
        profile.reduceMotionEnabled = false
        profile.notificationsEnabled = false
        profile.optInReflectionInsights = false
        profile.avatarFilename = nil
        profile.hasCompletedQuestionnaire = false
        profile.hasCompletedOnboarding = false
        try? modelContext.save()
        dismiss()
    }
}
