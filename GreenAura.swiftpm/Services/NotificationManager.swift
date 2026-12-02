import Foundation
import Observation
import UserNotifications

@Observable
@MainActor
final class NotificationManager {
    var authorizationStatus: UNAuthorizationStatus = .notDetermined

    /// Prevents `UNUserNotificationCenter.current()` crashes when running inside unbundled test harnesses.
    private var notificationCenter: UNUserNotificationCenter? {
        guard Bundle.main.bundleIdentifier != nil else { return nil }
        return UNUserNotificationCenter.current()
    }

    func refreshAuthorizationStatus() async {
        guard let center = notificationCenter else { return }
        let settings = await center.notificationSettings()
        authorizationStatus = settings.authorizationStatus
    }

    func requestPermission() async -> Bool {
        guard let center = notificationCenter else { return false }
        do {
            let granted = try await center
                .requestAuthorization(options: [.alert, .badge, .sound])
            await refreshAuthorizationStatus()
            return granted
        } catch {
            GreenAuraLog.notifications.error("Notification auth error: \(error.localizedDescription)")
            await refreshAuthorizationStatus()
            return false
        }
    }

    func scheduleNotifications(for routine: ScheduledRoutine) {
        guard let center = notificationCenter else { return }
        cancelNotifications(for: routine.id)
        guard routine.isActive else { return }

        let calendar = Calendar.current
        let intervals: [(minutesOffset: Int, label: String)] = [(-15, "15 mins"), (0, "now")]

        if routine.scheduleType == .oneTime {
            for (offset, label) in intervals {
                guard let triggerDate = calendar.date(byAdding: .minute, value: offset, to: routine.scheduledDate),
                      triggerDate > Date() else { continue }
                let comps = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: triggerDate)
                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                let request = makeRequest(
                    identifier: "\(routine.id.uuidString)-one-\(offset)",
                    routine: routine,
                    label: label,
                    trigger: trigger
                )
                center.add(request) { error in
                    if let error {
                        GreenAuraLog.notifications.error("Failed adding one-time notification: \(error.localizedDescription)")
                    }
                }
            }
            return
        }

        // Weekday-accurate recurring notifications.
        let validWeekdays = routine.repeatWeekdays.filter { (1...7).contains($0) }
        guard !validWeekdays.isEmpty else { return }

        for (offset, label) in intervals {
            let baseTime = calendar.date(byAdding: .minute, value: offset, to: routine.scheduledDate) ?? routine.scheduledDate
            let timeComps = calendar.dateComponents([.hour, .minute], from: baseTime)
            let dayShift = shiftedDayDelta(original: routine.scheduledDate, offsetDate: baseTime, calendar: calendar)

            for weekday in validWeekdays {
                let adjustedWeekday = wrapWeekday(weekday + dayShift)
                var comps = DateComponents()
                comps.weekday = adjustedWeekday
                comps.hour = timeComps.hour
                comps.minute = timeComps.minute

                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
                let request = makeRequest(
                    identifier: "\(routine.id.uuidString)-w\(weekday)-\(offset)",
                    routine: routine,
                    label: label,
                    trigger: trigger
                )
                center.add(request) { error in
                    if let error {
                        GreenAuraLog.notifications.error("Failed adding weekly notification: \(error.localizedDescription)")
                    }
                }
            }
        }
    }

    func cancelNotifications(for routineID: UUID) {
        guard let center = notificationCenter else { return }
        let prefix = routineID.uuidString
        Task {
            let requests = await center.pendingNotificationRequests()
            let matching = requests.map(\.identifier).filter { $0.hasPrefix(prefix) }
            if !matching.isEmpty {
                center.removePendingNotificationRequests(withIdentifiers: matching)
            }
        }
    }

    func rescheduleAll(routines: [ScheduledRoutine]) {
        for routine in routines where routine.isActive {
            scheduleNotifications(for: routine)
        }
    }

    func cancelAllNotifications() {
        notificationCenter?.removeAllPendingNotificationRequests()
    }

    private func makeRequest(
        identifier: String,
        routine: ScheduledRoutine,
        label: String,
        trigger: UNNotificationTrigger
    ) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = "GreenAura: \(routine.title)"
        content.body = label == "now"
            ? "Time for a gentle pause when you're ready."
            : "Your session begins in \(label)."
        content.sound = .default
        return UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
    }

    private func shiftedDayDelta(original: Date, offsetDate: Date, calendar: Calendar) -> Int {
        let origDay = calendar.startOfDay(for: original)
        let newDay = calendar.startOfDay(for: offsetDate)
        return calendar.dateComponents([.day], from: origDay, to: newDay).day ?? 0
    }

    private func wrapWeekday(_ raw: Int) -> Int {
        let mod = ((raw - 1) % 7 + 7) % 7
        return mod + 1
    }
}
