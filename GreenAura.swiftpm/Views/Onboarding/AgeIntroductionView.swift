import SwiftUI

@MainActor
struct AgeIntroductionView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    let ageGroup: AgeGroup
    var onBack: () -> Void
    var onContinue: () -> Void

    private var headline: String {
        switch ageGroup {
        case .child: return "Welcome, Young Nature Explorer!"
        case .teen: return "Your Calm Space, On Your Terms"
        case .adult: return "A Thoughtful Companion for Daily Balance"
        }
    }

    private var subtitle: String {
        switch ageGroup {
        case .child:
            return "GreenAura is a cozy place to take gentle breaths, slow down, and say hello to nature—together with a parent or guardian."
        case .teen:
            return "Between classes, exams, activities, and screens, GreenAura gives you short, practical pauses to reset and focus."
        case .adult:
            return "Whether navigating workdays, caregiving, or busy schedules, GreenAura helps you build steady mindfulness habits."
        }
    }

    private var previewImageName: String {
        switch ageGroup {
        case .child: return "img_talking_plants"
        case .teen: return "img_brahmari"
        case .adult: return "img_heartfulness"
        }
    }

    private var highlights: [(icon: String, title: String, detail: String)] {
        switch ageGroup {
        case .child:
            return [
                ("wind", "Gentle 2–5 Minute Breaths", "Easy, playful breathing and listening exercises with no intense breath holds."),
                ("leaf.fill", "Nature Friend Time", "Sit beside a plant or tree and practice calm breathing with nature."),
                ("figure.and.child.holdinghands", "Parent or Guardian Setup", "Next, a grown-up helps review privacy and comfort settings—no free-text journaling needed.")
            ]
        case .teen:
            return [
                ("book.closed.fill", "School & Study Reset", "Short breathing pauses before exams, homework, or sleep to quiet mental noise."),
                ("slider.horizontal.3", "Respectful & Optional", "Mood check-ins and reflections are always optional—use what helps, skip what doesn't."),
                ("sparkles", "Build Your Blend", "Notice which calming or energizing practices help you feel steadier over the week.")
            ]
        case .adult:
            return [
                ("briefcase.fill", "Designed for Real Schedules", "Flexible 3 to 20 minute sessions tailored around workdays, caregiving, or quiet evenings."),
                ("heart.text.square", "Mindful Self-Care", "Combine traditional practices like Heartfulness, Brahmari, and Anulom Vilom with nature grounding."),
                ("chart.line.uptrend.xyaxis", "On-Device Wellness Insights", "Track personal patterns and Before/After Moments privately on your device.")
            ]
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    Button(action: onBack) {
                        Image(systemName: "chevron.left")
                            .padding(10)
                            .background(AuraTheme.subtleSurface)
                            .clipShape(Circle())
                    }
                    .foregroundStyle(.primary)
                    .accessibilityLabel("Back to age selection")

                    Spacer()

                    Text("\(ageGroup.displayName) • \(ageGroup.ageRangeLabel)")
                        .font(.caption.bold())
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(AuraTheme.subtleSurface)
                        .foregroundStyle(AuraTheme.primaryGreen)
                        .clipShape(Capsule())
                }

                if horizontalSizeClass == .regular {
                    HStack(alignment: .center, spacing: 24) {
                        PracticeArtworkView(
                            imageName: previewImageName,
                            width: 190,
                            height: 266,
                            cornerRadius: 20
                        )

                        VStack(alignment: .leading, spacing: 10) {
                            Text(headline)
                                .font(.title2.bold())
                            Text(subtitle)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding()
                    .auraCardStyle(cornerRadius: 22)
                } else {
                    PracticeArtworkView(
                        imageName: previewImageName,
                        height: 360,
                        cornerRadius: 20
                    )

                    VStack(alignment: .leading, spacing: 8) {
                        Text(headline)
                            .font(.title2.bold())
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                VStack(spacing: 12) {
                    ForEach(highlights, id: \.title) { item in
                        HStack(alignment: .top, spacing: 14) {
                            Image(systemName: item.icon)
                                .font(.title3)
                                .foregroundStyle(AuraTheme.primaryGreen)
                                .frame(width: 28)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.title)
                                    .font(.subheadline.bold())
                                Text(item.detail)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(AuraTheme.cardBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.borderSubtle, lineWidth: 1))
                    }
                }

                Text(AgeSafetyPolicy.nonClinicalDisclaimer)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(AuraTheme.subtleSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                Button(action: onContinue) {
                    Text("Review Privacy & Consent")
                        .font(.headline.bold())
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(AuraTheme.deepCTA)
                        .clipShape(RoundedRectangle(cornerRadius: AuraTheme.buttonCornerRadius))
                }
            }
            .padding(24)
            .auraAdaptiveContainer(maxWidth: 920)
        }
    }
}
