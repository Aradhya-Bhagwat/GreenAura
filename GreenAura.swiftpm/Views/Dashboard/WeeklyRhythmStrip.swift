import SwiftUI

@MainActor
struct WeeklyRhythmStrip: View {
    let weekDates: [Date]
    let statusProvider: (Date) -> SessionStatus?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Weekly Progress")
                    .font(.headline)
                Spacer()
                HStack(spacing: 10) {
                    legendItem(color: .green, label: "Done")
                    legendItem(color: .yellow, label: "Planned")
                    legendItem(color: .orange.opacity(0.75), label: "Earlier")
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal)

            HStack(spacing: 8) {
                ForEach(weekDates, id: \.self) { date in
                    CalendarDay(date: date, status: statusProvider(date))
                }
            }
            .padding(.horizontal)
        }
    }

    private func legendItem(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            Text(label)
        }
    }
}
