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
    let originAndMeaning: String
    let emotionalBenefits: [String]
    let bestTimeGuidance: String
    let breathCycleSummary: String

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

let suggestedPractices = ["Heartfulness", "Bio-Dialogue", "Brahmari", "Kapalbhati", "Anulom Vilom", "Mindfulness"]

let allPractices: [Practice] = [
    Practice(
        id: 1,
        name: "Heartfulness",
        tagline: "Fill the heart with warmth, gratitude, and calm",
        importance: "Heartfulness is a gentle practice of closing your eyes and filling your heart with warmth, gratitude, and uplifting thoughts. Resting quiet attention on the heart softens everyday stress, heaviness, or nervousness and restores emotional steadiness.\n\nHow to Practice:\n1. Sit comfortably and softly close your eyes.\n2. Place calm awareness on the center of your heart.\n3. Imagine filling your heart with warmth, gratitude, and kindness.\n4. Let stress, worry, or nervous thoughts dissolve with each gentle exhale.\n5. Rest in peaceful stillness for 5 minutes.",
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
            inhaleCue: "Breathe warmth into your heart",
            holdCue: "Rest in gentle gratitude",
            exhaleCue: "Release stress and nervousness",
            restCue: "Quiet heart stillness"
        ),
        requiresTeenOrAdult: false,
        childFriendlySummary: "Put both hands gently over your heart, close your eyes, fill your heart with kind and happy thoughts, and breathe slowly.",
        originAndMeaning: "Rooted in heart-centered contemplative practice, Heartfulness invites you to gently close your eyes and fill the heart center with warmth, gratitude, and positive intentions rather than lingering on anxious tension.",
        emotionalBenefits: [
            "Softens everyday stress, emotional heaviness, and nervousness",
            "Replaces racing worries with warmth, gratitude, and calm steadiness",
            "Supports restful sleep and gentle emotional recovery after demanding days"
        ],
        bestTimeGuidance: "Early morning to set a steady emotional tone, or evening and bedtime to unwind.",
        breathCycleSummary: "4s Warm Inhale • 1s Gentle Pause • 5s Release Exhale"
    ),
    Practice(
        id: 2,
        name: "Bio-Dialogue",
        tagline: "Bio-Talk with plants while soothing music plays",
        importance: "Bio-Talk invites you to speak kindly with a living plant while soothing music plays softly in the background. It deepens your bond with nature, reminds you to slow down, and shares gentle sound and attentive care that plants naturally respond to as they grow.\n\nHow to Practice:\n1. Sit calmly beside a plant or green leaf with soothing music playing softly.\n2. Touch a leaf lightly and appreciate its living presence.\n3. Speak gentle, kind words or silently share how you feel.\n4. Breathe unhurriedly together, noticing the fresh calm around you.\n5. Stay connected in nature's quiet company for 2–5 minutes.",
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
            inhaleCue: "Breathe in fresh air beside your plant",
            holdCue: "Listen to the gentle music",
            exhaleCue: "Speak or share a kind thought calmly",
            restCue: "Feel connected with nature"
        ),
        requiresTeenOrAdult: false,
        childFriendlySummary: "Sit beside a happy plant while soft music plays, gently touch a leaf, and say a warm hello to help both you and your plant grow calm.",
        originAndMeaning: "Bio-Talk brings together mindful nature connection, soothing music, and caring presence beside living greenery. Plants respond sensitively to gentle sound vibrations and attentive nurturing, while slowing down beside leaves refreshes human focus and calm.",
        emotionalBenefits: [
            "Builds an immediate, grounding sense of belonging with nature",
            "Breaks screen fatigue and eases isolated or restless thoughts",
            "Offers a comforting, safe way to express thoughts gently out loud or silently"
        ],
        bestTimeGuidance: "Best practised beside a plant or outdoor garden during natural daylight (08:00–17:30).",
        breathCycleSummary: "4s Fresh-Air Inhale • 4.5s Mindful Bio-Talk Exhale"
    ),
    Practice(
        id: 3,
        name: "Brahmari",
        tagline: "4s inhale & 8s gentle bee hum for deep focus",
        importance: "Brahmari (bee humming breath) pairs a smooth 4-second inhale with a long 8-second exhale accompanied by a soft bee-like hum. The gentle inner sound resonance radiates toward the center of the brow and pituitary area—soothing the nervous system and supporting concentration, focus, and memory.\n\nHow to Practice:\n1. Sit comfortably with an upright spine and gently close your eyes.\n2. Inhale smoothly through your nose for 4 seconds.\n3. Exhale slowly for 8 seconds while humming softly like a bee (\"Mmmm\").\n4. Feel the calming vibration resonate gently within your head and brow.\n5. Repeat unhurriedly for 6–8 rounds.",
        imageName: "img_brahmari",
        category: "Calm",
        activityType: .hummingSound,
        supportedGoals: [.stressRelief, .betterSleep, .focus, .screenBreak],
        cadence: BreathingCadence(
            inhaleSeconds: 4.0,
            holdAfterInhaleSeconds: 0.5,
            exhaleSeconds: 8.0,
            holdAfterExhaleSeconds: 0.5,
            style: .beeHum,
            inhaleCue: "Inhale smoothly for 4 seconds",
            holdCue: "Soften jaw and brow",
            exhaleCue: "Hum gently like a bee for 8 seconds",
            restCue: "Feel the calming resonance"
        ),
        requiresTeenOrAdult: false,
        childFriendlySummary: "Take a smooth 4-second breath in, then buzz softly like a friendly honeybee on a long calm breath out!",
        originAndMeaning: "Named after 'Bhramari' (the black humming bee), this classic yogic pranayama creates steady low-frequency humming vibrations during an extended 8-second exhale. The gentle resonance radiates toward the center of the head and brow (pituitary area), quieting mental chatter.",
        emotionalBenefits: [
            "Calms nervous agitation rapidly through the 1:2 (4s inhale / 8s exhale) rhythm",
            "Improves concentration, mental clarity, and study recall memory",
            "Softens tension behind the eyes after long reading or screen sessions"
        ],
        bestTimeGuidance: "Ideal before exams or focused study, after screen breaks, and during evening wind-down.",
        breathCycleSummary: "4s Nose Inhale → 8s Bee-Hum Exhale (1:2 Calming Ratio)"
    ),
    Practice(
        id: 4,
        name: "Kapalbhati",
        tagline: "Kapal (head) & Bhati (glow): brisk clearing breath",
        importance: "Named from 'Kapal' (forehead or head) and 'Bhati' (luminance or glow), Kapalbhati uses brisk, active nasal exhalations where your abdomen gently pulses inward while inhalations flow passively. Traditionally practised to clear the nasal passage, awaken vitality, and bring a bright, refreshed glow to the head and face.\n\nHow to Practice:\n1. Sit upright with a tall spine and relaxed shoulders.\n2. Take a gentle natural breath in through your nose.\n3. Exhale forcefully in crisp, comfortable pulses so your abdomen moves rhythmically.\n4. Allow each inhalation to happen effortlessly on its own.\n5. Start with 20–30 light strokes, then pause and notice the warmth and clarity.",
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
            holdCue: "Tall steady posture",
            exhaleCue: "Brisk abdominal pulse exhale",
            restCue: "Feel clarity and glow"
        ),
        requiresTeenOrAdult: true,
        childFriendlySummary: "A brisk energizing breath designed for teens and adults. Children are guided to gentler nature breaths instead.",
        originAndMeaning: "In Sanskrit, 'Kapal' means forehead or cranium and 'Bhati' means shining, light, or glow. Unlike slow breath holds, Kapalbhati emphasizes rhythmic active exhalations coupled with crisp abdominal contractions and effortless passive inhalations—clearing the nasal tract and refreshing alertness.",
        emotionalBenefits: [
            "Lifts daytime sluggishness, dullness, and afternoon fatigue naturally",
            "Clears nasal airflow and awakens focused morning alertness",
            "Brings a fresh sense of radiance and lightness without overthinking"
        ],
        bestTimeGuidance: "Morning or early afternoon (07:00–16:00) on a light stomach. Not recommended right before bedtime or for ages 6–12.",
        breathCycleSummary: "Brisk Rhythmic Abdominal Exhale • Effortless Passive Inhale"
    ),
    Practice(
        id: 5,
        name: "Anulom Vilom",
        tagline: "Balances Suryabhedi (warmth) & Chandrabhedi (coolness)",
        importance: "Anulom Vilom unites Suryabhedi (warming solar pranayama) and Chandrabhedi (cooling lunar pranayama) within one harmonious cycle. Practising both sides together balances warmth and coolness in the body while calming restless emotions and steadying focus.\n\nHow to Practice:\n1. Sit tall with relaxed shoulders and close your eyes softly.\n2. Close your right nostril and inhale smoothly through your left nostril.\n3. Close your left nostril and exhale gently through your right nostril.\n4. Now inhale calmly through your right nostril, then exhale evenly through your left.\n5. That completes one full balancing cycle—continue smoothly for 5 minutes.",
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
            restCue: "Warmth & coolness in balance"
        ),
        requiresTeenOrAdult: false,
        childFriendlySummary: "Breathe in gently through one side, then breathe out slowly through the other like a cool, warm ocean breeze in balance.",
        originAndMeaning: "Anulom Vilom weaves together two classical pranayamas—Suryabhedi (warming solar vitality) and Chandrabhedi (cooling lunar serenity). Completing both nostrils in one seamless alternate cycle (left inhale → right exhale → right inhale → left exhale) balances warmth and coolness in the body.",
        emotionalBenefits: [
            "Brings restless or scattered energy back to an even center",
            "Steadies focus before work, school transitions, or difficult conversations",
            "Balances feelings of mental overheating or low energy calmly"
        ],
        bestTimeGuidance: "Versatile any time—especially helpful mid-morning, afternoon transitions, and early evening.",
        breathCycleSummary: "Inhale Left → Exhale Right → Inhale Right → Exhale Left (4s • 1s • 4s)"
    ),
    Practice(
        id: 6,
        name: "Mindfulness",
        tagline: "Cherished memories & uplifting self-affirmations",
        importance: "Mindfulness pairs seamlessly with Heartfulness: sit comfortably with your hands resting gently on your knees in Dhyana Mudra, softly close your eyes, fill your mind with cherished positive memories, and embrace yourself with kind, reassuring affirmations. Resting in self-compassion helps ease everyday worry, low spirits, and nervousness while cultivating inner peace.\n\nHow to Practice:\n1. Sit cross-legged comfortably, rest both hands softly on your knees in Dhyana Mudra (palms facing upward), and gently close your eyes.\n2. Recall a warm, happy memory that brings a gentle smile to your mind.\n3. Silently offer yourself a positive affirmation, such as \"I am grounded, worthy, and gentle with myself.\"\n4. Breathe slowly and embrace nervous thoughts with patience rather than judgment.\n5. Rest in uplifting mindfulness for 5 minutes.",
        imageName: "img_mindfulness",
        category: "Mindfulness",
        activityType: .quietReflection,
        supportedGoals: [.emotionalBalance, .stressRelief, .buildHabit, .focus, .betterSleep],
        cadence: BreathingCadence(
            inhaleSeconds: 4.0,
            holdAfterInhaleSeconds: 1.0,
            exhaleSeconds: 5.0,
            holdAfterExhaleSeconds: 1.0,
            style: .heartGlow,
            inhaleCue: "Breathe in a cherished warm memory",
            holdCue: "Embrace yourself with kindness",
            exhaleCue: "Let worry and nervousness melt away",
            restCue: "Rest in calm self-compassion"
        ),
        requiresTeenOrAdult: false,
        childFriendlySummary: "Close your eyes gently, think of a happy memory you love, and give yourself a kind hug with peaceful thoughts.",
        originAndMeaning: "Companion to Heartfulness, GreenAura Mindfulness combines eyes-closed stillness with conscious memory nurturing and positive self-affirmations—training attention toward gratitude, warmth, and self-compassion.",
        emotionalBenefits: [
            "Gently eases anxious spirals, nervousness, and heavy thoughts",
            "Strengthens supportive inner dialogue and resilient self-worth",
            "Restores optimism and emotional peace at your own pace"
        ],
        bestTimeGuidance: "Supportive anytime you feel overwhelmed or worn down—great in the afternoon, evening, or before sleep.",
        breathCycleSummary: "4s Memory Inhale • 1s Kind Affirmation • 5s Calm Exhale"
    )
]
