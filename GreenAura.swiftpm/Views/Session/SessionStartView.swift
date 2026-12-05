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

    @State private var audioManager = AudioManager()
    @State private var breathPhase: BreathPhase = .inhale
    @State private var cycleIndex: Int = 0
    @State private var isPaused = false
    @State private var showGuidanceSteps = true
    @State private var showEndEarlyAlert = false
    @State private var timeRemaining: Int = 0
    @State private var sessionStartDate: Date = Date()
    @State private var countdownTask: Task<Void, Never>?
    @State private var cadenceTask: Task<Void, Never>?

    private var disableMotion: Bool {
        systemReduceMotion || reduceMotionPreference
    }

    private var totalSeconds: Int {
        max(1, durationMinutes * 60)
    }

    private var sessionProgress: Double {
        let elapsed = max(0, totalSeconds - timeRemaining)
        return min(1.0, Double(elapsed) / Double(totalSeconds))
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

                BreathingAnimation(
                    cadence: practice.cadence,
                    phase: breathPhase,
                    cycleIndex: cycleIndex,
                    isPaused: isPaused,
                    reduceMotion: disableMotion
                )

                VStack(spacing: 8) {
                    Text(currentBreathCue)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)

                    if showGuidanceSteps {
                        Text(currentGuidedStep)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.70))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 36)
                    }
                }

                Text(timeString(from: timeRemaining))
                    .font(.system(size: 36, weight: .light, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.92))
                    .accessibilityLabel("Time remaining \(timeString(from: timeRemaining))")

                Spacer()

                VStack(spacing: 12) {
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

                        Button {
                            showGuidanceSteps.toggle()
                        } label: {
                            Label(showGuidanceSteps ? "Hide Guide" : "Show Guide", systemImage: "text.bubble")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.9))
                                .padding(.horizontal, 18)
                                .padding(.vertical, 12)
                                .background(Color.white.opacity(0.10))
                                .clipShape(Capsule())
                        }
                    }

                    Text("Breathe comfortably • Pause or stop anytime")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.45))
                }
                .padding(.bottom, 26)
            }
        }
        .onAppear {
            startSession()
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

    private var currentGuidedStep: String {
        let lines = practice.stepsText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !lines.isEmpty else { return practice.tagline }
        return lines[cycleIndex % lines.count]
    }

    private func startSession() {
        showGuidanceSteps = initialShowGuidance
        sessionStartDate = Date()
        timeRemaining = totalSeconds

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

    private func cleanupSession() {
        countdownTask?.cancel()
        cadenceTask?.cancel()
        countdownTask = nil
        cadenceTask = nil
        audioManager.onExternalPause = nil
        audioManager.stopSound()
    }

    private func timeString(from totalSeconds: Int) -> String {
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}
