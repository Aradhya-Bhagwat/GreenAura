import Foundation
import NaturalLanguage

struct ReflectionAnalysisResult: Sendable {
    let themes: [String]
    let showsHeavyDistressCue: Bool
}

/// Strictly on-device, non-diagnostic reflection theme extractor using Apple's NaturalLanguage framework.
/// Only invoked for Teens/Adults who explicitly opt in to reflection themes.
enum NaturalLanguageReflectionAnalyzer {
    private static let themeLexicon: [(theme: String, keywords: Set<String>)] = [
        ("Study & Exams", ["exam", "test", "study", "homework", "school", "class", "grade", "assignment", "college"]),
        ("Work & Focus", ["work", "meeting", "deadline", "project", "focus", "busy", "screen", "laptop"]),
        ("Sleep & Rest", ["sleep", "tired", "night", "bed", "rest", "wake", "nap", "exhausted"]),
        ("Nature & Grounding", ["plant", "tree", "leaf", "leaves", "sun", "air", "park", "garden", "walk", "nature"]),
        ("Calm & Gratitude", ["calm", "peace", "grateful", "thankful", "quiet", "breath", "relax", "lighter", "steady"])
    ]

    static func analyze(
        text: String,
        ageGroup: AgeGroup,
        optInEnabled: Bool
    ) -> ReflectionAnalysisResult {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return ReflectionAnalysisResult(themes: [], showsHeavyDistressCue: false)
        }

        // Always verify distress guardrails on Teen/Adult reflections so supportive care notice can appear safely.
        let distressDetected = AgeSafetyPolicy.allowsFreeTextJournaling(for: ageGroup)
            && AgeSafetyPolicy.containsHeavyDistressIndicators(in: trimmed)

        guard AgeSafetyPolicy.allowsReflectionInsights(for: ageGroup), optInEnabled else {
            return ReflectionAnalysisResult(themes: [], showsHeavyDistressCue: distressDetected)
        }

        let tokens = extractLemmatizedTokens(from: trimmed)
        var matchedThemes: [String] = []
        for entry in themeLexicon {
            if !entry.keywords.isDisjoint(with: tokens) {
                matchedThemes.append(entry.theme)
            }
        }

        return ReflectionAnalysisResult(
            themes: Array(matchedThemes.prefix(3)),
            showsHeavyDistressCue: distressDetected
        )
    }

    private static func extractLemmatizedTokens(from text: String) -> Set<String> {
        let tagger = NLTagger(tagSchemes: [.lemma])
        tagger.string = text
        var tokens = Set<String>()

        tagger.enumerateTags(
            in: text.startIndex..<text.endIndex,
            unit: .word,
            scheme: .lemma,
            options: [.omitWhitespace, .omitPunctuation]
        ) { tag, range in
            let rawWord = String(text[range]).lowercased()
            tokens.insert(rawWord)
            if let lemma = tag?.rawValue.lowercased() {
                tokens.insert(lemma)
            }
            return true
        }

        return tokens
    }
}
