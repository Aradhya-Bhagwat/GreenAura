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
    var weeklyTotalSteps: Int = 5
    var isExtraQuickActivity: Bool = false
    var onFinish: () -> Void

    @State private var afterImage: UIImage?
    @State private var postMood: MoodState?
    @State private var helpfulnessFeedback: SessionHelpfulnessFeedback? = nil
    @State private var durationFeedback: DurationFeedback? = nil
    @State private var interestedInSimilar: Bool? = nil
    @State private var selectedReflectionTags: Set<PredefinedReflectionTag> = []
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

                    AuraGlowFigureView(
                        gender: gender,
                        percentage: Double(progressValue),
                        stepCount: max(1, weeklyTotalSteps),
                        size: 184,
                        reduceMotion: disableMotion
                    )
                    .scaleEffect(auraScale)
                    .padding(.top, 12)

                    VStack(spacing: 10) {
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.gray.opacity(0.15))
                                .frame(width: 280, height: 14)

                            Capsule()
                                .fill(AuraTheme.auraGradient)
                                .frame(width: max(0, 280 * min(max(progressValue, 0), 1)), height: 14)
                        }

                        if isExtraQuickActivity {
                            Text("Extra Mindful Moment • Beyond Scheduled Plan")
                                .font(.system(.subheadline, design: .rounded).bold())
                                .foregroundStyle(AuraTheme.primaryGreen)
                        } else if progressValue >= 0.999 {
                            Text("100% Full Green Aura • Connected with Nature")
                                .font(.system(.subheadline, design: .rounded).bold())
                                .foregroundStyle(AuraTheme.primaryGreen)
                        } else {
                            let pctText = "\(Int((progressValue * 100).rounded()))%"
                            let gainedPct = max(0, Int(((endPercentage - startPercentage) * 100).rounded()))
                            if gainedPct > 0 {
                                Text("\(pctText) Weekly Green Aura (+\(gainedPct)% this session)")
                                    .font(.system(.subheadline, design: .rounded).bold())
                                    .foregroundStyle(AuraTheme.primaryGreen)
                            } else {
                                Text("\(pctText) Weekly Green Aura")
                                    .font(.system(.subheadline, design: .rounded).bold())
                                    .foregroundStyle(AuraTheme.primaryGreen)
                            }
                        }
                    }

                    if showText {
                        VStack(spacing: 16) {
                            Text(motivationFor(progress: Double(progressValue)))
                                .font(.headline.bold())
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)

                            VStack(alignment: .leading, spacing: 14) {
                                Text("How do you feel now?")
                                    .font(.subheadline.weight(.semibold))

                                LazyVGrid(
                                    columns: [
                                        GridItem(.flexible(), spacing: 8),
                                        GridItem(.flexible(), spacing: 8)
                                    ],
                                    spacing: 8
                                ) {
                                    ForEach(MoodState.allCases) { mood in
                                        let isSelected = postMood == mood
                                        Button {
                                            postMood = isSelected ? nil : mood
                                        } label: {
                                            HStack(spacing: 6) {
                                                Text(mood.emoji)
                                                Text(mood.title)
                                                    .font(.caption.weight(.medium))
                                                    .lineLimit(2)
                                                    .multilineTextAlignment(.leading)
                                            }
                                            .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 6)
                                            .background(isSelected ? AuraTheme.primaryGreen : AuraTheme.subtleSurface)
                                            .foregroundStyle(isSelected ? .white : .primary)
                                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        }
                                        .buttonStyle(.plain)
                                        .accessibilityLabel(mood.title)
                                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                                    }

                                    let isUnsure = postMood == nil
                                    Button {
                                        postMood = nil
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: "minus.circle")
                                                .font(.caption)
                                            Text("Prefer not to say")
                                                .font(.caption.weight(.medium))
                                                .lineLimit(2)
                                        }
                                        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(isUnsure ? AuraTheme.subtleSurface : AuraTheme.background)
                                        .foregroundStyle(.secondary)
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .stroke(isUnsure ? AuraTheme.primaryGreen.opacity(0.45) : AuraTheme.borderSubtle, lineWidth: 1)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Prefer not to say")
                                }

                                Divider()

                                VStack(alignment: .leading, spacing: 10) {
                                    Text("Did this practice fit today? (Optional)")
                                        .font(.subheadline.weight(.semibold))

                                    LazyVGrid(
                                        columns: [
                                            GridItem(.flexible(), spacing: 8),
                                            GridItem(.flexible(), spacing: 8),
                                            GridItem(.flexible(), spacing: 8)
                                        ],
                                        spacing: 8
                                    ) {
                                        ForEach(SessionHelpfulnessFeedback.allCases) { item in
                                            let isSelected = helpfulnessFeedback == item
                                            Button {
                                                helpfulnessFeedback = isSelected ? nil : item
                                            } label: {
                                                Text(item.title)
                                                    .font(.caption.weight(.semibold))
                                                    .lineLimit(2)
                                                    .multilineTextAlignment(.center)
                                                    .frame(maxWidth: .infinity, minHeight: 46)
                                                    .padding(.horizontal, 6)
                                                    .background(isSelected ? AuraTheme.primaryGreen : AuraTheme.subtleSurface)
                                                    .foregroundStyle(isSelected ? .white : .primary)
                                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                            }
                                            .buttonStyle(.plain)
                                            .accessibilityLabel(item.title)
                                            .accessibilityAddTraits(isSelected ? .isSelected : [])
                                        }
                                    }

                                    Text("Session duration felt")
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(.secondary)
                                        .padding(.top, 2)

                                    LazyVGrid(
                                        columns: [
                                            GridItem(.flexible(), spacing: 8),
                                            GridItem(.flexible(), spacing: 8),
                                            GridItem(.flexible(), spacing: 8)
                                        ],
                                        spacing: 8
                                    ) {
                                        ForEach(DurationFeedback.allCases) { item in
                                            let isSelected = durationFeedback == item
                                            Button {
                                                durationFeedback = isSelected ? nil : item
                                            } label: {
                                                Text(item.title)
                                                    .font(.caption.weight(.semibold))
                                                    .lineLimit(1)
                                                    .frame(maxWidth: .infinity, minHeight: 42)
                                                    .padding(.horizontal, 6)
                                                    .background(isSelected ? AuraTheme.primaryGreen.opacity(0.20) : AuraTheme.subtleSurface)
                                                    .foregroundStyle(isSelected ? AuraTheme.primaryGreen : .secondary)
                                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                            .stroke(isSelected ? AuraTheme.primaryGreen : .clear, lineWidth: 1)
                                                    )
                                            }
                                            .buttonStyle(.plain)
                                            .accessibilityLabel(item.title)
                                            .accessibilityAddTraits(isSelected ? .isSelected : [])
                                        }
                                    }

                                    Button {
                                        interestedInSimilar = (interestedInSimilar == true) ? nil : true
                                    } label: {
                                        HStack(spacing: 8) {
                                            Image(systemName: interestedInSimilar == true ? "hand.thumbsup.fill" : "hand.thumbsup")
                                            Text("Recommend more practices like this")
                                                .font(.caption.weight(.semibold))
                                            Spacer()
                                            Image(systemName: interestedInSimilar == true ? "checkmark.circle.fill" : "circle")
                                        }
                                        .frame(maxWidth: .infinity, minHeight: 42)
                                        .padding(.horizontal, 12)
                                        .background(interestedInSimilar == true ? AuraTheme.primaryGreen.opacity(0.16) : AuraTheme.subtleSurface)
                                        .foregroundStyle(interestedInSimilar == true ? AuraTheme.primaryGreen : .secondary)
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Recommend more practices like this")
                                    .accessibilityAddTraits(interestedInSimilar == true ? .isSelected : [])
                                }
                            }
                            .padding()
                            .background(AuraTheme.cardBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.borderSubtle, lineWidth: 1))
                            .padding(.horizontal)

                            // Predefined age-appropriate reflection tags (safe for all ages, including children)
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Quick Reflection (Optional)")
                                    .font(.subheadline.weight(.semibold))

                                LazyVGrid(
                                    columns: [
                                        GridItem(.flexible(), spacing: 8),
                                        GridItem(.flexible(), spacing: 8)
                                    ],
                                    spacing: 8
                                ) {
                                    ForEach(PredefinedReflectionTag.options(for: ageGroup)) { tag in
                                        let label = tag.label(for: ageGroup)
                                        let isSelected = selectedReflectionTags.contains(tag)
                                        Button {
                                            if isSelected {
                                                selectedReflectionTags.remove(tag)
                                            } else {
                                                selectedReflectionTags.insert(tag)
                                            }
                                        } label: {
                                            Text(label)
                                                .font(.caption.weight(.medium))
                                                .multilineTextAlignment(.center)
                                                .lineLimit(2)
                                                .frame(maxWidth: .infinity, minHeight: 54, maxHeight: .infinity)
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 8)
                                                .background(isSelected ? AuraTheme.primaryGreen : AuraTheme.subtleSurface)
                                                .foregroundStyle(isSelected ? .white : .primary)
                                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        }
                                        .buttonStyle(.plain)
                                        .accessibilityLabel(label)
                                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                                    }
                                }
                            }
                            .padding()
                            .background(AuraTheme.cardBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.borderSubtle, lineWidth: 1))
                            .padding(.horizontal)

                            if ageGroup.supportsFreeTextJournaling {
                                VStack(alignment: .leading, spacing: 10) {
                                    Text("Optional Reflection")
                                        .font(.subheadline.weight(.semibold))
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
                                .padding()
                                .auraCardStyle(cornerRadius: 16)
                                .padding(.horizontal)
                            }

                            Button {
                                showPhotoOptions = true
                            } label: {
                                if let img = afterImage {
                                    HStack(spacing: 12) {
                                        Image(uiImage: img)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 64, height: 64)
                                            .clipShape(RoundedRectangle(cornerRadius: 12))
                                        Text("After-Session Photo Ready ✓")
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(AuraTheme.primaryGreen)
                                        Spacer()
                                        Text("Change")
                                            .font(.caption.weight(.medium))
                                            .foregroundStyle(.secondary)
                                    }
                                    .padding()
                                    .auraCardStyle(cornerRadius: 16)
                                } else {
                                    Label("Capture Your After Glow (Optional)", systemImage: "camera.fill")
                                        .font(.subheadline.weight(.semibold))
                                        .frame(maxWidth: .infinity)
                                        .padding()
                                        .background(AuraTheme.cardBackground)
                                        .foregroundStyle(AuraTheme.primaryGreen)
                                        .clipShape(RoundedRectangle(cornerRadius: 16))
                                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.borderSubtle, lineWidth: 1))
                                }
                            }
                            .padding(.horizontal)
                            .accessibilityLabel("Capture optional after-session photo")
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
                .auraAdaptiveContainer(maxWidth: 680)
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
            helpfulnessFeedback: helpfulnessFeedback,
            durationFeedback: durationFeedback,
            interestedInSimilar: interestedInSimilar,
            isExtraActivity: isExtraQuickActivity
        )
        modelContext.insert(record)

        if !isExtraQuickActivity {
            routine?.markAttended(on: now)
        }

        let reflectionTagLabels = selectedReflectionTags
            .sorted { $0.rawValue < $1.rawValue }
            .map { $0.label(for: ageGroup) }

        let moment = MomentEntry(
            title: isExtraQuickActivity ? "Extra: \(practice.name)" : (routine?.title ?? practice.name),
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
            predefinedReflections: reflectionTagLabels,
            reflectionText: cleanedReflection.isEmpty ? nil : cleanedReflection,
            extractedThemes: analysis.themes,
            isExtraActivity: isExtraQuickActivity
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
