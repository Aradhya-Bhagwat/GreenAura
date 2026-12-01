import SwiftUI

enum BreathPhase: Sendable {
    case inhale
    case holdIn
    case exhale
    case holdOut
}

/// Technique-specific breathing visualizer driven by `BreathingCadence` and current breath phase.
struct BreathingAnimation: View {
    let cadence: BreathingCadence
    let phase: BreathPhase
    let cycleIndex: Int
    let isPaused: Bool
    let reduceMotion: Bool

    private var targetScale: CGFloat {
        if reduceMotion || isPaused { return 1.0 }
        switch phase {
        case .inhale, .holdIn:
            return cadence.style == .energizingPulse ? 1.18 : 1.32
        case .exhale, .holdOut:
            return cadence.style == .energizingPulse ? 0.90 : 0.82
        }
    }

    private var phaseAnimationDuration: Double {
        switch phase {
        case .inhale: return max(0.4, cadence.inhaleSeconds)
        case .holdIn: return max(0.3, cadence.holdAfterInhaleSeconds)
        case .exhale: return max(0.4, cadence.exhaleSeconds)
        case .holdOut: return max(0.3, cadence.holdAfterExhaleSeconds)
        }
    }

    private var primaryColor: Color {
        switch cadence.style {
        case .heartGlow: return .mint
        case .natureDialogue: return .green
        case .beeHum: return Color(red: 0.35, green: 0.82, blue: 0.65)
        case .energizingPulse: return Color(red: 0.92, green: 0.65, blue: 0.25)
        case .alternateNostril: return .teal
        }
    }

    var body: some View {
        ZStack {
            // Outer atmospheric glow
            Circle()
                .fill(
                    RadialGradient(
                        colors: [primaryColor.opacity(0.35), .clear],
                        center: .center,
                        startRadius: 8,
                        endRadius: 145
                    )
                )
                .frame(width: 290, height: 290)
                .scaleEffect(targetScale)
                .blur(radius: phase == .inhale || phase == .holdIn ? 34 : 18)

            // Technique-specific ring geometry
            switch cadence.style {
            case .alternateNostril:
                alternateNostrilRings
            case .beeHum:
                beeHumRings
            case .heartGlow:
                heartGlowRings
            case .natureDialogue:
                natureDialogueRings
            case .energizingPulse:
                energizingRings
            }

            // Center orb
            Circle()
                .fill(
                    LinearGradient(
                        colors: [primaryColor.opacity(0.65), .green.opacity(0.35)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 126, height: 126)
                .scaleEffect(reduceMotion ? 1.0 : (phase == .inhale || phase == .holdIn ? 1.12 : 0.88))
                .overlay(Circle().stroke(Color.white.opacity(0.25), lineWidth: 1))
                .shadow(color: primaryColor.opacity(0.4), radius: 18)

            centerIcon
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: phaseAnimationDuration), value: phase)
        .accessibilityHidden(true)
    }

    private var centerIcon: some View {
        Group {
            switch cadence.style {
            case .heartGlow:
                Image(systemName: "heart.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(.white.opacity(0.85))
            case .natureDialogue:
                Image(systemName: "leaf.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(.white.opacity(0.85))
            case .beeHum:
                Image(systemName: "waveform")
                    .font(.system(size: 28))
                    .foregroundStyle(.white.opacity(0.85))
            case .energizingPulse:
                Image(systemName: "flame.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(.white.opacity(0.85))
            case .alternateNostril:
                Image(systemName: cycleIndex.isMultiple(of: 2) ? "arrow.left.circle" : "arrow.right.circle")
                    .font(.system(size: 30))
                    .foregroundStyle(.white.opacity(0.85))
            }
        }
    }

    private var heartGlowRings: some View {
        ForEach(0..<3, id: \.self) { index in
            Circle()
                .stroke(primaryColor.opacity(0.45 - Double(index) * 0.1), lineWidth: 2)
                .frame(width: CGFloat(154 + index * 38))
                .scaleEffect(targetScale * 0.94)
        }
    }

    private var natureDialogueRings: some View {
        ForEach(0..<3, id: \.self) { index in
            RoundedRectangle(cornerRadius: 90)
                .stroke(primaryColor.opacity(0.48 - Double(index) * 0.1), lineWidth: 2)
                .frame(width: CGFloat(155 + index * 36), height: CGFloat(155 + index * 36))
                .rotationEffect(.degrees(reduceMotion ? 0 : (phase == .inhale ? Double(index * 18) : Double(-index * 12))))
                .scaleEffect(targetScale * 0.92)
        }
    }

    private var beeHumRings: some View {
        ForEach(0..<4, id: \.self) { index in
            Circle()
                .stroke(
                    primaryColor.opacity(phase == .exhale ? 0.65 - Double(index) * 0.12 : 0.25),
                    style: StrokeStyle(lineWidth: phase == .exhale ? 2.5 : 1.5, dash: [6, 4])
                )
                .frame(width: CGFloat(145 + index * 34))
                .scaleEffect(targetScale * 0.95)
        }
    }

    private var energizingRings: some View {
        ForEach(0..<2, id: \.self) { index in
            Circle()
                .stroke(primaryColor.opacity(0.6 - Double(index) * 0.2), lineWidth: 3)
                .frame(width: CGFloat(152 + index * 42))
                .scaleEffect(targetScale)
        }
    }

    private var alternateNostrilRings: some View {
        let isLeftActive = cycleIndex.isMultiple(of: 2)
        return ZStack {
            Circle()
                .trim(from: 0.25, to: 0.75)
                .stroke(primaryColor.opacity(isLeftActive ? 0.85 : 0.2), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .frame(width: 210, height: 210)
                .scaleEffect(targetScale * 0.94)

            Circle()
                .trim(from: 0.75, to: 1.0)
                .stroke(primaryColor.opacity(!isLeftActive ? 0.85 : 0.2), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .frame(width: 210, height: 210)
                .scaleEffect(targetScale * 0.94)

            Circle()
                .trim(from: 0.0, to: 0.25)
                .stroke(primaryColor.opacity(!isLeftActive ? 0.85 : 0.2), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .frame(width: 210, height: 210)
                .scaleEffect(targetScale * 0.94)
        }
    }
}
