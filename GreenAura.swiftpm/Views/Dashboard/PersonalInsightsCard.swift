import SwiftUI

@MainActor
struct PersonalInsightsCard: View {
    let insights: WellnessInsightsSummary

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Personalised Insights", systemImage: "chart.line.uptrend.xyaxis")
                .font(.headline)

            if insights.completedSessionsCount == 0 {
                VStack(alignment: .leading, spacing: 8) {
                    Text("No sessions logged yet")
                        .font(.subheadline.weight(.semibold))
                    Text("Once you complete a breathing or nature session, your mindful minutes, favourite categories, and weekly consistency will appear here.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AuraTheme.subtleSurface)
                .clipShape(RoundedRectangle(cornerRadius: 14))
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    InsightStatTile(
                        value: "\(insights.completedSessionsCount)",
                        label: "Total Sessions"
                    )
                    InsightStatTile(
                        value: "\(insights.weeklyMinutes)m",
                        label: "This Week"
                    )
                    InsightStatTile(
                        value: insights.favoritePracticeName ?? "—",
                        label: "Favourite"
                    )
                }

                VStack(alignment: .leading, spacing: 6) {
                    Label(insights.consistencyText, systemImage: "calendar")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if let categories = insights.preferredCategoriesText {
                        Label("Preferred categories: \(categories)", systemImage: "leaf")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if let shiftText = insights.positiveShiftRateText {
                        Label(shiftText, systemImage: "sparkles")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(AuraTheme.primaryGreen)
                    }
                }
            }
        }
        .padding()
        .background(AuraTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: AuraTheme.cardCornerRadius))
        .overlay(RoundedRectangle(cornerRadius: AuraTheme.cardCornerRadius).stroke(AuraTheme.borderSubtle, lineWidth: 1))
        .padding(.horizontal)
    }
}

private struct InsightStatTile: View {
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.subheadline.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(10)
        .background(AuraTheme.subtleSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
