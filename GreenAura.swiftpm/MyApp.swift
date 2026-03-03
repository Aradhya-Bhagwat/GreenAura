import SwiftUI
import UserNotifications

@main
struct GreenAuraApp: App {
    @StateObject private var delegate = NotificationDelegate()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .onAppear {
                    UNUserNotificationCenter.current().delegate = delegate
                }
        }
    }
}

class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate, ObservableObject {
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound, .badge])
    }
}
