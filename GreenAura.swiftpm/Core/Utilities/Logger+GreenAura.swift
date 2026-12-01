import OSLog

/// Centralized OSLog channels for GreenAura diagnostics without logging sensitive user reflections.
enum GreenAuraLog {
    private static let subsystem = "com.greenaura.app"

    static let persistence = Logger(subsystem: subsystem, category: "persistence")
    static let audio = Logger(subsystem: subsystem, category: "audio")
    static let notifications = Logger(subsystem: subsystem, category: "notifications")
    static let recommendation = Logger(subsystem: subsystem, category: "recommendation")
    static let ml = Logger(subsystem: subsystem, category: "ml")
    static let safety = Logger(subsystem: subsystem, category: "safety")
}
