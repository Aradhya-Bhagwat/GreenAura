import Foundation

enum BreathingStyle: String, Codable, Sendable {
    case heartGlow
    case natureDialogue
    case beeHum
    case energizingPulse
    case alternateNostril
}

struct BreathingCadence: Hashable, Sendable {
    let inhaleSeconds: Double
    let holdAfterInhaleSeconds: Double
    let exhaleSeconds: Double
    let holdAfterExhaleSeconds: Double
    let style: BreathingStyle
    let inhaleCue: String
    let holdCue: String
    let exhaleCue: String
    let restCue: String

    var totalCycleSeconds: Double {
        inhaleSeconds + holdAfterInhaleSeconds + exhaleSeconds + holdAfterExhaleSeconds
    }
}

struct Practice: Identifiable, Hashable, Equatable, Sendable {
    let id: Int
    let name: String
    let tagline: String
    let importance: String
    let imageName: String
    let category: String
    let activityType: ActivityPreference
    let supportedGoals: [WellnessGoal]
    let cadence: BreathingCadence
    let requiresTeenOrAdult: Bool
    let childFriendlySummary: String

    func hash(into hasher: inout Hasher) { hasher.combine(id) }
    static func == (lhs: Practice, rhs: Practice) -> Bool { lhs.id == rhs.id }

    var essenceText: String {
        let parts = importance.components(separatedBy: "\n\nHow to Practice:\n")
        return parts.first ?? importance
    }

    var stepsText: String {
        let parts = importance.components(separatedBy: "\n\nHow to Practice:\n")
        return parts.count > 1 ? parts[1] : ""
    }

    func displayDescription(for ageGroup: AgeGroup) -> String {
        ageGroup == .child ? childFriendlySummary : essenceText
    }

    static func find(byName name: String) -> Practice? {
        allPractices.first { $0.name == name }
    }

    static func find(byID id: Int) -> Practice? {
        allPractices.first { $0.id == id }
    }
}

let suggestedPractices = ["Heartfulness", "Bio-Dialogue", "Brahmari", "Kapalbhati", "Anulom Vilom"]

let allPractices: [Practice] = [
    Practice(
        id: 1,
        name: "Heartfulness",
        tagline: "Warm stillness centered on the heart",
        importance: "Heartfulness is a gentle journey into the heart. Place awareness on the heart center to settle emotions and find clarity.\n\nHow to Practice:\n1. Sit comfortably.\n2. Focus on the heart.\n3. Breathe slowly.\n4. Observe emotions gently.\n5. Stay still for 5 minutes.",
        imageName: "img_heartfulness",
        category: "Healing",
        activityType: .guidedMeditation,
        supportedGoals: [.emotionalBalance, .stressRelief, .buildHabit, .betterSleep],
        cadence: BreathingCadence(
            inhaleSeconds: 4.0,
            holdAfterInhaleSeconds: 1.0,
            exhaleSeconds: 5.0,
            holdAfterExhaleSeconds: 1.0,
            style: .heartGlow,
            inhaleCue: "Breathe gently into your heart",
            holdCue: "Rest in warmth",
            exhaleCue: "Let tension soften",
            restCue: "Quiet stillness"
        ),
        requiresTeenOrAdult: false,
        childFriendlySummary: "Put both hands gently over your heart, breathe slowly like smelling a flower, and feel cozy and calm inside."
    ),
    Practice(
        id: 2,
        name: "Bio-Dialogue",
        tagline: "Mindful presence shared with a living plant",
        importance: "Connect with nature by talking to a plant. Share your thoughts and presence to reduce stress.\n\nHow to Practice:\n1. Sit near a plant.\n2. Touch its leaves gently.\n3. Speak or breathe with awareness.\n4. Share your feelings.\n5. Stay for 2-5 minutes.",
        imageName: "img_talking_plants",
        category: "Connection",
        activityType: .natureConnection,
        supportedGoals: [.natureConnection, .stressRelief, .emotionalBalance, .screenBreak],
        cadence: BreathingCadence(
            inhaleSeconds: 4.0,
            holdAfterInhaleSeconds: 0.5,
            exhaleSeconds: 4.5,
            holdAfterExhaleSeconds: 0.5,
            style: .natureDialogue,
            inhaleCue: "Breathe in fresh air with your plant",
            holdCue: "Notice the leaves",
            exhaleCue: "Share a quiet thought out loud or silently",
            restCue: "Simply be together"
        ),
        requiresTeenOrAdult: false,
        childFriendlySummary: "Sit beside a plant or tree outside, gently touch a leaf, and notice how calmly you breathe together."
    ),
    Practice(
        id: 3,
        name: "Brahmari",
        tagline: "Soothing bee-hum vibration for a busy mind",
        importance: "Bee humming breath creates healing vibrations. Dissolve anxiety and improve focus with sound.\n\nHow to Practice:\n1. Sit relaxed.\n2. Close eyes and inhale.\n3. Hum like a bee while exhaling.\n4. Feel the vibration.\n5. Repeat 6-8 rounds.",
        imageName: "img_brahmari",
        category: "Calm",
        activityType: .hummingSound,
        supportedGoals: [.stressRelief, .betterSleep, .focus, .screenBreak],
        cadence: BreathingCadence(
            inhaleSeconds: 3.5,
            holdAfterInhaleSeconds: 0.5,
            exhaleSeconds: 6.0,
            holdAfterExhaleSeconds: 1.0,
            style: .beeHum,
            inhaleCue: "Inhale softly through the nose",
            holdCue: "Prepare to hum",
            exhaleCue: "Hum gently like a calm bee",
            restCue: "Feel the quiet echo"
        ),
        requiresTeenOrAdult: false,
        childFriendlySummary: "Take a slow breath in, then buzz softly like a friendly honeybee as you breathe out!"
    ),
    Practice(
        id: 4,
        name: "Kapalbhati",
        tagline: "Rhythmic energizing breath for mental clarity",
        importance: "The fire breath clears mental fog and energizes the body. Cleanse lungs and boost metabolism.\n\nHow to Practice:\n1. Sit straight.\n2. Exhale forcefully through the nose.\n3. Let inhalation happen naturally.\n4. Use abdominal muscles.\n5. Start with 30 strokes.",
        imageName: "img_kapalbhati",
        category: "Energy",
        activityType: .energizingBreath,
        supportedGoals: [.dailyEnergy, .focus, .screenBreak],
        cadence: BreathingCadence(
            inhaleSeconds: 1.5,
            holdAfterInhaleSeconds: 0.0,
            exhaleSeconds: 1.5,
            holdAfterExhaleSeconds: 0.5,
            style: .energizingPulse,
            inhaleCue: "Soft passive inhale",
            holdCue: "Steady posture",
            exhaleCue: "Brisk, light exhale",
            restCue: "Relax shoulders"
        ),
        requiresTeenOrAdult: true,
        childFriendlySummary: "A brisk energizing breath designed for teens and adults. Children are guided to gentler nature breaths instead."
    ),
    Practice(
        id: 5,
        name: "Anulom Vilom",
        tagline: "Alternate-nostril breathing for steady balance",
        importance: "Alternate nostril breathing to balance solar and lunar energies. Cleanse channels and reduce stress.\n\nHow to Practice:\n1. Relax shoulders.\n2. Close right nostril, inhale left.\n3. Close left, exhale right.\n4. Inhale right, exhale left.\n5. Continue for 5 minutes.",
        imageName: "img_anulom",
        category: "Balance",
        activityType: .quietBreathing,
        supportedGoals: [.focus, .emotionalBalance, .stressRelief, .buildHabit, .dailyEnergy],
        cadence: BreathingCadence(
            inhaleSeconds: 4.0,
            holdAfterInhaleSeconds: 1.0,
            exhaleSeconds: 4.0,
            holdAfterExhaleSeconds: 1.0,
            style: .alternateNostril,
            inhaleCue: "Inhale smoothly",
            holdCue: "Switch sides gently",
            exhaleCue: "Exhale evenly",
            restCue: "Notice steady balance"
        ),
        requiresTeenOrAdult: false,
        childFriendlySummary: "Breathe in gently through one side, then breathe out slowly through the other like a calm ocean wave."
    )
]
