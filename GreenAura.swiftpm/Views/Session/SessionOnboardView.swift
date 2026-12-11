import SwiftData
import SwiftUI

@MainActor
struct SessionOnboardView: View {
    @Query private var profiles: [UserProfile]

    let initialPractice: Practice?
    let routine: ScheduledRoutine?
    var onCancel: () -> Void
    var onStart: (_ practice: Practice, _ durationMinutes: Int, _ beforeImage: UIImage?, _ preMood: MoodState?, _ soundscapeEnabled: Bool) -> Void

    @State private var selectedPractice: Practice = allPractices[0]
    @State private var selectedDuration: Int = 5
    @State private var soundscapeEnabled: Bool = true
    @State private var addPhotos: Bool = false
    @State private var showPhotoOptions = false
    @State private var showInstructions = true
    @State private var beforeImage: UIImage?
    @State private var preMood: MoodState?

    private var profile: UserProfile? { profiles.first }
    private var ageGroup: AgeGroup { profile?.ageGroup ?? .adult }
    private var eligiblePractices: [Practice] { AgeSafetyPolicy.eligiblePractices(for: ageGroup) }
    private var allowedDurations: [Int] { AgeSafetyPolicy.allowedDurations(for: ageGroup) }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Button(action: onCancel) {
                    Image(systemName: "chevron.left")
                        .padding(12)
                        .background(AuraTheme.subtleSurface)
                        .clipShape(Circle())
                }
                .foregroundStyle(.primary)
                .accessibilityLabel("Close session setup")

                Spacer()

                Text("Meditation Information")
                    .font(.headline)

                Spacer()

                Spacer().frame(width: 40)
            }
            .padding(.horizontal)
            .auraAdaptiveContainer(maxWidth: 680)

            ScrollView {
                VStack(spacing: 16) {
                    // Practice Selection
                    HStack {
                        Text("Practice")
                            .font(.headline)
                        Spacer()
                        Picker("Practice", selection: $selectedPractice) {
                            ForEach(eligiblePractices) { practice in
                                Text(practice.name).tag(practice)
                            }
                        }
                        .pickerStyle(.menu)
                    }
                    .padding()
                    .background(AuraTheme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.borderSubtle, lineWidth: 1))

                    // Session Introduction, Instructions & Safety Card
                    practiceIntroductionCard

                    // Duration Selection
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Duration")
                                .font(.headline)
                            Spacer()
                            Text("\(selectedDuration) Mins")
                                .font(.subheadline.bold())
                                .foregroundStyle(AuraTheme.primaryGreen)
                        }

                        HStack(spacing: 8) {
                            ForEach(allowedDurations, id: \.self) { mins in
                                let isSelected = selectedDuration == mins
                                Button {
                                    selectedDuration = mins
                                } label: {
                                    Text("\(mins)m")
                                        .font(.subheadline.bold())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(isSelected ? AuraTheme.primaryGreen : AuraTheme.subtleSurface)
                                        .foregroundStyle(isSelected ? .white : .primary)
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("\(mins) minutes")
                                .accessibilityAddTraits(isSelected ? .isSelected : [])
                            }
                        }
                    }
                    .padding()
                    .background(AuraTheme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.borderSubtle, lineWidth: 1))

                    // Soundscape option
                    Toggle("Nature Soundscape Audio", isOn: $soundscapeEnabled)
                        .font(.headline)
                        .tint(AuraTheme.primaryGreen)
                        .padding()
                        .background(AuraTheme.cardBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.borderSubtle, lineWidth: 1))

                    // Pre-session mood check-in (optional)
                    VStack(alignment: .leading, spacing: 12) {
                        Text("How are you arriving today? (Optional)")
                            .font(.subheadline.weight(.semibold))

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(MoodState.allCases) { mood in
                                    let isSelected = preMood == mood
                                    Button {
                                        preMood = isSelected ? nil : mood
                                    } label: {
                                        Text("\(mood.emoji) \(mood.title)")
                                            .font(.caption.weight(.medium))
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(isSelected ? AuraTheme.primaryGreen : AuraTheme.subtleSurface)
                                            .foregroundStyle(isSelected ? .white : .primary)
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                                }
                            }
                        }
                    }
                    .padding()
                    .background(AuraTheme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.borderSubtle, lineWidth: 1))

                    // Photo Option
                    VStack(alignment: .leading, spacing: 10) {
                        Toggle("Capture Before & After Moments", isOn: $addPhotos)
                            .font(.headline)
                            .tint(AuraTheme.primaryGreen)

                        if addPhotos {
                            Button {
                                showPhotoOptions = true
                            } label: {
                                HStack {
                                    Image(systemName: "photo.on.rectangle.angled")
                                    Text(beforeImage == nil ? "Select 'Before' Photo" : "Before Photo Ready ✓")
                                }
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(AuraTheme.primaryGreen)
                            }
                        }
                    }
                    .padding()
                    .background(AuraTheme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.borderSubtle, lineWidth: 1))
                }
                .padding(.horizontal)
                .auraAdaptiveContainer(maxWidth: 680)
            }

            Button {
                onStart(selectedPractice, selectedDuration, beforeImage, preMood, soundscapeEnabled)
            } label: {
                Text("Continue")
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(AuraTheme.deepCTA)
                    .clipShape(RoundedRectangle(cornerRadius: AuraTheme.buttonCornerRadius))
            }
            .padding(.horizontal, 36)
            .padding(.bottom, 16)
            .auraAdaptiveContainer(maxWidth: 520)
        }
        .padding(.top, 12)
        .background(AuraTheme.background.ignoresSafeArea())
        .onAppear {
            soundscapeEnabled = profile?.audioGuidanceEnabled ?? true

            if let initialPractice, eligiblePractices.contains(initialPractice) {
                selectedPractice = initialPractice
            } else if let first = eligiblePractices.first {
                selectedPractice = first
            }

            if let routine, allowedDurations.contains(routine.durationMinutes) {
                selectedDuration = routine.durationMinutes
            } else {
                selectedDuration = allowedDurations.first ?? 5
            }
        }
        .onChange(of: addPhotos) { _, enabled in
            if !enabled {
                beforeImage = nil
            }
        }
        .photoSourcePicker(isPresented: $showPhotoOptions, image: $beforeImage)
    }

    private var practiceIntroductionCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                PracticeArtworkView(
                    imageName: selectedPractice.imageName,
                    width: 110,
                    height: 156,
                    cornerRadius: 14
                )

                VStack(alignment: .leading, spacing: 6) {
                    Text(selectedPractice.name)
                        .font(.title3.bold())
                    Text(selectedPractice.category)
                        .font(.caption2.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(AuraTheme.primaryGreen.opacity(0.14))
                        .foregroundStyle(AuraTheme.primaryGreen)
                        .clipShape(Capsule())
                    Text("Expected duration: \(selectedDuration) min")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(selectedPractice.displayDescription(for: ageGroup))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            VStack(alignment: .leading, spacing: 6) {
                Label(selectedPractice.breathCycleSummary, systemImage: "wind")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AuraTheme.primaryGreen)

                if ageGroup != .child {
                    Text(selectedPractice.originAndMeaning)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                ForEach(selectedPractice.emotionalBenefits, id: \.self) { benefit in
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption2)
                            .foregroundStyle(AuraTheme.primaryGreen)
                        Text(benefit)
                            .font(.caption)
                            .foregroundStyle(.primary.opacity(0.85))
                    }
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AuraTheme.subtleSurface)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            DisclosureGroup("How to Practise", isExpanded: $showInstructions) {
                Text(selectedPractice.stepsText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 6)
            }
            .font(.subheadline.weight(.semibold))
            .tint(AuraTheme.primaryGreen)

            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "hand.raised.fill")
                    .font(.caption)
                    .foregroundStyle(AuraTheme.primaryGreen)
                Text(safetyGuidanceText)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AuraTheme.subtleSurface)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .padding()
        .background(AuraTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.borderSubtle, lineWidth: 1))
    }

    private var safetyGuidanceText: String {
        if ageGroup == .child {
            return "Breathe gently at your own pace with zero breath-holding. Pause or stop anytime you feel uncomfortable."
        }
        return "Breathe comfortably without forcing. Pause or stop anytime if you feel lightheaded or uncomfortable."
    }
}
