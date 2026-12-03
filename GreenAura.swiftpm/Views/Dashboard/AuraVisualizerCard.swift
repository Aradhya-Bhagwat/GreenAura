import SwiftUI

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

    private var progressCaption: String {
        if progress.scheduledCount > 0 {
            return "\(progress.attendedScheduledCount) of \(progress.scheduledCount) planned this week • \(Int(auraPercentage * 100))%"
        }
        if progress.totalCompletedThisWeek > 0 {
            let noun = progress.totalCompletedThisWeek == 1 ? "session" : "sessions"
            return "\(progress.totalCompletedThisWeek) mindful \(noun) • \(progress.totalMinutesThisWeek) min this week"
        }
        return "Complete a session to grow your weekly Aura"
    }

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Text("My Aura")
                    .font(.headline)
                Button(action: onInfoTap) {
                    Image(systemName: "info.circle")
                        .foregroundStyle(AuraTheme.primaryGreen)
                        .font(.subheadline)
                }
                .accessibilityLabel("How Aura Resonance is calculated")
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            ZStack {
                let effectiveScale = disableMotion ? 1.0 : (0.85 + (auraPercentage * 0.30))
                Circle()
                    .fill(AuraTheme.primaryGreen.opacity(0.16 + (auraPercentage * 0.34)))
                    .frame(width: 196)
                    .blur(radius: 18 + (CGFloat(auraPercentage) * 16))
                    .scaleEffect(effectiveScale)

                if let imageName = gender.auraImageName {
                    Image(imageName)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 136)
                } else {
                    Image(systemName: "leaf.circle.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 118, height: 118)
                        .foregroundStyle(AuraTheme.auraGradient)
                }
            }
            .frame(height: 170)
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
        .background(AuraTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: AuraTheme.cardCornerRadius))
        .overlay(RoundedRectangle(cornerRadius: AuraTheme.cardCornerRadius).stroke(AuraTheme.borderSubtle, lineWidth: 1))
        .accessibilityElement(children: .contain)
        .accessibilityValue(progressCaption)
    }
}
