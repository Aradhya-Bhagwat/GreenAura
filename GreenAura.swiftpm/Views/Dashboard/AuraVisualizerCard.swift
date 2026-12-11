import SwiftUI

/// Renders the user's Aura figure surrounded by a proportional 1/N green aura glow and segmented ring.
@MainActor
struct AuraGlowFigureView: View {
    let gender: GenderOption
    let percentage: Double
    var stepCount: Int = 5
    var size: CGFloat = 176
    var reduceMotion: Bool = false

    @State private var isBreathing = false
    @State private var isRippling = false
    @State private var orbitRotation: Double = 0

    private var clamped: Double {
        min(max(percentage, 0.0), 1.0)
    }

    private var safeSteps: Int {
        max(1, stepCount)
    }

    private var filledSegments: Int {
        min(safeSteps, max(0, Int((clamped * Double(safeSteps)).rounded())))
    }

    private var isCompleteAura: Bool {
        clamped >= 0.999
    }

    var body: some View {
        let glowIntensity = clamped
        let ringDiameter = size * 0.90
        let outerGlowSize = size * (0.76 + CGFloat(glowIntensity) * 0.56)
        let figureWidth = size * 0.66
        let pulseScale: CGFloat = (reduceMotion || glowIntensity <= 0) ? 1.0 : (isBreathing ? (isCompleteAura ? 1.08 : 1.04) : 0.96)

        ZStack {
            if glowIntensity > 0 {
                // Radiating outward breath-wave aura ripple
                if !reduceMotion {
                    Circle()
                        .stroke(
                            AuraTheme.auraGradient,
                            lineWidth: isCompleteAura ? 2.5 : 1.8
                        )
                        .frame(width: ringDiameter * 0.85, height: ringDiameter * 0.85)
                        .scaleEffect(isRippling ? (isCompleteAura ? 1.38 : 1.26) : 0.82)
                        .opacity(isRippling ? 0.0 : (0.18 + glowIntensity * 0.36))
                }

                // Full-week radiant emerald outer glow at 100%
                if isCompleteAura {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color.mint.opacity(0.50),
                                    AuraTheme.primaryGreen.opacity(0.32),
                                    .clear
                                ],
                                center: .center,
                                startRadius: ringDiameter * 0.22,
                                endRadius: outerGlowSize * 0.76
                            )
                        )
                        .frame(width: outerGlowSize * 1.28, height: outerGlowSize * 1.28)
                        .scaleEffect(pulseScale)
                        .blur(radius: 24)
                }

                // Proportional glowing aura field scaling smoothly 0% -> 100%
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                AuraTheme.primaryGreen.opacity(0.18 + glowIntensity * 0.54),
                                Color.mint.opacity(glowIntensity * 0.34),
                                .clear
                            ],
                            center: .center,
                            startRadius: 8,
                            endRadius: outerGlowSize * 0.58
                        )
                    )
                    .frame(width: outerGlowSize, height: outerGlowSize)
                    .scaleEffect(pulseScale)
                    .blur(radius: 12 + CGFloat(glowIntensity) * 14)

                // Gently rotating luminous shimmer halo
                Circle()
                    .trim(from: 0.0, to: max(0.08, glowIntensity))
                    .stroke(
                        AngularGradient(
                            colors: [
                                AuraTheme.primaryGreen.opacity(0.15),
                                Color.mint.opacity(0.75),
                                AuraTheme.primaryGreen,
                                Color.mint.opacity(0.25)
                            ],
                            center: .center
                        ),
                        style: StrokeStyle(lineWidth: isCompleteAura ? 8 : 5, lineCap: .round)
                    )
                    .frame(width: ringDiameter + 12, height: ringDiameter + 12)
                    .rotationEffect(.degrees(reduceMotion ? -90 : orbitRotation - 90))
                    .opacity(0.35 + glowIntensity * 0.55)
                    .blur(radius: isCompleteAura ? 2.5 : 1.5)
            }

            // Segmented weekly progress ring around the figure (joins seamlessly at 100%)
            ZStack {
                let gapFraction: Double = safeSteps > 1 && !isCompleteAura ? 0.025 : 0.0
                let sliceSpan = 1.0 / Double(safeSteps)

                ForEach(0..<safeSteps, id: \.self) { index in
                    let startTrim = Double(index) * sliceSpan + gapFraction / 2.0
                    let endTrim = Double(index + 1) * sliceSpan - gapFraction / 2.0
                    let isLit = index < filledSegments

                    Circle()
                        .trim(from: startTrim, to: max(startTrim, endTrim))
                        .stroke(
                            isLit
                                ? AnyShapeStyle(AuraTheme.auraGradient)
                                : AnyShapeStyle(Color.gray.opacity(0.18)),
                            style: StrokeStyle(lineWidth: isCompleteAura ? 6.5 : (isLit ? 5.5 : 3.5), lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .shadow(color: isLit ? AuraTheme.primaryGreen.opacity(isCompleteAura ? 0.65 : 0.42) : .clear, radius: isCompleteAura ? 10 : 5)
                }
            }
            .frame(width: ringDiameter, height: ringDiameter)

            if let imageName = gender.auraImageName {
                Image(imageName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: figureWidth, height: figureWidth * 1.15)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .shadow(color: glowIntensity > 0 ? AuraTheme.primaryGreen.opacity(glowIntensity * 0.40) : .clear, radius: 14)
            } else {
                Image(systemName: isCompleteAura ? "leaf.circle.fill" : "leaf.circle")
                    .resizable()
                    .scaledToFit()
                    .frame(width: figureWidth * 0.85, height: figureWidth * 0.85)
                    .foregroundStyle(glowIntensity > 0 ? AnyShapeStyle(AuraTheme.auraGradient) : AnyShapeStyle(AuraTheme.primaryGreen.opacity(0.45)))
            }
        }
        .frame(width: size, height: size)
        .animation(reduceMotion ? nil : .spring(response: 0.75, dampingFraction: 0.82), value: clamped)
        .onAppear {
            startAmbientAnimations()
        }
        .onChange(of: reduceMotion) { _, newValue in
            if newValue {
                isBreathing = false
                isRippling = false
                orbitRotation = 0
            } else {
                startAmbientAnimations()
            }
        }
    }

    private func startAmbientAnimations() {
        guard !reduceMotion else { return }
        withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) {
            isBreathing = true
        }
        withAnimation(.easeOut(duration: 2.8).repeatForever(autoreverses: false)) {
            isRippling = true
        }
        withAnimation(.linear(duration: 12.0).repeatForever(autoreverses: false)) {
            orbitRotation = 360
        }
    }
}

@MainActor
struct AuraVisualizerCard: View {
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion

    let gender: GenderOption
    let progress: WeeklyProgressSummary
    let auraPercentage: Double
    let motivationText: String
    var reduceMotionPreference: Bool = false
    var onInfoTap: () -> Void

    private var disableMotion: Bool {
        systemReduceMotion || reduceMotionPreference
    }

    private var stepDenominator: Int {
        progress.scheduledCount > 0 ? progress.scheduledCount : 5
    }

    private var completedSteps: Int {
        if progress.scheduledCount > 0 {
            return progress.attendedScheduledCount
        }
        return min(5, progress.totalCompletedThisWeek)
    }

    private var progressCaption: String {
        let pct = Int((min(max(auraPercentage, 0), 1) * 100).rounded())
        if progress.scheduledCount > 0 {
            return "\(pct)% Green Aura • \(progress.attendedScheduledCount) of \(progress.scheduledCount) sessions this week"
        }
        if progress.totalCompletedThisWeek > 0 {
            return "\(pct)% Green Aura • \(completedSteps) of 5 sessions this week"
        }
        return "0% Green Aura • 0 of \(stepDenominator) sessions this week"
    }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("My Aura")
                    .font(.headline)
                Button(action: onInfoTap) {
                    Image(systemName: "info.circle")
                        .foregroundStyle(AuraTheme.primaryGreen)
                        .font(.subheadline)
                }
                .accessibilityLabel("How My Aura green glow works")

                Spacer()

                if auraPercentage >= 0.999 {
                    Label("Connected with Nature", systemImage: "sparkles")
                        .font(.caption2.bold())
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(AuraTheme.primaryGreen.opacity(0.16))
                        .foregroundStyle(AuraTheme.primaryGreen)
                        .clipShape(Capsule())
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            AuraGlowFigureView(
                gender: gender,
                percentage: auraPercentage,
                stepCount: stepDenominator,
                size: 178,
                reduceMotion: disableMotion
            )
            .accessibilityHidden(true)

            VStack(spacing: 8) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.gray.opacity(0.15))
                            .frame(height: 10)

                        Capsule()
                            .fill(AuraTheme.auraGradient)
                            .frame(
                                width: max(0, geo.size.width * CGFloat(min(max(auraPercentage, 0), 1))),
                                height: 10
                            )
                            .animation(disableMotion ? nil : .easeInOut(duration: 1.0), value: auraPercentage)
                    }
                }
                .frame(height: 10)

                Text(progressCaption)
                    .font(.system(.caption, design: .rounded).bold())
                    .foregroundStyle(AuraTheme.primaryGreen)
                    .multilineTextAlignment(.center)
            }

            Text(motivationText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(AuraTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: AuraTheme.cardCornerRadius))
        .overlay(RoundedRectangle(cornerRadius: AuraTheme.cardCornerRadius).stroke(AuraTheme.borderSubtle, lineWidth: 1))
        .accessibilityElement(children: .contain)
        .accessibilityValue(progressCaption)
    }
}
