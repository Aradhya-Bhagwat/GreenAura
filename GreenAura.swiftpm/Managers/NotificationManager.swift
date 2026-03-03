import Foundation
import UserNotifications

// Manages all app notifications and permissions
@MainActor
class NotificationManager: ObservableObject {
    static let shared = NotificationManager()
    
    // Requests notification permission using modern async/await
    func requestPermission() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])
        } catch {
            return false
        }
    }
    
    // Schedules alerts for a specific session
    func scheduleNotifications(for session: ScheduledSession) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["\(session.id)-30", "\(session.id)-5", "judge-now"])
        
        // Immediate welcome for the Judge
        if session.title == "Judge Session" {
            let alreadySent = UserDefaults.standard.bool(forKey: "judgeNotificationSent")
            if !alreadySent {
                let content = UNMutableNotificationContent()
                content.title = "Green Aura: Welcome!"
                content.body = "Your session is ready. Tap to find your flow."
                content.sound = .default
                
                // Use a minimal 1-second delay for immediate impact
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
                let request = UNNotificationRequest(identifier: "judge-now", content: content, trigger: trigger)
                UNUserNotificationCenter.current().add(request)
                UserDefaults.standard.set(true, forKey: "judgeNotificationSent")
            }
            return
        }
        
        // Standard intervals for user sessions
        let intervals = [(-30, "30 mins"), (-5, "5 mins")]
        for (minutes, label) in intervals {
            let triggerDate = Calendar.current.date(byAdding: .minute, value: minutes, to: session.date) ?? session.date
            guard triggerDate > Date() else { continue }
            
            let content = UNMutableNotificationContent()
            content.title = "Green Aura: \(session.title)"
            content.body = "Your session starts in \(label). Ready to find your flow?"
            content.sound = .default
            
            let comps = Calendar.current.dateComponents([.hour, .minute], from: triggerDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: session.type == .repetitive)
            center.add(UNNotificationRequest(identifier: "\(session.id)\(minutes)", content: content, trigger: trigger))
        }
    }
}
