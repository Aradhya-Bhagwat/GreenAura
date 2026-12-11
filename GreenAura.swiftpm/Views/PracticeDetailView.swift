import SwiftData
import SwiftUI

@MainActor
struct PracticeDetailView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    let practice: Practice
    var recommendationReason: String? = nil

    @Query private var profiles: [UserProfile]
    @State private var showSessionFlow = false

    private var isPad: Bool { horizontalSizeClass == .regular }
    private var ageGroup: AgeGroup { profiles.first?.ageGroup ?? .adult }

    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if isPad {
                        HStack(alignment: .top, spacing: 24) {
                            PracticeArtworkView(
                                imageName: practice.imageName,
                                width: 250,
                                height: 350,
                                cornerRadius: 20
                            )

                            VStack(alignment: .leading, spacing: 14) {
                                headerMetaContent

                                VStack(alignment: .leading, spacing: 8) {
                                    Label("The Essence", systemImage: "leaf.fill")
                                        .font(.headline)
                                        .foregroundStyle(.secondary)
                                    Text(practice.displayDescription(for: ageGroup))
                                        .font(.body)
                                        .lineSpacing(5)
                                        .foregroundStyle(.primary.opacity(0.88))
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(24)
                        .auraCardStyle(cornerRadius: 24)
                    } else {
                        PracticeArtworkView(
                            imageName: practice.imageName,
                            height: 380,
                            cornerRadius: 22
                        )
                    }

                    VStack(alignment: .leading, spacing: 22) {
                        if !isPad {
                            headerMetaContent

                            VStack(alignment: .leading, spacing: 10) {
                                Label("The Essence", systemImage: "leaf.fill")
                                    .font(.headline)
                                    .foregroundStyle(.secondary)
                                Text(practice.displayDescription(for: ageGroup))
                                    .font(.body)
                                    .lineSpacing(6)
                                    .foregroundStyle(.primary.opacity(0.88))
                            }
                        }

                        if ageGroup != .child {
                            VStack(alignment: .leading, spacing: 10) {
                                Label("Origin & Meaning", systemImage: "book.closed.fill")
                                    .font(.headline)
                                    .foregroundStyle(.secondary)
                                Text(practice.originAndMeaning)
                                    .font(.subheadline)
                                    .lineSpacing(5)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            Label("Emotional & Mind-Body Benefits", systemImage: "heart.text.square.fill")
                                .font(.headline)
                                .foregroundStyle(.secondary)

                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(practice.emotionalBenefits, id: \.self) { benefit in
                                    HStack(alignment: .top, spacing: 10) {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.subheadline)
                                            .foregroundStyle(AuraTheme.primaryGreen)
                                        Text(benefit)
                                            .font(.subheadline)
                                            .foregroundStyle(.primary.opacity(0.88))
                                    }
                                }
                            }
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(AuraTheme.subtleSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 15))
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            Label("Rhythm & Best Time", systemImage: "clock.fill")
                                .font(.headline)
                                .foregroundStyle(.secondary)

                            VStack(alignment: .leading, spacing: 6) {
                                Text(practice.breathCycleSummary)
                                    .font(.subheadline.bold())
                                    .foregroundStyle(AuraTheme.primaryGreen)
                                Text(practice.bestTimeGuidance)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(AuraTheme.subtleSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 15))
                        }

                        Divider()

                        VStack(alignment: .leading, spacing: 10) {
                            Label("Step-by-Step Guide", systemImage: "person.fill.checkmark")
                                .font(.headline)
                                .foregroundStyle(.secondary)
                            Text(practice.stepsText)
                                .font(isPad ? .title3 : .body)
                                .lineSpacing(6)
                                .padding()
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(AuraTheme.subtleSurface)
                                .clipShape(RoundedRectangle(cornerRadius: 15))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 15)
                                        .stroke(AuraTheme.borderSubtle, lineWidth: 1)
                                )
                        }

                        Spacer(minLength: 90)
                    }
                    .padding(isPad ? 28 : 20)
                    .auraCardStyle(cornerRadius: 24)
                }
                .padding(.horizontal, isPad ? 24 : 16)
                .padding(.top, 12)
                .auraAdaptiveContainer(maxWidth: 780)
            }

            if practice.requiresTeenOrAdult && ageGroup == .child {
                HStack(spacing: 8) {
                    Image(systemName: "shield.lefthalf.filled")
                    Text("Designed for Ages 13+ — Try Gentle Practices on Your Dashboard")
                        .font(.subheadline.weight(.semibold))
                }
                .foregroundStyle(.orange)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .padding(.horizontal, 16)
                .background(AuraTheme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: AuraTheme.buttonCornerRadius))
                .overlay(
                    RoundedRectangle(cornerRadius: AuraTheme.buttonCornerRadius)
                        .stroke(Color.orange.opacity(0.45), lineWidth: 1)
                )
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
                .auraAdaptiveContainer(maxWidth: 640)
            } else {
                Button {
                    showSessionFlow = true
                } label: {
                    Label("Start \(practice.name)", systemImage: "play.fill")
                        .font(.headline.bold())
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(AuraTheme.deepCTA)
                        .clipShape(RoundedRectangle(cornerRadius: AuraTheme.buttonCornerRadius))
                        .shadow(color: .black.opacity(0.16), radius: 10, y: 4)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
                .auraAdaptiveContainer(maxWidth: 640)
            }
        }
        .background(AuraTheme.background)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $showSessionFlow) {
            SessionCoordinatorView(
                initialPractice: practice,
                routine: nil
            )
        }
    }

    @ViewBuilder
    private var headerMetaContent: some View {
        HStack(spacing: 10) {
            Text(practice.category.uppercased())
                .font(.caption.bold())
                .tracking(2)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(AuraTheme.primaryGreen.opacity(0.14))
                .foregroundStyle(AuraTheme.primaryGreen)
                .clipShape(RoundedRectangle(cornerRadius: 8))

            if practice.requiresTeenOrAdult && ageGroup == .child {
                Label("Best for Ages 13+", systemImage: "shield.lefthalf.filled")
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.orange.opacity(0.15))
                    .foregroundStyle(.orange)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }

        Text(practice.name)
            .font(isPad ? .largeTitle.bold() : .title.bold())

        if let recommendationReason, !recommendationReason.isEmpty {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "sparkles")
                    .foregroundStyle(AuraTheme.primaryGreen)
                Text(recommendationReason)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AuraTheme.subtleSurface)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }
}
