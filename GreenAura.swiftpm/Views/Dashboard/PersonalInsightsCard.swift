import SwiftUI

@MainActor
struct PersonalInsightsCard: View {
    let insights: WellnessInsightsSummary

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Personal Wellness Insights", systemImage: "chart.line.uptrend.xyaxis")
                    .font(.headline)
                Spacer()
            }

            HStack(spacing: 12) {
                InsightStatTile(
                    value: "\(insights.completedSessionsCount)",
                    label: "Sessions"
                )
                InsightStatTile(
                    value: "\(insights.totalMindfulMinutes)m",
                    label: "Mindful Time"
                )
                InsightStatTile(
                    value: insights.favoritePracticeName ?? "—",
                    label: "Top Practice"
                )
            }

            if let shiftText = insights.positiveShiftRateText {
                Text(shiftText)
                    .font(.subheadline)
                    .foregroundStyle(AuraTheme.primaryGreen)
            } else {
                Text("Complete check-ins before and after sessions to see how different practices support your calm.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text(insights.engineModeLabel)
                .font(.caption2)
                .foregroundStyle(.secondary)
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
                .minimumScaleFactor(0.8)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(AuraTheme.subtleSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
