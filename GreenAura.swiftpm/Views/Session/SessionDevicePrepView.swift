import SwiftUI

/// Pre-session mindfulness reminder displayed after Meditation Information and before the active timer starts.
@MainActor
struct SessionDevicePrepView: View {
    let practice: Practice
    let ageGroup: AgeGroup
    let durationMinutes: Int
    var onBack: () -> Void
    var onBegin: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .padding(12)
                        .background(AuraTheme.subtleSurface)
                        .clipShape(Circle())
                }
                .foregroundStyle(.primary)
                .accessibilityLabel("Back to meditation information")

                Spacer()

                Text("Get Comfortable")
                    .font(.headline)

                Spacer()

                Spacer().frame(width: 40)
            }
            .padding(.horizontal)
            .padding(.top, 12)
            .auraAdaptiveContainer(maxWidth: 640)

            ScrollView {
                VStack(spacing: 22) {
                    PracticeArtworkView(
                        imageName: practice.imageName,
                        width: 170,
                        height: 238,
                        cornerRadius: 20
                    )

                    VStack(spacing: 8) {
                        Text(ageGroup == .child ? "Set Your Device Down" : "Keep Your Device Aside")
                            .font(.title2.bold())
                            .multilineTextAlignment(.center)

                        Text("\(practice.name) • \(durationMinutes) min")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AuraTheme.primaryGreen)
                    }

                    VStack(spacing: 12) {
                        prepCard(
                            icon: "iphone.slash",
                            title: ageGroup == .child ? "Rest Your Screen Nearby" : "Put Your Device Somewhere Else",
                            detail: ageGroup == .child
                                ? "Place your device safely beside you so you do not need to look at the screen."
                                : "Set your device down out of reach and let your eyes soften or close—no need to watch the screen."
                        )

                        prepCard(
                            icon: "eye.slash",
                            title: "Focus Only on Your Meditation",
                            detail: "Follow your breath and the soundscape naturally without checking notifications or watching a timer."
                        )

                        prepCard(
                            icon: "10.circle",
                            title: "10-Second Starting Guide",
                            detail: "The screen will show the animated guide and brief instructions only for the first 10 seconds to help you settle in, then hide text guides automatically."
                        )
                    }
                }
                .padding(24)
                .auraAdaptiveContainer(maxWidth: 640)
            }

            Button(action: onBegin) {
                Label("Begin \(practice.name)", systemImage: "play.fill")
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(AuraTheme.deepCTA)
                    .clipShape(RoundedRectangle(cornerRadius: AuraTheme.buttonCornerRadius))
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 20)
            .auraAdaptiveContainer(maxWidth: 520)
        }
        .background(AuraTheme.background.ignoresSafeArea())
    }

    private func prepCard(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(AuraTheme.primaryGreen)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.bold())
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .auraCardStyle(cornerRadius: 16)
    }
}
