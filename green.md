# GreenAura — Complete Codebase Understanding & Technical Audit

> **Scope & Verification Note:** This audit was produced from full static inspection of all 18 Swift files, asset catalogs, property lists, and documentation files in the repository. Running `swiftc -typecheck` inside the current environment failed during SwiftUI macro expansion (`SwiftUIMacros.StateMacro` could not be loaded by `swift-plugin-server`), and `xcodebuild` could not connect to CoreSimulator services; runtime compilation and Simulator execution should be verified directly in Xcode.

---

## Phase 1: Complete Repository Analysis

### 1.1 Project Packaging & Configuration
- **Package Format:** Swift Playgrounds App Package (`GreenAura.swiftpm/Package.swift`), `swift-tools-version: 6.2`.
- **Platform & Product:** `.iOS("18.1")`, single `.iOSApplication` product named `GreenAura` (`AppModule` executable target at `.`), `appCategory: .healthcareFitness`, supporting `.pad` and `.phone` across portrait and landscape orientations.
- **Compiler Settings:** `.enableUpcomingFeature("BareSlashRegexLiterals")`.
- **Dependencies:** Zero third-party Swift Package Manager dependencies.
- **Targets & Extensions:** Single `AppModule` target only. No unit/UI test targets, no `.xcodeproj` (auto-generated SwiftPM workspace under `.swiftpm/xcode/`), and no app extensions (no Widgets, WatchOS app, or Notification Service Extension).
- **Declared Capabilities (`Package.swift`):**
  - `.camera`: `"We need camera access to capture your 'After' glow photos."`
  - `.photoLibrary`: `"We need access to your photos to save and display your mindful moments."`

### 1.2 Frameworks Used
- `SwiftUI` — Primary UI layer across all views.
- `Foundation` — Dates, `DateFormatter`, `Calendar`, `UserDefaults`, `UUID`.
- `AVFoundation` — Looping background MP3 playback via `AVAudioPlayer` (`AudioManager.swift`).
- `UserNotifications` — Foreground notification delegate (`MyApp.swift`) and local notification scheduling (`NotificationManager.swift`).
- `UIKit` — `UIImagePickerController` (`ImagePicker.swift`), `UIColor`, `UIScreen`, `UIDevice`, `UIBezierPath`, `UIRectCorner`, `UIImpactFeedbackGenerator`, and `UINotificationFeedbackGenerator`.
- `PhotosUI` — Imported in 4 files (`DataModel.swift`, `ProfileEditView.swift`, `SessionOnboardView.swift`, `SessionStartView.swift`, `SessionEndView.swift`) but **unused** (photo selection uses `UIImagePickerController` instead of `PhotosPicker`).

### 1.3 File Inventory

| Path | Role |
| :--- | :--- |
| `GreenAura.swiftpm/Package.swift` | SwiftPM app manifest, capabilities, iOS 18.1 target |
| `GreenAura.swiftpm/MyApp.swift` | `@main` entry (`GreenAuraApp`) & `NotificationDelegate` |
| `GreenAura.swiftpm/Models/DataModel.swift` | Models (`Moment`, `Practice`, `ScheduledSession`, `SessionStatus`, `SessionProgress`), static practice catalog (`allPractices`), and singletons (`MomentManager`, `AppNavigationManager`) |
| `GreenAura.swiftpm/Managers/AudioManager.swift` | `AVAudioPlayer` wrapper for looping `homecoming-tranquilium.mp3` |
| `GreenAura.swiftpm/Managers/NotificationManager.swift` | Local notification permission requests & session alerts |
| `GreenAura.swiftpm/Views/ContentView.swift` | Root gate between `OnboardingView` and 2-tab `TabView` |
| `GreenAura.swiftpm/Views/OnboardingView.swift` | 3-page onboarding carousel (`OnboardingView`, `OnboardingPageView`) |
| `GreenAura.swiftpm/Views/TheBlendView.swift` | Main dashboard, weekly strip, Aura visualizer, session list (`SessionRow`, `CalendarDay`), and practice carousel |
| `GreenAura.swiftpm/Views/MomentsView.swift` | Memory timeline (`MomentsView`, `MemoryCard`, `BranchPath`) |
| `GreenAura.swiftpm/Views/PracticeDetailView.swift` | Practice details view & `RoundedCorner` shape |
| `GreenAura.swiftpm/Views/ProfileEditView.swift` | Profile sheet for Name, Email, Gender, and Photo |
| `GreenAura.swiftpm/Views/Session/PlanFlowView.swift` | Modal scheduler for one-time or repetitive sessions |
| `GreenAura.swiftpm/Views/Session/SessionOnboardView.swift` | Pre-session configuration (practice, duration, optional "Before" photo) |
| `GreenAura.swiftpm/Views/Session/SessionStartView.swift` | Active breathing session timer, audio, and `BreathingAnimation` |
| `GreenAura.swiftpm/Views/Session/SessionEndView.swift` | Post-session celebration, Aura growth animation, and "After" photo capture |
| `GreenAura.swiftpm/Views/Components/ConfettiView.swift` | Animated confetti overlay (`ConfettiView`, `ConfettiPiece`) |
| `GreenAura.swiftpm/Views/Components/ImagePicker.swift` | `UIViewControllerRepresentable` wrapper for `UIImagePickerController` |
| `GreenAura.swiftpm/Views/Components/PracticeCard.swift` | Horizontal card tile for practices |
| `GreenAura.swiftpm/Resources/homecoming-tranquilium.mp3` | 8.0 MB ambient audio track |
| `GreenAura.swiftpm/Assets.xcassets/` | App icon (`logo.png`), 3 onboarding PNGs (`start_1..3`), 2 avatar PNGs (`male`, `female`), 5 practice HEICs |
| `README.md` | Project story, feature overview, and setup instructions |
| `PROTOTYPE.md` | Figma prototype link |

### 1.4 Assets, Storage, ML, & Dead Code Observations
- **Assets (~21 MB total):** Heavy uncompressed PNGs (`logo.png` 1.9 MB, `male.png` 2.7 MB, `female.png` 2.7 MB, `start_1.png` 2.6 MB, `start_2.png` 1.0 MB, `start_3.png` 1.2 MB) mapped only to `1x` image slots (with `start_2` omitting scale), plus 5 HEIC practice cards (~94–277 KB) and an 8.0 MB MP3. No `.colorset` color assets or custom fonts exist.
- **Storage & ML:** Zero Core Data, SwiftData, Core ML, Create ML, or `.mlmodel`/`.mlpackage` files.
- **Unused / Unfinished Code:**
  - `PracticeDetailView.swift`: `@State private var showOnboard = false` is declared and never referenced; `Spacer(minLength: 120)` leaves empty space at the bottom where a "Start Practice" button was likely intended.
  - `DataModel.swift`: `Moment.image: UIImage?` is never read anywhere (`MemoryCard` only inspects `beforeImage` and `afterImage`).
  - `SessionEndView.swift`: `@State private var auraBlur: CGFloat = 0.0` is animated to `25.0` on appear, but never passed into any `.blur(...)` modifier.
  - `ConfettiView.swift`: `@State private var animate = false` is never used.
  - `DataModel.swift` / `TheBlendView.swift`: `SessionProgress.motivationalMessage` is never displayed (`TheBlendView` uses its own `auraMotivation` computed property).

---

## Phase 2: Understanding the Existing Application

### 2.1 Concept & Target Audience
- **Original Problem:** Screen fatigue, digital overstimulation, and disconnection from nature. GreenAura attempts to encourage mindful pauses, traditional yogic breathwork, and nature connection (notably **Bio-Dialogue**, sitting and speaking/breathing near a plant) paired with visual consistency ("Green Aura") and "Before & After" reflection photos ("Moments").
- **Original Audience:** Built explicitly for **Apple Swift Student Challenge (SSC) judges** as a demoable general mindfulness app (evidenced by hardcoded `"Judge Session"`, `"Judge Reviewer"`, `"judge@apple.com"`, `"30 Sec (Demo)"`, and a 1-second `"judge-now"` welcome notification).
- **Gap vs. Revamped Vision:** There are currently **no student-specific mental wellness features**—no stress/anxiety/mood check-ins, journaling, academic pressure support, trend analytics, or non-clinical support resources.

### 2.2 App Launch & Navigation Flow
1. `GreenAuraApp` (`MyApp.swift`) mounts `ContentView` and sets `UNUserNotificationCenter.current().delegate = delegate` on `.onAppear` so foreground notifications display `.banner`, `.sound`, and `.badge`.
2. `ContentView` checks `@AppStorage("hasCompletedOnboarding")`:
   - `false`: Displays `OnboardingView`, which sets `hasCompletedOnboarding = true` on **Skip** or **Begin Your Journey**.
   - `true`: Displays a 2-tab `TabView` bound to `AppNavigationManager.shared.selectedTab`:
     - **Tab 0:** `TheBlendView` (inside `NavigationStack`)
     - **Tab 1:** `MomentsView` (inside `NavigationStack`)
3. On `TheBlendView`, a default `"Judge Session"` scheduled for `Date()` is immediately inside its 5-minute live window (`isWithinBuffer == true`), showing a green **Start** button.
4. Tapping **Start** launches a 3-layer nested `.fullScreenCover` chain:
   `SessionOnboardView` → `SessionStartView` → `SessionEndView` → saves `Moment` to `MomentManager.shared` → sets `selectedTab = 1` → unwinds covers to reveal **Moments**.

### 2.3 Screen-by-Screen Feature Inventory

#### 1. `OnboardingView` (`Views/OnboardingView.swift`)
- **Purpose:** Introduces GreenAura's three pillars ("The GreenAura", "The Blend", "Moments").
- **UI Components:** Top-right "Skip" button, `.page`-styled `TabView` with 3 `OnboardingPageView` slides (`start_1`, `start_2`, `start_3`), and a bottom rounded green "Next" / "Begin Your Journey" CTA.
- **Navigation & Data:** Invokes `startAction` closure to set `@AppStorage("hasCompletedOnboarding") = true`.
- **Status:** **Implemented.** (Note: `start_3.png` displays static illustrative metrics `"20 Sessions"`, `"48 Minutes"`, `"+15% Growth"` that do not reflect real app tracking.)

#### 2. `TheBlendView` (`Views/TheBlendView.swift`)
- **Purpose:** Primary dashboard displaying weekly consistency, Aura resonance, scheduled sessions, and curated practices.
- **UI Components:**
  - Header ("The Blend / Your Daily Flow") + circular profile photo button.
  - 7-day current-week strip (`CalendarDay` for Sun–Sat) with status dots (`.yellow` scheduled, `.green` attended, `.red` skipped).
  - "My Aura" section with info alert button, pulsing green circle glow behind `male` or `female` illustration, gradient progress bar, percentage label, and tier motivation string.
  - "My Sessions" `List` with `+` button (`PlanFlowView`), swipe-to-delete `.onDelete`, and `SessionRow` cards.
  - "Suggested Practices" horizontal `ScrollView` of `PracticeCard` links.
- **Interactions & Data:** All profile fields (`profileName`, `profileEmail`, `profileGender`, `profilePhoto`) and `scheduledSessions` are local `@State` properties. A 30-second `Timer.publish` updates `lastRefresh` to re-evaluate `isWithinBuffer`. Requests notification permission and schedules alerts `.onAppear`.
- **Status:** **Partially Implemented.** UI and current-week math work in-memory during a single run, but **all sessions, attendance records, and profile edits are lost on app restart**. `"Judge Session"` forces `endPercentage = 1.0`. Non-live rows always display `"Upcoming"` even if already attended or skipped today.

#### 3. `PlanFlowView` (`Views/Session/PlanFlowView.swift`)
- **Purpose:** Modal sheet to schedule a new `"One-time Ritual"` or `"Daily Flow"` session.
- **UI Components:** Segmented `ScheduleType` picker (`One Time` / `Repetitive`), wheel `DatePicker`, 7 circular weekday toggles (`S M T W T F S`), "Confirm Schedule" button, and toolbar "Cancel".
- **Interactions & Data:** Calls `NotificationManager.shared.scheduleNotifications(for:)` and passes the new `ScheduledSession` back to `TheBlendView` via `onConfirm`.
- **Status:** **Partially Implemented.** No custom title input, no practice linking, no validation against empty `selectedDays` in `.repetitive` mode, and `NotificationManager` ignores `repeatDays`.

#### 4. `PracticeDetailView` (`Views/PracticeDetailView.swift`) & `PracticeCard` (`Views/Components/PracticeCard.swift`)
- **Purpose:** Shows detailed background and instructions for the 5 hardcoded practices (`Heartfulness`, `Bio-Dialogue`, `Brahmari`, `Kapalbhati`, `Anulom Vilom`).
- **UI Components:** Full-bleed header image, overlapping white rounded container (`RoundedCorner`), category badge, title, "The Essence" description, and "The Practice" numbered steps parsed by splitting `importance` on `"\n\nHow to Practice:\n"`.
- **Navigation & Data:** Pushed via `NavigationLink` from `TheBlendView`; reads static `allPractices`.
- **Status:** **UI-Only / Incomplete.** Contains dead `@State private var showOnboard = false` and unused bottom padding, with no action button to start the viewed practice.

#### 5. `ProfileEditView` (`Views/ProfileEditView.swift`) & `ImagePicker` (`Views/Components/ImagePicker.swift`)
- **Purpose:** Allows updating user name, email, gender (`Male`, `Female`, `Prefer Not to Say`), and profile photo.
- **UI Components:** Circular avatar button with badge overlay, `LabeledContent` text fields and gender menu picker, "Done" toolbar button, confirmation dialog for Camera vs. Photo Library.
- **Interactions & Data:** Writes directly to `@Binding` properties on `TheBlendView`.
- **Status:** **Partially Implemented.** In-memory only (resets on relaunch), lacks email/name validation, and lacks camera availability checks.

#### 6. `SessionOnboardView` (`Views/Session/SessionOnboardView.swift`)
- **Purpose:** Pre-session configuration before entering breathing focus mode.
- **UI Components:** Circular back button, practice menu picker (5 suggested practices), discrete duration slider (`30 Sec (Demo)`, `5`, `10`, `15`, `30` mins), "Capture Moments" toggle with optional "Before" photo selector, and "Start Session" button.
- **Navigation & Data:** Presents `SessionStartView` via `.fullScreenCover`.
- **Status:** **Implemented.** Always defaults to the first suggested practice (`Heartfulness`) rather than reflecting a specific session or practice.

#### 7. `SessionStartView` (`Views/Session/SessionStartView.swift`)
- **Purpose:** Distraction-free active meditation/breathing timer with audio and animated breath cues.
- **UI Components:** Black background, `BreathingAnimation` (concentric pulsing green/mint circles on a 4-second `easeInOut` autoreversing loop), `MM:SS` monospaced countdown, and "Double Tap to Dismiss" label.
- **Interactions & Data:** Instantiates `@StateObject AudioManager` (`homecoming-tranquilium.mp3`), triggers `UIImpactFeedbackGenerator`, runs a 1-second `Task.sleep` countdown loop, and presents `SessionEndView` on completion.
- **Status:** **Implemented with Bugs.** Countdown `Task` is not cancelled on dismiss/disappear; double-tapping marks the session as `dismissedDates` for the entire day; all 5 practices share the identical 4s animation; no pause or mute control.

#### 8. `SessionEndView` (`Views/Session/SessionEndView.swift`) & `ConfettiView` (`Views/Components/ConfettiView.swift`)
- **Purpose:** Celebrates session completion, animates Aura resonance growth, captures an optional "After Glow" photo, and records a `Moment`.
- **UI Components:** 60-piece `ConfettiView` overlay, animated glowing Aura figure + progress bar (`startPercentage` → `endPercentage`), dynamic motivational text, "Capture Your After Glow" photo button, and "Check out Moments" CTA.
- **Interactions & Data:** Inserts a `Moment(sessionTitle: practiceName, ...)` into `MomentManager.shared`, sets `AppNavigationManager.shared.selectedTab = 1`, sets `isCompleted = true`, and dismisses the nested cover stack.
- **Status:** **Implemented (Volatile).** Data is held only in RAM; `"Judge Session"` forces `0% → 100%`.

#### 9. `MomentsView` (`Views/MomentsView.swift`)
- **Purpose:** Displays completed sessions as a visual growth story along a wooden branch.
- **UI Components:** `BranchPath` curved `Shape`, staggered & tilted (`-3°` / `+3°`) `MemoryCard`s showing Before/After split photos (or single photo / leaf placeholder), title, date, and start–end times.
- **Interactions & Data:** Observes `MomentManager.shared.moments` (seeded with 1 dummy `"Morning Meditation"` entry).
- **Status:** **Prototype / Partial.** Cards are non-interactive (cannot tap to expand, edit, share, or delete), not persisted to disk, and `BranchPath` height (`count * 250`) does not dynamically match card layout height.

---

## Phase 3: Technical Architecture

### 3.1 Architectural Pattern & Data Flow
- **Pattern:** **View-centric SwiftUI + Singleton Managers** (no ViewModels). Domain logic (aura math, calendar week generation, status aggregation) resides inside `TheBlendView` and `ScheduledSession`.
- **State Management:**
  - `@AppStorage("hasCompletedOnboarding")` in `ContentView`.
  - `ObservableObject` singletons (`MomentManager.shared`, `AppNavigationManager.shared`, `NotificationManager.shared`).
  - Local `@State` in `TheBlendView` propagated via `@Binding` and completion closures (`onConfirm`, `onDismiss`).
- **Persistence:** Only two `UserDefaults` booleans (`"hasCompletedOnboarding"` and `"judgeNotificationSent"`). All user sessions, profile attributes, and `Moment` images live strictly in RAM.
- **Dependency Injection:** None; relies on `.shared` singletons and direct instantiation (`@StateObject private var audioManager = AudioManager()`).
- **Error Handling:** Minimal; `AudioManager` prints errors to stdout, `NotificationManager` returns `false` on authorization errors and ignores `center.add(request)` failures. No user-facing permission denial or failure alerts exist.

### 3.2 Key File Dependencies
- `MyApp.swift` → `ContentView` → `OnboardingView` / (`TheBlendView` + `MomentsView`).
- `Models/DataModel.swift` is the central schema & state hub consumed by `TheBlendView`, `MomentsView`, `PracticeDetailView`, `PracticeCard`, `NotificationManager`, `PlanFlowView`, `SessionOnboardView`, `SessionStartView`, and `SessionEndView`.

---

## Phase 4: UI/UX and Design Analysis

### 4.1 Visual System
- **Color Palette:** Off-white background `Color(red: 0.98, green: 0.99, blue: 0.98)`, `.green` / `.mint` accents, deep forest greens (`0.2, 0.5, 0.3` and `0.1, 0.4, 0.2`), branch brown (`0.35, 0.25, 0.15`), semantic dots (`.yellow`, `.green`, `.red`), and `.black` focus canvas.
- **Typography:** System SF font with `.rounded` metrics and `.monospaced` countdowns.
- **Responsiveness:** `PracticeCard` and `PracticeDetailView` branch on `UIDevice.current.userInterfaceIdiom == .pad`, while `TheBlendView` relies on `UIScreen.main.bounds.width` and `SessionEndView` hardcodes `300pt` widths.

### 4.2 Strengths to Preserve vs. Areas to Improve
- **Preserve:**
  - The serene off-white & botanical green palette and dark-canvas breathing immersion.
  - The **Branch Path** storytelling timeline in `MomentsView` and the **Before/After** reflection concept.
  - The 5 curated practices—especially **Bio-Dialogue**—which differentiate GreenAura from generic timer apps.
- **Improve:**
  - **Dark Mode Support:** Currently broken across `TheBlendView`, `MomentsView`, `PracticeDetailView`, `PlanFlowView`, and `SessionOnboardView` due to hardcoded white/off-white backgrounds and `.black` foreground colors.
  - **Visual Consistency:** Unify illustration styles (currently mixing 3D characters, watercolor vectors, and hyper-real portraits) and provide an inclusive neutral aura figure for `"Prefer Not to Say"` (currently falls back to `"male"`).
  - **Accessibility:** Add VoiceOver labels/hints for custom controls (profile button, `+` button, calendar dots, weekday taps, double-tap dismiss) and honor `@Environment(\.accessibilityReduceMotion)` in `BreathingAnimation` and `ConfettiView`.

---

## Phase 5: Machine Learning Readiness

### 5.1 Current Readiness Assessment
- **Existing ML:** None (no Core ML, Create ML, `NaturalLanguage`, `Vision`, `Speech`, `SoundAnalysis`, or `FoundationModels`).
- **Existing Data Pipeline:** None (no mood logs, stress ratings, journaling inputs, or persistent time-series storage).
- **Reusable Hooks:** `Practice` categories (`Healing`, `Connection`, `Calm`, `Energy`, `Balance`) and the pre/post-session lifecycle (`SessionOnboardView` → `SessionStartView` → `SessionEndView` → `Moment`) provide clean extension points for structured student check-ins and recommendations.

### 5.2 Future On-Device ML Integration Points
1. **On-Device Emotion & Sentiment Analysis:** Use `NaturalLanguage` (`NLTagger`, sentiment/embeddings) or a Core ML text classifier (plus Apple `FoundationModels` on supported devices) on optional pre/post-session student reflections to identify stress/overwhelm themes 100% locally.
2. **Mood & Stress Pattern Recognition:** Persist structured check-ins (calm/stress/energy ratings, timestamps, skipped/attended context, optional opt-in `HealthKit` mindfulness/sleep/HRV data) in SwiftData to surface gentle behavioral patterns over time.
3. **Personalized Practice Recommendations:** Use a context-aware Core ML / Create ML ranker or hybrid rules+ML model to suggest the best practice and duration (e.g., *Brahmari* for acute anxiety, *Kapalbhati* for morning fatigue, *Bio-Dialogue* for grounding/isolation) instead of defaulting to `Heartfulness` + 30s.
4. **Intelligent Journaling Insights:** Extract recurring themes and reflection prompts attached to `Moment` cards on the Branch Path.

### 5.3 Ethical & Clinical Guardrails
- **Non-Diagnostic Framing:** Never diagnose depression, anxiety disorders, or medical conditions. Frame outputs strictly as supportive wellness insights (*"You've felt overwhelmed several evenings this week — want to try a 3-minute grounding breath?"*).
- **Privacy First:** Keep all inference, journal text, and photos strictly on-device with zero third-party telemetry.
- **Crisis-Safe Routing:** If on-device analysis detects severe distress or self-harm language, bypass gamified celebrations (confetti/percentages) and calmly present verified student/crisis support resources (e.g., 988 / campus counseling).

---

## Phase 6: Problems & Technical Debt Audit

### 6.1 Critical Bugs & Broken Functionality
1. **Complete Lack of Persistence (`TheBlendView.swift`, `DataModel.swift`):** Sessions, attendance, profile details, and `Moment` photos reset on every app launch; keeping full `UIImage` instances in `MomentManager.shared.moments` also risks memory bloat.
2. **Broken Repetitive Notification Scheduling (`NotificationManager.swift`):**
   - `UNCalendarNotificationTrigger` only uses `[.hour, .minute]`, ignoring `session.repeatDays` (causes weekday-specific sessions to fire daily).
   - `guard triggerDate > Date() else { continue }` skips scheduling repetitive notifications if today's time has already passed.
3. **Orphaned Timer `Task` & Accidental Lockout (`SessionStartView.swift`):**
   - The `Task.sleep` countdown loop is not stored or cancelled on dismiss/disappear.
   - Double-tapping to exit calls `onDismiss?()`, adding today to `dismissedDates` and preventing the user from restarting the session today.
4. **Strict 5-Minute Start Window & Misleading Status (`DataModel.swift`, `TheBlendView.swift`):**
   - Sessions can only be started during the 5-minute `isWithinBuffer` window; no manual "Start anytime" option exists.
   - Non-live `SessionRow`s display `"Upcoming"` even when already `.attended` or `.skipped`.
5. **Camera Crash Risk (`ImagePicker.swift`, `ProfileEditView.swift`, `SessionOnboardView.swift`, `SessionEndView.swift`):** Passing `.camera` to `UIImagePickerController` without `UIImagePickerController.isSourceTypeAvailable(.camera)` crashes on Simulators and camera-less devices.
6. **Invalid Repetitive Schedule Creation (`PlanFlowView.swift`):** Allows confirming `.repetitive` sessions with zero weekdays selected, and `in: Date()...` restricts picking earlier times-of-day for recurring routines.
7. **Force-Unwrap Risk (`TheBlendView.swift`):** `scheduledSessions[selectedSessionIndex!]` inside `.fullScreenCover` can crash if the array mutates out of sync.
8. **Audio Session Configuration Missing (`AudioManager.swift`):** `AVAudioSession` is never configured (`.playback`), so the iPhone silent switch mutes session audio, and `stopSound()` is omitted from `.onDisappear`.

### 6.2 Deprecations, Concurrency, & Architecture Debt
- **Deprecated APIs:**
  - `.accentColor(.green)` (`ContentView.swift`, `SessionOnboardView.swift`) → replace with `.tint(.green)`.
  - `UIScreen.main.bounds.width` (`TheBlendView.swift`) → replace with `GeometryReader` / container sizing.
  - Custom `UIRectCorner`/`UIBezierPath` `RoundedCorner` (`PracticeDetailView.swift`) → replace with `UnevenRoundedRectangle`.
  - `UIImagePickerController` for photo library → replace with native `PhotosPicker` (`PhotosUI`).
- **Swift 6 Concurrency:**
  - `NotificationDelegate` (`MyApp.swift`) lacks `@MainActor` / `Sendable` annotations.
  - Inconsistent `@MainActor` isolation across Views; `SessionEndView` uses `DispatchQueue.main.asyncAfter` instead of cancellable Swift Concurrency tasks.
  - Legacy `ObservableObject` singletons instead of `@Observable` environment-injected services.
- **Performance & Layout Debt:**
  - `Date.format(_:)` (`DataModel.swift`) instantiates a new `DateFormatter` on every call inside `ForEach` loops.
  - `MomentsView` `BranchPath` height (`count * 250`) is hardcoded and decouples from actual card stack height.
  - Three nested `.fullScreenCover` modals complicate state unwinding.
  - Hardcoded SSC `"Judge Session"` / `"Judge Reviewer"` demo state is baked directly into production code.
