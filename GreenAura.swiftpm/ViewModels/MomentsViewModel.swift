import Foundation
import Observation
import SwiftData

struct MomentDateSection: Identifiable {
    let id: String
    let dateTitle: String
    let moments: [MomentEntry]
}

struct MomentsProgressSummary: Sendable, Equatable {
    let totalSessions: Int
    let totalMinutes: Int
    let practicesExploredCount: Int
    let totalMomentsCaptured: Int
    let extraSessionsCount: Int
    let encouragingMessage: String
}

@Observable
@MainActor
final class MomentsViewModel {
    func availableCategories(from moments: [MomentEntry]) -> [String] {
        Array(Set(moments.map(\.categoryName))).sorted()
    }

    func filteredMoments(from moments: [MomentEntry], selectedCategory: String?) -> [MomentEntry] {
        guard let selectedCategory else { return moments }
        return moments.filter { $0.categoryName == selectedCategory }
    }

    /// Groups moments chronologically into clear date-wise sections ("Today", "Yesterday", or full date).
    func groupByDate(_ moments: [MomentEntry], now: Date = Date()) -> [MomentDateSection] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: moments) { $0.date.dayKey }

        return grouped.keys.sorted(by: >).compactMap { key in
            guard let items = grouped[key]?.sorted(by: { $0.date > $1.date }),
                  let firstDate = items.first?.date else { return nil }

            let title: String
            if calendar.isDate(firstDate, inSameDayAs: now) {
                title = "Today"
            } else if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
                      calendar.isDate(firstDate, inSameDayAs: yesterday) {
                title = "Yesterday"
            } else {
                title = firstDate.longDateString
            }

            return MomentDateSection(id: key, dateTitle: title, moments: items)
        }
    }

    func progressSummary(
        records: [SessionRecord],
        moments: [MomentEntry],
        ageGroup: AgeGroup
    ) -> MomentsProgressSummary {
        let completed = records.filter(\.completed)
        let sessionMinutes = completed.reduce(0) { $0 + max(1, $1.actualDurationSeconds / 60) }
        let totalSessions = max(completed.count, moments.count)
        let totalMinutes = completed.isEmpty
            ? moments.reduce(0) { $0 + max(1, $1.durationMinutes) }
            : sessionMinutes

        let exploredCount = Set(
            completed.map(\.practiceId) + moments.map(\.practiceId)
        ).count
        let extraSessionsCount = moments.filter(\.isExtraActivity).count

        let message: String
        if totalSessions == 0 {
            message = ageGroup == .child
                ? "Every calm breath grows a new leaf on your branch."
                : "Your timeline fills naturally with each mindful pause—at your own pace."
        } else if extraSessionsCount > 0 {
            message = "You've gathered \(totalMinutes) mindful minutes, including \(extraSessionsCount) extra \(extraSessionsCount == 1 ? "session" : "sessions") beyond your decided schedule!"
        } else if totalSessions < 3 {
            message = "You've taken \(totalSessions) mindful \(totalSessions == 1 ? "pause" : "pauses")—a calm start."
        } else {
            message = "You've gathered \(totalMinutes) mindful minutes across \(exploredCount) \(exploredCount == 1 ? "practice" : "practices")."
        }

        return MomentsProgressSummary(
            totalSessions: totalSessions,
            totalMinutes: totalMinutes,
            practicesExploredCount: exploredCount,
            totalMomentsCaptured: moments.count,
            extraSessionsCount: extraSessionsCount,
            encouragingMessage: message
        )
    }

    func deleteMoment(
        _ moment: MomentEntry,
        modelContext: ModelContext,
        imageStorage: ImageStorageService
    ) {
        imageStorage.deleteImage(named: moment.beforePhotoFilename)
        imageStorage.deleteImage(named: moment.afterPhotoFilename)
        modelContext.delete(moment)
        try? modelContext.save()
    }
}
