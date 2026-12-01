import SwiftUI

@MainActor
struct QuickBreathingSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let ageGroup: AgeGroup
    var reduceMotionPreference: Bool = false

    @State private var remainingSeconds: Int = 60
    @State private var isInhalePhase: Bool = true
    @State private var isCompleted: Bool = false
    @State private var timerTask: Task<Void, Never>?

    private var disableMotion: Bool {
        reduceMotion || reduceMotionPreference
    }

    var body: some View {
        ZStack {
            AuraTheme.sessionCanvas.ignoresSafeArea()

            VStack(spacing: 28) {
                HStack {
                    Spacer()
                    Button {
                        timerTask?.cancel()
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .padding(12)
                            .background(Color.white.opacity(0.14))
                            .clipShape(Circle())
                    }
                    .accessibilityLabel("Close quick breathing")
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)

                Spacer()

                Text(ageGroup == .child ? "1-Minute Belly Breath" : "1-Minute Reset")
                    .font(.headline)
                    .foregroundStyle(.white.opacity(0.8))

                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [.green.opacity(0.35), .clear],
                                center: .center,
                                startRadius: 10,
                                endRadius: 130
                            )
                        )
                        .frame(width: 250, height: 250)
                        .scaleEffect(disableMotion ? 1.0 : (isInhalePhase ? 1.25 : 0.85))

                    Circle()
                        .fill(AuraTheme.auraGradient.opacity(0.65))
                        .frame(width: 130, height: 130)
                        .scaleEffect(disableMotion ? 1.0 : (isInhalePhase ? 1.15 : 0.85))
                }
                .animation(disableMotion ? nil : .easeInOut(duration: 4.0), value: isInhalePhase)
                .accessibilityHidden(true)

                if isCompleted {
                    VStack(spacing: 10) {
                        Text("Nice steady pause 🌿")
                            .font(.title3.bold())
                            .foregroundStyle(.white)
                        Text("Take that calm feeling back into your day.")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.75))
                    }
                } else {
                    Text(isInhalePhase ? "Breathe In Slowly..." : "Breathe Out Gently...")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(.white)

                    Text("\(remainingSeconds)s")
                        .font(.system(.title3, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.75))
                }

                Spacer()

                if isCompleted {
                    Button {
                        dismiss()
                    } label: {
                        Text("Done")
                            .font(.headline.bold())
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(AuraTheme.deepCTA)
                            .clipShape(RoundedRectangle(cornerRadius: AuraTheme.buttonCornerRadius))
                    }
                    .padding(.horizontal, 40)
                    .padding(.bottom, 32)
                }
            }
        }
        .onAppear {
            startQuickBreath()
        }
        .onDisappear {
            timerTask?.cancel()
            timerTask = nil
        }
    }

    private func startQuickBreath() {
        timerTask?.cancel()
        timerTask = Task { @MainActor in
            var phaseElapsed = 0
            while !Task.isCancelled && remainingSeconds > 0 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard !Task.isCancelled else { return }
                remainingSeconds -= 1
                phaseElapsed += 1
                if phaseElapsed >= 4 {
                    phaseElapsed = 0
                    isInhalePhase.toggle()
                }
            }
            guard !Task.isCancelled else { return }
            isCompleted = true
        }
    }
}
