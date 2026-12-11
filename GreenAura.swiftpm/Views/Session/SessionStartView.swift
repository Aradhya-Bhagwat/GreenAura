import SwiftUI

@MainActor
struct SessionStartView: View {
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion

    let practice: Practice
    var ageGroup: AgeGroup = .adult
    let durationMinutes: Int
    let soundscapeEnabled: Bool
    var initialShowGuidance: Bool = true
    let reduceMotionPreference: Bool
    var onCancelSession: () -> Void
    var onCompleteSession: (_ startedAt: Date, _ actualSeconds: Int) -> Void

    private enum VisualStage {
        case introGuide
        case fadingOutGuide
        case calmGap
        case musicVisual
    }

    @State private var audioManager = AudioManager()
    @State private var breathPhase: BreathPhase = .inhale
    @State private var cycleIndex: Int = 0
    @State private var isPaused = false
    @State private var showEndEarlyAlert = false
    @State private var timeRemaining: Int = 0
    @State private var sessionStartDate: Date = Date()
    @State private var visualStage: VisualStage = .introGuide
    @State private var guideOpacity: Double = 1.0
    @State private var ambientOpacity: Double = 0.0
    @State private var countdownTask: Task<Void, Never>?
    @State private var cadenceTask: Task<Void, Never>?
    @State private var transitionTask: Task<Void, Never>?

    private var disableMotion: Bool {
        systemReduceMotion || reduceMotionPreference
    }

    private var totalSeconds: Int {
        max(1, durationMinutes * 60)
    }

    private var elapsedSeconds: Int {
        max(0, totalSeconds - timeRemaining)
    }

    private var sessionProgress: Double {
        return min(1.0, Double(elapsedSeconds) / Double(totalSeconds))
    }

    var body: some View {
        ZStack {
            AuraTheme.sessionCanvas.ignoresSafeArea()

            VStack(spacing: 20) {
                HStack {
                    Button {
                        audioManager.toggleMute()
                    } label: {
                        Image(systemName: audioManager.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                            .font(.title3)
                            .foregroundStyle(.white.opacity(0.85))
                            .padding(12)
                            .background(Color.white.opacity(0.12))
                            .clipShape(Circle())
                    }
                    .accessibilityLabel(audioManager.isMuted ? "Unmute soundscape" : "Mute soundscape")

                    Spacer()

                    VStack(spacing: 2) {
                        Text(practice.name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.9))
                        Text(practice.category)
                            .font(.caption2)
                            .foregroundStyle(.mint.opacity(0.85))
                    }

                    Spacer()

                    Button {
                        showEndEarlyAlert = true
                    } label: {
                        Image(systemName: "xmark")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white.opacity(0.85))
                            .padding(12)
                            .background(Color.white.opacity(0.12))
                            .clipShape(Circle())
                    }
                    .accessibilityLabel("End session early")
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)

                ProgressView(value: sessionProgress)
                    .tint(.mint)
                    .padding(.horizontal, 32)
                    .accessibilityLabel("Session progress \(Int(sessionProgress * 100)) percent")

                Spacer()

                ZStack {
                    if visualStage == .introGuide || visualStage == .fadingOutGuide {
                        VStack(spacing: 18) {
                            PracticeArtworkView(
                                imageName: practice.imageName,
                                width: 176,
                                height: 246,
                                cornerRadius: 22
                            )

                            VStack(alignment: .leading, spacing: 10) {
                                Text("First \(max(1, 10 - elapsedSeconds))s Guide • \(currentBreathCue)")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.mint)
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .multilineTextAlignment(.center)

                                Text(practice.stepsText)
                                    .font(.callout)
                                    .foregroundStyle(.white.opacity(0.88))
                                    .multilineTextAlignment(.leading)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(16)
                                    .background(Color.white.opacity(0.08))
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                            .frame(maxWidth: 520)
                            .padding(.horizontal, 24)
                        }
                        .opacity(guideOpacity)
                    } else if visualStage == .musicVisual {
                        VStack(spacing: 22) {
                            BreathingAnimation(
                                cadence: practice.cadence,
                                phase: breathPhase,
                                cycleIndex: cycleIndex,
                                isPaused: isPaused,
                                reduceMotion: disableMotion,
                                imageName: nil
                            )

                            if soundscapeEnabled && !audioManager.isMuted && !isPaused {
                                SoundscapeWaveView(
                                    isPlaying: true,
                                    reduceMotion: disableMotion
                                )
                            }
                        }
                        .opacity(ambientOpacity)
                    }

                    if isPaused {
                        Text("Session Paused")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 8)
                            .background(Color.black.opacity(0.55))
                            .clipShape(Capsule())
                    }
                }

                Spacer()

                HStack(spacing: 16) {
                    Button {
                        togglePause()
                    } label: {
                        Label(isPaused ? "Resume" : "Pause", systemImage: isPaused ? "play.fill" : "pause.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 22)
                            .padding(.vertical, 12)
                            .background(Color.white.opacity(0.16))
                            .clipShape(Capsule())
                    }
                }
                .padding(.bottom, 26)
            }
            .auraAdaptiveContainer(maxWidth: 680)
        }
        .onAppear {
            startSession()
        }
        .onChange(of: elapsedSeconds) { _, newValue in
            if newValue >= 10 && visualStage == .introGuide {
                beginSmoothTransition()
            }
        }
        .onDisappear {
            cleanupSession()
        }
        .alert("End Session?", isPresented: $showEndEarlyAlert) {
            Button("Keep Breathing", role: .cancel) {}
            Button("Finish & Save Progress") {
                let elapsed = max(1, totalSeconds - timeRemaining)
                cleanupSession()
                onCompleteSession(sessionStartDate, elapsed)
            }
            Button("Exit Without Saving", role: .destructive) {
                cleanupSession()
                onCancelSession()
            }
        } message: {
            Text("It's always okay to stop whenever you feel ready.")
        }
    }

    private var currentBreathCue: String {
        if isPaused { return "Session Paused" }
        let cadence = practice.cadence
        if cadence.style == .alternateNostril {
            let side = cycleIndex.isMultiple(of: 2) ? "left" : "right"
            let opposite = cycleIndex.isMultiple(of: 2) ? "right" : "left"
            switch breathPhase {
            case .inhale: return "Inhale smoothly (\(side))"
            case .holdIn: return cadence.holdCue
            case .exhale: return "Exhale gently (\(opposite))"
            case .holdOut: return cadence.restCue
            }
        }
        switch breathPhase {
        case .inhale: return cadence.inhaleCue
        case .holdIn: return cadence.holdCue
        case .exhale: return cadence.exhaleCue
        case .holdOut: return cadence.restCue
        }
    }

    private func startSession() {
        sessionStartDate = Date()
        timeRemaining = totalSeconds
        visualStage = .introGuide
        guideOpacity = 1.0
        ambientOpacity = 0.0

        audioManager.onExternalPause = {
            if !isPaused {
                isPaused = true
                countdownTask?.cancel()
                cadenceTask?.cancel()
                countdownTask = nil
                cadenceTask = nil
            }
        }

        if soundscapeEnabled {
            audioManager.playSound(fileName: "homecoming-tranquilium")
        }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        startLoops()
    }

    private func togglePause() {
        isPaused.toggle()
        if isPaused {
            countdownTask?.cancel()
            cadenceTask?.cancel()
            countdownTask = nil
            cadenceTask = nil
            audioManager.pauseSound()
        } else {
            if soundscapeEnabled {
                if audioManager.isPlaying == false {
                    audioManager.resumeSound()
                }
            }
            startLoops()
        }
    }

    private func startLoops() {
        countdownTask?.cancel()
        countdownTask = Task { @MainActor in
            while !Task.isCancelled && timeRemaining > 0 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard !Task.isCancelled else { return }
                if timeRemaining > 0 {
                    timeRemaining -= 1
                }
            }
            guard !Task.isCancelled else { return }
            let completedSeconds = totalSeconds
            cleanupSession()
            onCompleteSession(sessionStartDate, completedSeconds)
        }

        cadenceTask?.cancel()
        cadenceTask = Task { @MainActor in
            let cadence = practice.cadence
            let allowHoldCues = ageGroup != .child
            while !Task.isCancelled {
                breathPhase = .inhale
                try? await Task.sleep(nanoseconds: UInt64(cadence.inhaleSeconds * 1_000_000_000))
                guard !Task.isCancelled else { return }

                if allowHoldCues && cadence.holdAfterInhaleSeconds > 0 {
                    breathPhase = .holdIn
                    try? await Task.sleep(nanoseconds: UInt64(cadence.holdAfterInhaleSeconds * 1_000_000_000))
                    guard !Task.isCancelled else { return }
                }

                breathPhase = .exhale
                try? await Task.sleep(nanoseconds: UInt64(cadence.exhaleSeconds * 1_000_000_000))
                guard !Task.isCancelled else { return }

                if allowHoldCues && cadence.holdAfterExhaleSeconds > 0 {
                    breathPhase = .holdOut
                    try? await Task.sleep(nanoseconds: UInt64(cadence.holdAfterExhaleSeconds * 1_000_000_000))
                    guard !Task.isCancelled else { return }
                }

                cycleIndex += 1
            }
        }
    }

    private func beginSmoothTransition() {
        guard visualStage == .introGuide else { return }
        visualStage = .fadingOutGuide
        transitionTask?.cancel()
        transitionTask = Task { @MainActor in
            let fadeDuration: Double = disableMotion ? 0.1 : 0.75
            withAnimation(.easeInOut(duration: fadeDuration)) {
                guideOpacity = 0.0
            }
            try? await Task.sleep(nanoseconds: UInt64(fadeDuration * 1_000_000_000))
            guard !Task.isCancelled else { return }

            visualStage = .calmGap
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            guard !Task.isCancelled else { return }

            visualStage = .musicVisual
            withAnimation(disableMotion ? nil : .easeInOut(duration: 0.85)) {
                ambientOpacity = 1.0
            }
        }
    }

    private func cleanupSession() {
        countdownTask?.cancel()
        cadenceTask?.cancel()
        transitionTask?.cancel()
        countdownTask = nil
        cadenceTask = nil
        transitionTask = nil
        audioManager.onExternalPause = nil
        audioManager.stopSound()
    }

    private func timeString(from totalSeconds: Int) -> String {
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

/// Gentle animated waveform displayed after the initial 10-second visual guide disappears while the calming soundscape plays.
private struct SoundscapeWaveView: View {
    let isPlaying: Bool
    let reduceMotion: Bool

    private let baseHeights: [CGFloat] = [10, 18, 28, 20, 34, 20, 28, 18, 10]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !isPlaying || reduceMotion)) { timeline in
            let phase = timeline.date.timeIntervalSinceReferenceDate * 2.2
            HStack(spacing: 6) {
                ForEach(0..<baseHeights.count, id: \.self) { index in
                    let offset = Double(index) * 0.65
                    let wave = (isPlaying && !reduceMotion)
                        ? (0.45 + 0.55 * abs(sin(phase + offset)))
                        : 0.45
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color.mint.opacity(0.90), AuraTheme.primaryGreen.opacity(0.65)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: 4, height: max(6, baseHeights[index] * wave))
                }
            }
            .frame(height: 38)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isPlaying ? "Calm soundscape playing" : "Calm soundscape paused")
    }
}
