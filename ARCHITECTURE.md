# GreenAura 2.0 — Architecture & Implementation Summary

## Overview
GreenAura 2.0 evolves the original Swift Student Challenge prototype into a persistent, age-aware, privacy-first mindfulness and wellness companion built with **Swift 6**, **SwiftUI**, **SwiftData**, and **Observation (`@Observable`)** inside `GreenAura.swiftpm` (`AppModule`, iOS 18.1+).

## Key Architectural Decisions
1. **Single-Target Swift Playgrounds Compatibility:** Preserved `AppModule` in `GreenAura.swiftpm/Package.swift` so the package continues opening in both Xcode and Swift Playgrounds while organizing code cleanly into modular folders (`Core/`, `Models/`, `Services/`, `Recommendation/`, `ML/`, `ViewModels/`, `Views/`).
2. **SwiftData + Disk Image Storage:** Replaced volatile `@State`/singleton arrays with SwiftData `@Model` persistence (`UserProfile`, `QuestionnaireSnapshot`, `ScheduledRoutine`, `SessionRecord`, `MomentEntry`) and disk-backed compressed JPEG storage (`Services/ImageStorageService.swift`), with unified full-data reset via `Services/LocalDataResetService.swift`.
3. **Age-Appropriate Safety (`Core/Safety/AgeSafetyPolicy.swift`):**
   - Differentiates **Child (6–12)**, **Teen (13–17)**, and **Adult (18+)**.
   - Child mode requires guardian acknowledgment during onboarding, collects no email/birthdate/phone, disables free-text journaling, removes breath-hold prompts, caps default durations at 2–5 minutes, and filters out intense practices (*Kapalbhati*).
   - Enforces non-diagnostic wellness language and suppresses celebratory confetti if heavy distress cues appear in Teen/Adult reflections.
4. **Two-Level Adaptive Questionnaire (`ViewModels/QuestionnaireViewModel.swift`):**
   - Combines shared foundation questions with age-specific routine, duration, activity, and adult challenge-window branches.
   - Auto-saves interrupted drafts in `QuestionnaireSnapshot`, supports versioned retakes without duplicate snapshots, and outputs `QuestionnaireResponse`.
5. **Explainable Hybrid Recommendation & Core ML Architecture (`Recommendation/` & `ML/`):**
   - `RulesBasedRecommendationEngine` (`RecommendationProviding`) scores eligible practices across goals, emotional state, time of day, activity preferences, explicit feedback (`SessionHelpfulnessFeedback`), and experience level with human-readable explanations.
   - `WeeklyPlanGenerator` builds realistic routines aligned to age and experience.
   - `MLFeatureExtractor`, `CoreMLRecommendationModel`, `MLModelManager`, `MLRecommendationProvider`, and `MLRecommendationEvaluator` provide a tested Core ML tabular ranking pipeline that honestly falls back to `RulesBasedRecommendationEngine` when no `.mlmodelc` is bundled, feedback history is insufficient, or outputs are invalid.
   - `NaturalLanguageReflectionAnalyzer` uses Apple's `NaturalLanguage` `NLTagger` strictly on-device for opt-in Teen/Adult reflection theme tagging.
6. **Guided Sessions & Moments (`Views/Session/`, `Views/MomentsView.swift`):**
   - Unified `SessionCoordinatorView` (`.prepare` → `.active` → `.summary`) with `BreathingAnimation` styles per practice, `AVAudioSession` interruption/route-change handling (`AudioManager`), pause/resume/mute controls, optional predefined reflection tags (`PredefinedReflectionTag`), and date-grouped Moments with disk photo cleanup.
7. **Adaptive Dark Mode & Accessibility:**
   - `AuraTheme` provides Light/Dark semantic tokens; views use Dynamic Type text styles, VoiceOver labels/selection traits, and honor both system `accessibilityReduceMotion` and in-app `reduceMotionEnabled` + `audioGuidanceEnabled` + `gentleRemindersEnabled`.

## File Inventory
- **App & Theme:** `MyApp.swift`, `Core/Theme/AuraTheme.swift`, `Core/Theme/DateFormatting.swift`, `Core/Utilities/Logger+GreenAura.swift`, `Core/Safety/AgeSafetyPolicy.swift`
- **Models:** `Models/DomainEnums.swift`, `Models/Practice.swift`, `Models/PersistenceModels.swift`
- **Services:** `Services/AppNavigationState.swift`, `Services/AudioManager.swift`, `Services/ImageStorageService.swift`, `Services/LocalDataResetService.swift`, `Services/NotificationManager.swift`
- **Recommendation & ML:** `Recommendation/RecommendationModels.swift`, `Recommendation/RecommendationProtocols.swift`, `Recommendation/RulesBasedRecommendationEngine.swift`, `Recommendation/WeeklyPlanGenerator.swift`, `ML/MLPredictionResult.swift`, `ML/MLFeatureExtractor.swift`, `ML/CoreMLRecommendationModel.swift`, `ML/MLRecommendationProvider.swift`, `ML/MLRecommendationEvaluator.swift`, `ML/NaturalLanguageReflectionAnalyzer.swift`
- **ViewModels:** `ViewModels/OnboardingViewModel.swift`, `ViewModels/QuestionnaireViewModel.swift`, `ViewModels/DashboardViewModel.swift`, `ViewModels/MomentsViewModel.swift`
- **Views:** `Views/ContentView.swift`, `Views/OnboardingView.swift`, `Views/Onboarding/AgeIntroductionView.swift`, `Views/Onboarding/PrivacyConsentView.swift`, `Views/Onboarding/AccessibilityPreferencesView.swift`, `Views/Questionnaire/QuestionnaireFlowView.swift`, `Views/Questionnaire/QuestionStepViews.swift`, `Views/TheBlendView.swift`, `Views/Dashboard/AuraVisualizerCard.swift`, `Views/Dashboard/PersonalInsightsCard.swift`, `Views/Dashboard/QuickActivitiesBar.swift`, `Views/Dashboard/QuickBreathingSheet.swift`, `Views/Dashboard/RoutineDetailSheet.swift`, `Views/Dashboard/WeeklyRhythmStrip.swift`, `Views/PracticeDetailView.swift`, `Views/Components/PracticeCard.swift`, `Views/Components/BreathingAnimation.swift`, `Views/Components/ConfettiView.swift`, `Views/Components/ImagePicker.swift`, `Views/Session/PlanFlowView.swift`, `Views/Session/SessionCoordinatorView.swift`, `Views/Session/SessionOnboardView.swift`, `Views/Session/SessionStartView.swift`, `Views/Session/SessionEndView.swift`, `Views/MomentsView.swift`, `Views/Moments/MomentDetailSheet.swift`, `Views/ProfileEditView.swift`
