import SwiftData
import SwiftUI

@MainActor
struct SessionEndView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(AppNavigationState.self) private var navigationState
    @Environment(ImageStorageService.self) private var imageStorage
    @Query private var profiles: [UserProfile]

    let practice: Practice
    let routine: ScheduledRoutine?
    let beforeImage: UIImage?
    let preMood: MoodState?
    let gender: GenderOption
    let startedAt: Date
    let plannedDurationSeconds: Int
    let actualDurationSeconds: Int
    let startPercentage: Double
    let endPercentage: Double
    var onFinish: () -> Void

    @State private var afterImage: UIImage?
    @State private var postMood: MoodState?
    @State private var helpfulnessRating: Int = 5
    @State private var reflectionText: String = ""
    @State private var showPhotoOptions = false

    @State private var progressValue: CGFloat = 0.0
    @State private var auraScale: CGFloat = 0.72
    @State private var showText = false
    @State private var showConfetti = false
    @State private var animationTask: Task<Void, Never>?

    private var profile: UserProfile? { profiles.first }
    private var ageGroup: AgeGroup { profile?.ageGroup ?? .adult }
    private var disableMotion: Bool { systemReduceMotion || (profile?.reduceMotionEnabled ?? false) }

    private var reflectionAnalysis: ReflectionAnalysisResult {
        NaturalLanguageReflectionAnalyzer.analyze(
            text: reflectionText,
            ageGroup: ageGroup,
            optInEnabled: profile?.optInReflectionInsights ?? false
        )
    }

    var body: some View {
        ZStack {
            AuraTheme.background.ignoresSafeArea()

            if showConfetti && !reflectionAnalysis.showsHeavyDistressCue {
                ConfettiView()
                    .transition(.opacity)
            }

            ScrollView {
                VStack(spacing: 22) {
                    Spacer(minLength: 16)

                    ZStack {
                        let glow = Double(progressValue)
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [AuraTheme.primaryGreen.opacity(0.38 * max(0.3, glow)), .clear],
                                    center: .center,
                                    startRadius: 0,
                                    endRadius: 140
                                )
                            )
                            .frame(width: 250)
                            .scaleEffect(auraScale)
                            .blur(radius: 26)

                        if let imageName = gender.auraImageName {
                            Image(imageName)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 128)
                                .scaleEffect(auraScale)
                        } else {
                            Image(systemName: "leaf.circle.fill")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 110, height: 110)
                                .foregroundStyle(AuraTheme.auraGradient)
                                .scaleEffect(auraScale)
                        }
                    }

                    VStack(spacing: 10) {
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.gray.opacity(0.15))
                                .frame(width: 280, height: 14)

                            Capsule()
                                .fill(AuraTheme.auraGradient)
                                .frame(width: max(14, 280 * min(max(progressValue, 0), 1)), height: 14)
                        }

                        Text("\(Int(progressValue * 100))% Weekly Resonance")
                            .font(.system(.subheadline, design: .rounded).bold())
                            .foregroundStyle(AuraTheme.primaryGreen)
                    }

                    if showText {
                        VStack(spacing: 16) {
                            Text(motivationFor(progress: Double(progressValue)))
                                .font(.headline.bold())
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)

                            VStack(alignment: .leading, spacing: 12) {
                                Text("How do you feel now?")
                                    .font(.subheadline.weight(.semibold))

                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(MoodState.allCases) { mood in
                                            let isSelected = postMood == mood
                                            Button {
                                                postMood = mood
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
                                        }
                                    }
                                }

                                HStack {
                                    Text("Did this practice fit today?")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    ForEach(1...5, id: \.self) { star in
                                        Button {
                                            helpfulnessRating = star
                                        } label: {
                                            Image(systemName: star <= helpfulnessRating ? "star.fill" : "star")
                                                .foregroundStyle(star <= helpfulnessRating ? .yellow : .secondary)
                                        }
                                        .buttonStyle(.plain)
                                        .accessibilityLabel("Rate \(star) out of 5")
                                    }
                                }
                            }
                            .padding()
                            .background(AuraTheme.cardBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.borderSubtle, lineWidth: 1))
                            .padding(.horizontal)

                            if ageGroup.supportsFreeTextJournaling {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Optional Reflection")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                    TextField("A quick note for your future self...", text: $reflectionText, axis: .vertical)
                                        .lineLimit(2...4)
                                        .textFieldStyle(.roundedBorder)

                                    if !reflectionAnalysis.themes.isEmpty {
                                        HStack(spacing: 6) {
                                            ForEach(reflectionAnalysis.themes, id: \.self) { theme in
                                                Text(theme)
                                                    .font(.caption2.weight(.semibold))
                                                    .padding(.horizontal, 8)
                                                    .padding(.vertical, 4)
                                                    .background(AuraTheme.subtleSurface)
                                                    .foregroundStyle(AuraTheme.primaryGreen)
                                                    .clipShape(Capsule())
                                            }
                                        }
                                    }

                                    if reflectionAnalysis.showsHeavyDistressCue {
                                        VStack(alignment: .leading, spacing: 6) {
                                            Label("Support is Available", systemImage: "heart.circle.fill")
                                                .font(.caption.bold())
                                                .foregroundStyle(AuraTheme.primaryGreen)
                                            Text(AgeSafetyPolicy.supportiveCareGuidance)
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        }
                                        .padding(10)
                                        .background(AuraTheme.subtleSurface)
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                    }
                                }
                                .padding(.horizontal)
                            }

                            Button {
                                showPhotoOptions = true
                            } label: {
                                if let img = afterImage {
                                    Image(uiImage: img)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 96, height: 96)
                                        .clipShape(RoundedRectangle(cornerRadius: 14))
                                } else {
                                    Label("Capture Your After Glow", systemImage: "camera.fill")
                                        .font(.subheadline.bold())
                                        .padding()
                                        .background(AuraTheme.subtleSurface)
                                        .foregroundStyle(AuraTheme.primaryGreen)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                }
                            }
                        }
                        .transition(.opacity)
                    }

                    Button {
                        saveAndFinish()
                    } label: {
                        Text("Save to Moments")
                            .font(.headline.bold())
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(AuraTheme.deepCTA)
                            .clipShape(RoundedRectangle(cornerRadius: AuraTheme.buttonCornerRadius))
                    }
                    .padding(.horizontal, 36)
                    .padding(.bottom, 24)
                }
            }
        }
        .photoSourcePicker(isPresented: $showPhotoOptions, image: $afterImage)
        .onAppear {
            startCelebration()
        }
        .onDisappear {
            animationTask?.cancel()
            animationTask = nil
        }
    }

    private func startCelebration() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        progressValue = CGFloat(startPercentage)

        animationTask?.cancel()
        animationTask = Task { @MainActor in
            if disableMotion {
                progressValue = CGFloat(endPercentage)
                auraScale = 1.05
                showText = true
                return
            }

            try? await Task.sleep(nanoseconds: 350_000_000)
            guard !Task.isCancelled else { return }

            withAnimation(.easeInOut(duration: 1.6)) {
                progressValue = CGFloat(endPercentage)
            }
            withAnimation(.easeOut(duration: 1.6)) {
                auraScale = 1.08
            }

            try? await Task.sleep(nanoseconds: 500_000_000)
            guard !Task.isCancelled else { return }

            withAnimation(.spring()) {
                showText = true
                if endPercentage >= startPercentage && !reflectionAnalysis.showsHeavyDistressCue {
                    showConfetti = true
                }
            }
        }
    }

    private func saveAndFinish() {
        let now = Date()
        let beforeFilename = beforeImage.flatMap { imageStorage.saveImage($0) }
        let afterFilename = afterImage.flatMap { imageStorage.saveImage($0) }

        let cleanedReflection = ageGroup.supportsFreeTextJournaling
            ? reflectionText.trimmingCharacters(in: .whitespacesAndNewlines)
            : ""

        let analysis = NaturalLanguageReflectionAnalyzer.analyze(
            text: cleanedReflection,
            ageGroup: ageGroup,
            optInEnabled: profile?.optInReflectionInsights ?? false
        )

        let record = SessionRecord(
            practiceId: practice.id,
            practiceName: practice.name,
            startedAt: startedAt,
            endedAt: now,
            plannedDurationSeconds: plannedDurationSeconds,
            actualDurationSeconds: actualDurationSeconds,
            completed: true,
            preMood: preMood,
            postMood: postMood,
            helpfulnessRating: helpfulnessRating
        )
        modelContext.insert(record)

        routine?.markAttended(on: now)

        let moment = MomentEntry(
            title: routine?.title ?? practice.name,
            practiceId: practice.id,
            practiceName: practice.name,
            date: now,
            startTimeText: startedAt.shortTimeString,
            endTimeText: now.shortTimeString,
            durationMinutes: max(1, actualDurationSeconds / 60),
            beforePhotoFilename: beforeFilename,
            afterPhotoFilename: afterFilename,
            preMood: preMood,
            postMood: postMood,
            reflectionText: cleanedReflection.isEmpty ? nil : cleanedReflection,
            extractedThemes: analysis.themes
        )
        modelContext.insert(moment)
        try? modelContext.save()

        navigationState.selectedTab = 1
        onFinish()
    }

    private func motivationFor(progress: Double) -> String {
        if progress >= 1.0 { return "✨ Transcendent Harmony ✨\nEvery step this week brought calm." }
        if progress >= 0.8 { return "🌟 Luminous Spirit 🌟\nYour aura is shining bright." }
        if progress >= 0.6 { return "🌊 Flowing Vitality 🌊\nSteady balance is taking root." }
        if progress >= 0.4 { return "🪵 Deepening Roots 🪵\nYou found your quiet, steady ground." }
        return "🌱 Gentle Awakening 🌱\nA peaceful moment well spent."
    }
}
