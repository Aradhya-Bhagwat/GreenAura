import SwiftUI

@MainActor
struct WeeklyRhythmStrip: View {
    let weekDates: [Date]
    let statusProvider: (Date) -> SessionStatus?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Weekly Progress")
                .font(.headline)
                .padding(.horizontal)

            HStack(spacing: 8) {
                ForEach(weekDates, id: \.self) { date in
                    CalendarDay(date: date, status: statusProvider(date))
                }
            }
            .padding(.horizontal)
        }
    }
}
