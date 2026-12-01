import SwiftData
import SwiftUI

@MainActor
struct PracticeDetailView: View {
    let practice: Practice
    var recommendationReason: String? = nil

    @Query private var profiles: [UserProfile]
    @State private var showSessionFlow = false

    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    private var ageGroup: AgeGroup { profiles.first?.ageGroup ?? .adult }

    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Image(practice.imageName)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(height: isPad ? 520 : 380)
                        .frame(maxWidth: .infinity)
                        .clipped()

                    VStack(alignment: .leading, spacing: 22) {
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
                            .font(isPad ? .system(size: 44, weight: .bold) : .system(size: 34, weight: .bold))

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

                        VStack(alignment: .leading, spacing: 10) {
                            Label("The Essence", systemImage: "leaf.fill")
                                .font(.headline)
                                .foregroundStyle(.secondary)
                            Text(practice.displayDescription(for: ageGroup))
                                .font(isPad ? .title3 : .body)
                                .lineSpacing(6)
                                .foregroundStyle(.primary.opacity(0.88))
                        }

                        Divider()

                        VStack(alignment: .leading, spacing: 10) {
                            Label("The Practice", systemImage: "person.fill.checkmark")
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

                        Spacer(minLength: 100)
                    }
                    .padding(isPad ? 40 : 24)
                    .background(AuraTheme.background)
                    .clipShape(
                        UnevenRoundedRectangle(
                            topLeadingRadius: 28,
                            bottomLeadingRadius: 0,
                            bottomTrailingRadius: 0,
                            topTrailingRadius: 28
                        )
                    )
                    .offset(y: -28)
                }
            }
            .ignoresSafeArea(edges: .top)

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
        }
        .background(AuraTheme.background)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $showSessionFlow) {
            SessionCoordinatorView(
                initialPractice: practice,
                routine: nil,
                startPercentage: 0.0,
                endPercentage: 0.0
            )
        }
    }
}
