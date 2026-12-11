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
    var imageName: String? = nil

    private var isExpanding: Bool {
        phase == .inhale || phase == .holdIn
    }

    private var targetScale: CGFloat {
        if reduceMotion || isPaused { return 1.0 }
        switch phase {
        case .inhale, .holdIn:
            return cadence.style == .energizingPulse ? 1.18 : 1.32
        case .exhale, .holdOut:
            return cadence.style == .energizingPulse ? 0.90 : 0.80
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
            // Outer atmospheric halo
            Circle()
                .fill(
                    RadialGradient(
                        colors: [primaryColor.opacity(isExpanding ? 0.38 : 0.20), .clear],
                        center: .center,
                        startRadius: 8,
                        endRadius: 150
                    )
                )
                .frame(width: 296, height: 296)
                .scaleEffect(targetScale)
                .blur(radius: isExpanding ? 34 : 18)

            // Technique-specific geometry
            switch cadence.style {
            case .alternateNostril:
                alternateNostrilRings
            case .beeHum:
                beeHumRipples
            case .heartGlow:
                heartGlowHalos
            case .natureDialogue:
                natureBotanicalPetals
            case .energizingPulse:
                energizingRings
            }

            // Center orb / practice illustration animation
            if let imageName {
                Image(imageName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 124, height: 152)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(Color.white.opacity(0.28), lineWidth: 1.5)
                    )
                    .scaleEffect(reduceMotion || isPaused ? 1.0 : (isExpanding ? 1.12 : 0.90))
                    .shadow(color: primaryColor.opacity(0.42), radius: 18)
            } else {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [primaryColor.opacity(0.70), .green.opacity(0.38)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 124, height: 124)
                    .scaleEffect(reduceMotion || isPaused ? 1.0 : (isExpanding ? 1.12 : 0.88))
                    .overlay(Circle().stroke(Color.white.opacity(0.28), lineWidth: 1))
                    .shadow(color: primaryColor.opacity(0.42), radius: 18)

                centerIcon
            }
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
                    .foregroundStyle(.white.opacity(0.9))
            case .natureDialogue:
                Image(systemName: "leaf.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(.white.opacity(0.9))
            case .beeHum:
                Image(systemName: phase == .exhale ? "waveform.circle.fill" : "waveform")
                    .font(.system(size: 30))
                    .foregroundStyle(.white.opacity(0.9))
            case .energizingPulse:
                Image(systemName: "sun.max.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(.white.opacity(0.9))
            case .alternateNostril:
                Image(systemName: cycleIndex.isMultiple(of: 2) ? "arrow.left.circle.fill" : "arrow.right.circle.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(.white.opacity(0.9))
            }
        }
    }

    private var heartGlowHalos: some View {
        ForEach(0..<3, id: \.self) { index in
            Circle()
                .fill(primaryColor.opacity(0.10 - Double(index) * 0.02))
                .overlay(
                    Circle()
                        .stroke(primaryColor.opacity(0.45 - Double(index) * 0.1), lineWidth: 2)
                )
                .frame(width: CGFloat(154 + index * 38))
                .scaleEffect(targetScale * 0.94)
        }
    }

    private var natureBotanicalPetals: some View {
        ZStack {
            ForEach(0..<4, id: \.self) { index in
                RoundedRectangle(cornerRadius: 48)
                    .stroke(primaryColor.opacity(0.46 - Double(index) * 0.08), lineWidth: 2)
                    .frame(width: CGFloat(154 + index * 28), height: CGFloat(154 + index * 28))
                    .rotationEffect(
                        .degrees(
                            reduceMotion || isPaused
                                ? Double(index * 15)
                                : (isExpanding ? Double(index * 22 + 12) : Double(index * 10 - 8))
                        )
                    )
                    .scaleEffect(targetScale * 0.92)
            }
        }
    }

    private var beeHumRipples: some View {
        ForEach(0..<4, id: \.self) { index in
            let isHummingExhale = phase == .exhale
            Circle()
                .stroke(
                    primaryColor.opacity(isHummingExhale ? 0.72 - Double(index) * 0.14 : 0.25),
                    style: StrokeStyle(
                        lineWidth: isHummingExhale ? 3.0 : 1.5,
                        dash: isHummingExhale ? [8, 4] : [3, 6]
                    )
                )
                .frame(width: CGFloat(145 + index * 36))
                .scaleEffect(reduceMotion || isPaused ? 1.0 : (isHummingExhale ? 1.18 : 0.92))
        }
    }

    private var energizingRings: some View {
        ForEach(0..<3, id: \.self) { index in
            Circle()
                .stroke(primaryColor.opacity(0.62 - Double(index) * 0.16), lineWidth: 3)
                .frame(width: CGFloat(148 + index * 34))
                .scaleEffect(targetScale)
        }
    }

    private var alternateNostrilRings: some View {
        let isLeftActive = cycleIndex.isMultiple(of: 2)
        return ZStack {
            Circle()
                .trim(from: 0.25, to: 0.75)
                .stroke(primaryColor.opacity(isLeftActive ? 0.90 : 0.20), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .frame(width: 212, height: 212)
                .scaleEffect(targetScale * 0.94)

            Circle()
                .trim(from: 0.75, to: 1.0)
                .stroke(primaryColor.opacity(!isLeftActive ? 0.90 : 0.20), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .frame(width: 212, height: 212)
                .scaleEffect(targetScale * 0.94)

            Circle()
                .trim(from: 0.0, to: 0.25)
                .stroke(primaryColor.opacity(!isLeftActive ? 0.90 : 0.20), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .frame(width: 212, height: 212)
                .scaleEffect(targetScale * 0.94)
        }
    }
}
