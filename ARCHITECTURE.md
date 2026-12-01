# GreenAura 2.0 — Architecture & Implementation Summary

## Overview
GreenAura 2.0 upgrades the original Swift Student Challenge prototype into a persistent, age-aware, privacy-first mindfulness and wellness companion built with **Swift 6**, **SwiftUI**, **SwiftData**, and **Observation (`@Observable`)** inside `GreenAura.swiftpm` (`AppModule`, iOS 18.1+).

## Key Architectural Decisions
1. **Single-Target Swift Playgrounds Compatibility:** Preserved `AppModule` in `GreenAura.swiftpm/Package.swift` so the package continues opening in both Xcode and Swift Playgrounds while organizing code cleanly into modular folders (`Core/`, `Models/`, `Services/`, `Recommendation/`, `ML/`, `ViewModels/`, `Views/`).
2. **SwiftData + Disk Image Storage:** Replaced volatile `@State`/singleton arrays with SwiftData `@Model` persistence (`UserProfile`, `QuestionnaireSnapshot`, `ScheduledRoutine`, `SessionRecord`, `MomentEntry`) and disk-backed compressed JPEG storage (`Services/ImageStorageService.swift`).
3. **Age-Appropriate Safety (`Core/Safety/AgeSafetyPolicy.swift`):**
   - Differentiates **Child (6–12)**, **Teen (13–17)**, and **Adult (18+)**.
   - Child mode requires guardian acknowledgment during onboarding, disables email collection and free-text journaling, caps default durations at 2–5 minutes, and filters out intense practices (*Kapalbhati*).
   - Enforces non-diagnostic wellness language and suppresses celebratory confetti if heavy distress cues appear in Teen/Adult reflections.
4. **Explainable Hybrid Recommendation Architecture (`Recommendation/` & `ML/`):**
   - `RulesBasedRecommendationEngine` (`RecommendationProviding`) scores eligible practices transparently across goals, emotional state, time of day, activity preferences, user feedback history, and experience level, returning human-readable reasons.
   - `WeeklyPlanGenerator` builds realistic 3–7 day routines tailored to experience and age.
   - `CoreMLPracticeRankerAdapter` defines the `MLFeatureVector` contract for future Core ML integration while honestly reporting `isModelAvailable == false` until a validated `.mlmodelc` is bundled.
   - `NaturalLanguageReflectionAnalyzer` uses Apple's `NaturalLanguage` `NLTagger` strictly on-device for opt-in Teen/Adult reflection themes.
5. **Unified Session Coordinator & Technique-Specific Breathing:**
   - Replaced three nested `.fullScreenCover` layers with `SessionCoordinatorView` (`.prepare` → `.active` → `.summary`).
   - Added cadence-driven `BreathingAnimation` styles for *Heartfulness*, *Bio-Dialogue*, *Brahmari*, *Kapalbhati*, and *Anulom Vilom*, cancellable Swift Concurrency timers, `AVAudioSession` playback configuration, pause/resume/mute controls, and pre/post mood + rating feedback.
6. **Adaptive Dark Mode & Accessibility:**
   - `AuraTheme` provides adaptive Light/Dark color tokens, `CalendarDay` & cards expose accessibility labels, `PracticeDetailView` uses `UnevenRoundedRectangle` with a live "Start" CTA, and animations respect both system and in-app Reduce Motion preferences.

## File-Level Change Summary
- **App & Theme:** `MyApp.swift`, `Core/Theme/AuraTheme.swift`, `Core/Theme/DateFormatting.swift`, `Core/Utilities/Logger+GreenAura.swift`, `Core/Safety/AgeSafetyPolicy.swift`
- **Models:** `Models/DomainEnums.swift`, `Models/Practice.swift`, `Models/PersistenceModels.swift` (removed superseded `Models/DataModel.swift`)
- **Services:** `Services/AppNavigationState.swift`, `Services/AudioManager.swift`, `Services/ImageStorageService.swift`, `Services/NotificationManager.swift` (removed superseded `Managers/`)
- **Recommendation & ML:** `Recommendation/RecommendationModels.swift`, `Recommendation/RecommendationProtocols.swift`, `Recommendation/RulesBasedRecommendationEngine.swift`, `Recommendation/WeeklyPlanGenerator.swift`, `ML/CoreMLStrategy.swift`, `ML/NaturalLanguageReflectionAnalyzer.swift`
- **ViewModels:** `ViewModels/OnboardingViewModel.swift`, `ViewModels/QuestionnaireViewModel.swift`, `ViewModels/DashboardViewModel.swift`
- **Views:** `Views/ContentView.swift`, `Views/OnboardingView.swift`, `Views/Onboarding/PrivacyConsentView.swift`, `Views/Questionnaire/QuestionnaireFlowView.swift`, `Views/Questionnaire/QuestionStepViews.swift`, `Views/TheBlendView.swift`, `Views/Dashboard/AuraVisualizerCard.swift`, `Views/Dashboard/WeeklyRhythmStrip.swift`, `Views/Dashboard/QuickBreathingSheet.swift`, `Views/Dashboard/PersonalInsightsCard.swift`, `Views/PracticeDetailView.swift`, `Views/Components/PracticeCard.swift`, `Views/Components/BreathingAnimation.swift`, `Views/Components/ConfettiView.swift`, `Views/Components/ImagePicker.swift`, `Views/Session/PlanFlowView.swift`, `Views/Session/SessionCoordinatorView.swift`, `Views/Session/SessionOnboardView.swift`, `Views/Session/SessionStartView.swift`, `Views/Session/SessionEndView.swift`, `Views/MomentsView.swift`, `Views/Moments/MomentDetailSheet.swift`, `Views/ProfileEditView.swift`
