import SwiftUI
import Foundation
import PhotosUI

// Represents a captured moment with before and after states
struct Moment: Identifiable {
    let id = UUID()
    let sessionTitle: String
    let date: Date
    let startTime: String
    let endTime: String
    let image: UIImage? 
    var beforeImage: UIImage?
    var afterImage: UIImage?
}

// Possible states for a meditation session
enum SessionStatus {
    case scheduled, attended, skipped
    
    var color: Color {
        switch self {
        case .scheduled: return .yellow
        case .attended: return .green
        case .skipped: return .red
        }
    }
}

// Progress tracker for the daily aura completion
struct SessionProgress {
    var isTodayCompleted: Bool = false
    
    var motivationalMessage: String {
        isTodayCompleted 
        ? "Radiant! Your connection is at its peak. ✨" 
        : "Your journey begins with a single breath. 🌬️"
    }
}

// Manages the persistence and retrieval of moments
@MainActor
class MomentManager: ObservableObject {
    static let shared = MomentManager()
    @Published var moments: [Moment] = [
        Moment(sessionTitle: "Morning Meditation", date: Date(), startTime: "6:00 AM", endTime: "6:30 AM", image: nil)
    ]
    
    func addMoment(_ moment: Moment) {
        moments.insert(moment, at: 0)
    }
}

// Tracks the overall app navigation state
@MainActor
class AppNavigationManager: ObservableObject {
    static let shared = AppNavigationManager()
    @Published var selectedTab: Int = 0
}

// Defines a practice with its details and steps
struct Practice: Identifiable, Hashable, Equatable {
    let id: Int
    let name: String
    let importance: String
    let imageName: String
    let category: String
    
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
    
    static func == (lhs: Practice, rhs: Practice) -> Bool { lhs.id == rhs.id }
    
    static func find(byName name: String) -> Practice? {
        return allPractices.first { $0.name == name }
    }
}

let suggestedPractices = ["Heartfulness", "Bio-Dialogue", "Brahmari", "Kapalbhati", "Anulom Vilom"]

// The full database of all meditation practices
let allPractices = [
    Practice(
        id: 1,
        name: "Heartfulness",
        importance: "Heartfulness is a gentle journey into the heart. Place awareness on the heart center to settle emotions and find clarity.\n\nHow to Practice:\n1. Sit comfortably.\n2. Focus on the heart.\n3. Breathe slowly.\n4. Observe emotions gently.\n5. Stay still for 5 minutes.",
        imageName: "img_heartfulness",
        category: "Healing"
    ),
    Practice(
        id: 2,
        name: "Bio-Dialogue",
        importance: "Connect with nature by talking to a plant. Share your thoughts and presence to reduce stress.\n\nHow to Practice:\n1. Sit near a plant.\n2. Touch its leaves gently.\n3. Speak or breathe with awareness.\n4. Share your feelings.\n5. Stay for 2-5 minutes.",
        imageName: "img_talking_plants",
        category: "Connection"
    ),
    Practice(
        id: 3,
        name: "Brahmari",
        importance: "Bee humming breath creates healing vibrations. Dissolve anxiety and improve focus with sound.\n\nHow to Practice:\n1. Sit relaxed.\n2. Close eyes and inhale.\n3. Hum like a bee while exhaling.\n4. Feel the vibration.\n5. Repeat 6-8 rounds.",
        imageName: "img_brahmari",
        category: "Calm"
    ),
    Practice(
        id: 4,
        name: "Kapalbhati",
        importance: "The fire breath clears mental fog and energizes the body. Cleanse lungs and boost metabolism.\n\nHow to Practice:\n1. Sit straight.\n2. Exhale forcefully through the nose.\n3. Let inhalation happen naturally.\n4. Use abdominal muscles.\n5. Start with 30 strokes.",
        imageName: "img_kapalbhati",
        category: "Energy"
    ),
    Practice(
        id: 5,
        name: "Anulom Vilom",
        importance: "Alternate nostril breathing to balance solar and lunar energies. Cleanse channels and reduce stress.\n\nHow to Practice:\n1. Relax shoulders.\n2. Close right nostril, inhale left.\n3. Close left, exhale right.\n4. Inhale right, exhale left.\n5. Continue for 5 minutes.",
        imageName: "img_anulom",
        category: "Balance"
    )
]

enum ScheduleType { case oneTime, repetitive }

// Represents a user-scheduled meditation session
struct ScheduledSession: Identifiable {
    let id = UUID()
    var title: String
    var type: ScheduleType
    var date: Date
    var repeatDays: Set<Int>
    var attendedDates: Set<String> = []
    var dismissedDates: Set<String> = []
    
    var formattedDays: String {
        let days = ["S", "M", "T", "W", "T", "F", "S"]
        return repeatDays.sorted().map { days[$0-1] }.joined(separator: " ")
    }
    
    // Checks if the session is currently available to start
    var isWithinBuffer: Bool {
        let now = Date()
        let calendar = Calendar.current
        let todayStr = now.format("yyyy-MM-dd")
        if attendedDates.contains(todayStr) || dismissedDates.contains(todayStr) { return false }
        if type == .oneTime {
            guard calendar.isDate(now, inSameDayAs: date) else { return false }
        } else {
            let weekday = calendar.component(.weekday, from: now)
            guard repeatDays.contains(weekday) else { return false }
        }
        let comps = calendar.dateComponents([.hour, .minute], from: date)
        guard let timeToday = calendar.date(bySettingHour: comps.hour ?? 0, minute: comps.minute ?? 0, second: 0, of: now) else { return false }
        return now >= timeToday && now <= timeToday.addingTimeInterval(5 * 60)
    }
    
    // Determines the session status for a given date
    func status(for date: Date) -> SessionStatus? {
        let calendar = Calendar.current
        let dateString = date.format("yyyy-MM-dd")
        let isScheduled = type == .oneTime ? calendar.isDate(date, inSameDayAs: self.date) : repeatDays.contains(calendar.component(.weekday, from: date))
        guard isScheduled else { return nil }
        if attendedDates.contains(dateString) { return .attended }
        let now = Date()
        let comps = calendar.dateComponents([.hour, .minute], from: self.date)
        if let sessionTime = calendar.date(bySettingHour: comps.hour ?? 0, minute: comps.minute ?? 0, second: 0, of: date) {
            if now > sessionTime.addingTimeInterval(5 * 60) { return .skipped }
        } else if now > date { return .skipped }
        return .scheduled
    }
}

extension Date {
    // Helper to format date into strings
    func format(_ format: String) -> String {
        let f = DateFormatter()
        f.dateFormat = format
        return f.string(from: self)
    }
}
