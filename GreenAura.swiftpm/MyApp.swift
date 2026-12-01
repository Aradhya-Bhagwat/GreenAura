import SwiftData
import SwiftUI
import UserNotifications

@main
struct GreenAuraApp: App {
    @State private var delegate = NotificationDelegate()
    @State private var navigationState = AppNavigationState()
    @State private var notificationManager = NotificationManager()
    @State private var imageStorage = ImageStorageService()

    private let modelContainer: ModelContainer = {
        let schema = Schema([
            UserProfile.self,
            QuestionnaireSnapshot.self,
            ScheduledRoutine.self,
            SessionRecord.self,
            MomentEntry.self
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            GreenAuraLog.persistence.fault("Failed creating persistent ModelContainer: \(error.localizedDescription)")
            let fallback = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            return try! ModelContainer(for: schema, configurations: [fallback])
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(navigationState)
                .environment(notificationManager)
                .environment(imageStorage)
                .onAppear {
                    UNUserNotificationCenter.current().delegate = delegate
                }
        }
        .modelContainer(modelContainer)
    }
}

@MainActor
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .badge])
    }
}
