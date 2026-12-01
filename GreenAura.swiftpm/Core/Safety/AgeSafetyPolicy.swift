import Foundation

/// Centralizes age-appropriate safeguards, content gating, and non-clinical framing across GreenAura.
enum AgeSafetyPolicy {
    static func isPracticeEligible(_ practice: Practice, for ageGroup: AgeGroup) -> Bool {
        if ageGroup == .child && practice.requiresTeenOrAdult {
            return false
        }
        return true
    }

    static func eligiblePractices(for ageGroup: AgeGroup) -> [Practice] {
        allPractices.filter { isPracticeEligible($0, for: ageGroup) }
    }

    static func allowsFreeTextJournaling(for ageGroup: AgeGroup) -> Bool {
        ageGroup.supportsFreeTextJournaling
    }

    static func allowsReflectionInsights(for ageGroup: AgeGroup) -> Bool {
        ageGroup != .child
    }

    static func allowedDurations(for ageGroup: AgeGroup) -> [Int] {
        switch ageGroup {
        case .child: return [2, 3, 5]
        case .teen: return [3, 5, 10, 15]
        case .adult: return [3, 5, 10, 15, 20]
        }
    }

    static func defaultDuration(for ageGroup: AgeGroup, availableMinutes: Int) -> Int {
        let cap = ageGroup.defaultMaxRecommendedMinutes
        let clamped = min(availableMinutes, cap)
        let options = allowedDurations(for: ageGroup)
        return options.last(where: { $0 <= clamped }) ?? options.first ?? 5
    }

    static func privacySummary(for ageGroup: AgeGroup) -> String {
        switch ageGroup {
        case .child:
            return "GreenAura keeps everything safely on this device with no account required, no email collected, and no open-ended journaling."
        case .teen:
            return "Your preferences, check-ins, and photos stay privately on your device. Nothing is sent to external servers."
        case .adult:
            return "All wellness preferences, reflections, and captured Moments are stored strictly on-device by default."
        }
    }

    static let nonClinicalDisclaimer =
        "GreenAura is a mindfulness and relaxation companion designed to support everyday calm and awareness. It does not diagnose, cure, or treat medical or mental health conditions."

    static let supportiveCareGuidance =
        "If you or someone you care about is navigating persistent distress, reaching out to a trusted adult, school counselor, healthcare professional, or local support line (such as 988 in the U.S./Canada) can help."

    /// Lightweight local safety check for Teen/Adult reflections so celebratory confetti is suppressed during heavy moments.
    static func containsHeavyDistressIndicators(in text: String) -> Bool {
        let lowered = text.lowercased()
        let indicators = [
            "hurt myself",
            "harm myself",
            "end it all",
            "don't want to live",
            "suicidal",
            "self harm",
            "self-harm",
            "hopeless"
        ]
        return indicators.contains { lowered.contains($0) }
    }
}
