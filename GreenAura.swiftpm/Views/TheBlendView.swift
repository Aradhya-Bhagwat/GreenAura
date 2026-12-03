import SwiftData
import SwiftUI

private struct SessionLaunchRequest: Identifiable {
    let id = UUID()
    let practice: Practice?
    let routine: ScheduledRoutine?
}

@MainActor
struct TheBlendView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(NotificationManager.self) private var notificationManager
    @Environment(ImageStorageService.self) private var imageStorage

    @Query private var profiles: [UserProfile]
    @Query(sort: \QuestionnaireSnapshot.completedAt, order: .reverse) private var snapshots: [QuestionnaireSnapshot]
    @Query(sort: \ScheduledRoutine.scheduledDate) private var routines: [ScheduledRoutine]
    @Query(sort: \SessionRecord.startedAt, order: .reverse) private var sessionRecords: [SessionRecord]

    @State private var viewModel = DashboardViewModel()
    @State private var showPlanFlow = false
    @State private var showQuickBreath = false
    @State private var isProfileEditPresented = false
    @State private var showQuestionnaireSheet = false
    @State private var showAuraInfo = false
    @State private var selectedRoutineForDetail: ScheduledRoutine?
    @State private var launchRequest: SessionLaunchRequest?

    private var profile: UserProfile? { profiles.first }
    private var ageGroup: AgeGroup { profile?.ageGroup ?? .adult }
    private var gender: GenderOption { profile?.gender ?? .preferNotToSay }
    private var completedSnapshot: QuestionnaireSnapshot? {
        snapshots.first(where: \.isCompleted)
    }
    private var isRegularWidth: Bool {
        horizontalSizeClass == .regular
    }

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 30)) { context in
                let now = context.date
                let progress = viewModel.weeklyProgressSummary(
                    routines: routines,
                    records: sessionRecords,
                    referenceDate: now
                )
                let auraPercentage = viewModel.calculateAuraPercentage(
                    routines: routines,
                    records: sessionRecords,
                    referenceDate: now
                )
                let rankedPractices = viewModel.recommendations(
                    profile: profile,
                    snapshot: completedSnapshot,
                    records: sessionRecords,
                    now: now
                )
                let insights = viewModel.insightsSummary(
                    from: sessionRecords,
                    ageGroup: ageGroup,
                    now: now
                )

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        headerSection(now: now)

                        if completedSnapshot == nil {
                            incompleteQuestionnaireBanner
                        }

                        if isRegularWidth {
                            HStack(alignment: .top, spacing: 18) {
                                todaySection(rankedPractices: rankedPractices)
                                    .frame(maxWidth: .infinity)
                                AuraVisualizerCard(
                                    gender: gender,
                                    progress: progress,
                                    auraPercentage: auraPercentage,
                                    motivationText: viewModel.auraMotivation(for: progress, ageGroup: ageGroup),
                                    reduceMotionPreference: profile?.reduceMotionEnabled ?? false,
                                    onInfoTap: { showAuraInfo = true }
                                )
                                .frame(maxWidth: .infinity)
                            }
                            .padding(.horizontal)
                        } else {
                            todaySection(rankedPractices: rankedPractices)
                                .padding(.horizontal)

                            AuraVisualizerCard(
                                gender: gender,
                                progress: progress,
                                auraPercentage: auraPercentage,
                                motivationText: viewModel.auraMotivation(for: progress, ageGroup: ageGroup),
                                reduceMotionPreference: profile?.reduceMotionEnabled ?? false,
                                onInfoTap: { showAuraInfo = true }
                            )
                            .padding(.horizontal)
                        }

                        QuickActivitiesBar(actions: viewModel.quickActivities(for: ageGroup)) { action in
                            handleQuickAction(action)
                        }

                        WeeklyRhythmStrip(
                            weekDates: viewModel.fetchCurrentWeek(from: now),
                            statusProvider: { date in
                                viewModel.getStatusForDate(date, routines: routines, now: now)
                            }
                        )

                        myPlanSection(now: now)

                        recommendedActivitiesSection(ranked: rankedPractices)

                        PersonalInsightsCard(insights: insights)

                        Spacer(minLength: 32)
                    }
                    .frame(maxWidth: 1000)
                    .frame(maxWidth: .infinity)
                }
                .background(AuraTheme.background.ignoresSafeArea())
            }
        }
        .sheet(isPresented: $showPlanFlow) {
            PlanFlowView()
        }
        .sheet(isPresented: $isProfileEditPresented) {
            if let profile {
                ProfileEditView(profile: profile)
            }
        }
        .sheet(isPresented: $showQuestionnaireSheet) {
            if let profile {
                QuestionnaireFlowView(
                    profile: profile,
                    existingSnapshot: snapshots.first,
                    isPresentedAsSheet: true
                )
            }
        }
        .sheet(item: $selectedRoutineForDetail) { routine in
            RoutineDetailSheet(
                routine: routine,
                todayStatus: routine.status(for: Date(), now: Date()),
                onStartSession: {
                    launchRequest = SessionLaunchRequest(practice: routine.practice, routine: routine)
                }
            )
        }
        .fullScreenCover(isPresented: $showQuickBreath) {
            QuickBreathingSheet(
                ageGroup: ageGroup,
                reduceMotionPreference: profile?.reduceMotionEnabled ?? false
            )
        }
        .fullScreenCover(item: $launchRequest) { request in
            let now = Date()
            let startPct = viewModel.calculateAuraPercentage(
                routines: routines,
                records: sessionRecords,
                referenceDate: now
            )
            let endPct = viewModel.calculateAuraPercentage(
                routines: routines,
                records: sessionRecords,
                referenceDate: now,
                includingRoutineID: request.routine?.id
            )
            SessionCoordinatorView(
                initialPractice: request.practice ?? request.routine?.practice,
                routine: request.routine,
                startPercentage: startPct,
                endPercentage: endPct
            )
        }
        .onAppear {
            Task {
                if (profile?.notificationsEnabled ?? false) && (profile?.gentleRemindersEnabled ?? true) {
                    let granted = await notificationManager.requestPermission()
                    if granted {
                        notificationManager.rescheduleAll(routines: routines)
                    }
                }
            }
        }
        .alert("Aura Resonance", isPresented: $showAuraInfo) {
            Button("Got it", role: .cancel) {}
        } message: {
            Text("Your Aura reflects real sessions completed this week—either planned routines you finished or spontaneous mindful pauses.")
        }
    }

    private func headerSection(now: Date) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("The Blend")
                    .font(.system(size: 34, weight: .bold))
                Text(viewModel.personalizedGreeting(for: profile, now: now))
                    .font(.headline)
                Text(viewModel.supportiveSubtitle(for: ageGroup, now: now))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                isProfileEditPresented = true
            } label: {
                avatarView
                    .frame(width: 48, height: 48)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(AuraTheme.borderSubtle, lineWidth: 1))
            }
            .accessibilityLabel("Open profile and settings")
        }
        .padding(.horizontal)
        .padding(.top, 20)
    }

    @ViewBuilder
    private var avatarView: some View {
        if let avatar = imageStorage.loadImage(named: profile?.avatarFilename) {
            Image(uiImage: avatar)
                .resizable()
                .scaledToFill()
        } else {
            Image(systemName: "person.crop.circle.fill")
                .resizable()
                .scaledToFit()
                .foregroundStyle(AuraTheme.primaryGreen.opacity(0.75))
        }
    }

    private var incompleteQuestionnaireBanner: some View {
        HStack(spacing: 14) {
            Image(systemName: "sparkles")
                .font(.title2)
                .foregroundStyle(AuraTheme.primaryGreen)

            VStack(alignment: .leading, spacing: 4) {
                Text("Personalise Your Blend")
                    .font(.subheadline.bold())
                Text("Share your routine and preferences to tailor daily practice suggestions and your weekly rhythm.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button("Start") {
                showQuestionnaireSheet = true
            }
            .font(.caption.bold())
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(AuraTheme.deepCTA)
            .foregroundStyle(.white)
            .clipShape(Capsule())
        }
        .padding()
        .background(AuraTheme.subtleSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.primaryGreen.opacity(0.25), lineWidth: 1))
        .padding(.horizontal)
    }

    @ViewBuilder
    private func todaySection(rankedPractices: [RecommendedPractice]) -> some View {
        if let topRecommendation = rankedPractices.first {
            todaysMeditationCard(recommended: topRecommendation)
        } else {
            VStack(alignment: .leading, spacing: 10) {
                Label("Today's Recommended Practice", systemImage: "leaf.circle")
                    .font(.headline)
                Text("No recommendation is ready yet. Try a 1-minute Quick Breath or explore practices below.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button("Try 1-Min Quick Breath") {
                    showQuickBreath = true
                }
                .buttonStyle(.borderedProminent)
                .tint(AuraTheme.deepCTA)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AuraTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: AuraTheme.cardCornerRadius))
            .overlay(RoundedRectangle(cornerRadius: AuraTheme.cardCornerRadius).stroke(AuraTheme.borderSubtle, lineWidth: 1))
        }
    }

    private func todaysMeditationCard(recommended: RecommendedPractice) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Today's Recommendation", systemImage: "sparkles")
                    .font(.caption.bold())
                    .foregroundStyle(AuraTheme.primaryGreen)
                Spacer()
                Text("\(recommended.practice.category) • \(recommended.recommendedDurationMinutes) min")
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(AuraTheme.primaryGreen.opacity(0.14))
                    .foregroundStyle(AuraTheme.primaryGreen)
                    .clipShape(Capsule())
            }

            HStack(spacing: 14) {
                Image(recommended.practice.imageName)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 70, height: 70)
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                VStack(alignment: .leading, spacing: 4) {
                    Text(recommended.practice.name)
                        .font(.title3.bold())
                    Text(recommended.explanationSummary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }
            }

            Button {
                launchRequest = SessionLaunchRequest(practice: recommended.practice, routine: nil)
            } label: {
                Label("Start \(recommended.practice.name)", systemImage: "play.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(AuraTheme.deepCTA)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
        }
        .padding()
        .background(AuraTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: AuraTheme.cardCornerRadius))
        .overlay(RoundedRectangle(cornerRadius: AuraTheme.cardCornerRadius).stroke(AuraTheme.borderSubtle, lineWidth: 1))
    }

    private func myPlanSection(now: Date) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Weekly Wellness Plan")
                        .font(.headline)
                    if let next = viewModel.nextUpcomingRoutine(from: routines, now: now) {
                        Text("Next: \(next.practice?.name ?? next.title) at \(next.scheduledDate.shortTimeString)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Button {
                    showPlanFlow = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundStyle(AuraTheme.primaryGreen)
                }
                .accessibilityLabel("Add scheduled routine")
            }
            .padding(.horizontal)

            if routines.isEmpty {
                VStack(spacing: 12) {
                    Text("No weekly plan scheduled yet")
                        .font(.subheadline.weight(.semibold))
                    Text("Generate a balanced weekly rhythm from your wellness profile or add your own custom session anytime.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)

                    HStack(spacing: 12) {
                        if let profile, completedSnapshot != nil {
                            Button("Generate Weekly Plan") {
                                viewModel.generateAndSaveWeeklyPlan(
                                    profile: profile,
                                    snapshot: completedSnapshot,
                                    existingRoutines: routines,
                                    records: sessionRecords,
                                    modelContext: modelContext,
                                    notificationManager: notificationManager
                                )
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(AuraTheme.deepCTA)
                        } else {
                            Button("Complete Profile") {
                                showQuestionnaireSheet = true
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(AuraTheme.deepCTA)
                        }

                        Button("Add Custom") {
                            showPlanFlow = true
                        }
                        .buttonStyle(.bordered)
                        .tint(AuraTheme.primaryGreen)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(AuraTheme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.borderSubtle, lineWidth: 1))
                .padding(.horizontal)
            } else {
                VStack(spacing: 10) {
                    ForEach(routines) { routine in
                        let todayStatus = routine.status(for: now, now: now)
                        let isLive = routine.isWithinRecommendedWindow(now: now)
                        SessionRow(
                            title: routine.title,
                            practiceName: routine.practice?.name ?? "Meditation",
                            time: routine.scheduledDate.shortTimeString,
                            days: routine.scheduleType == .repetitive ? routine.formattedDays : nil,
                            todayStatus: todayStatus,
                            isRecommendedNow: isLive,
                            inspectAction: {
                                selectedRoutineForDetail = routine
                            },
                            startAction: {
                                launchRequest = SessionLaunchRequest(practice: routine.practice, routine: routine)
                            }
                        )
                    }
                }
                .padding(.horizontal)
            }
        }
    }

    private func recommendedActivitiesSection(ranked: [RecommendedPractice]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Explore Practices")
                .font(.headline)
                .padding(.horizontal)

            if ranked.isEmpty {
                Text("Practices are temporarily unavailable.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 15) {
                        ForEach(ranked) { item in
                            NavigationLink(
                                destination: PracticeDetailView(
                                    practice: item.practice,
                                    recommendationReason: item.explanationSummary
                                )
                            ) {
                                PracticeCard(
                                    practice: item.practice,
                                    reasonBadge: item.reasons.first?.text
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
    }

    private func handleQuickAction(_ action: QuickWellnessAction) {
        switch action.kind {
        case .quickBreath:
            showQuickBreath = true
        case .practice(let practice):
            launchRequest = SessionLaunchRequest(practice: practice, routine: nil)
        }
    }
}

struct SessionRow: View {
    let title: String
    let practiceName: String
    let time: String
    let days: String?
    let todayStatus: SessionStatus?
    let isRecommendedNow: Bool
    var inspectAction: () -> Void
    var startAction: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: inspectAction) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(.subheadline.bold())
                            .foregroundStyle(.primary)

                        if todayStatus == .skipped {
                            Text("Earlier")
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Color.orange.opacity(0.14))
                                .foregroundStyle(.orange)
                                .clipShape(Capsule())
                        }
                    }

                    HStack(spacing: 6) {
                        Text(practiceName)
                            .foregroundStyle(.secondary)
                        Text("• \(time)")
                            .foregroundStyle(AuraTheme.primaryGreen)
                        if let days, !days.isEmpty {
                            Text("• \(days)")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .font(.caption)
                    .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Tap to view session details")

            if todayStatus == .attended {
                Label("Done", systemImage: "checkmark.circle.fill")
                    .font(.caption.bold())
                    .foregroundStyle(.green)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.green.opacity(0.12))
                    .clipShape(Capsule())
            } else {
                Button(isRecommendedNow ? "Start Now" : "Start") {
                    startAction()
                }
                .font(.caption.bold())
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isRecommendedNow ? AuraTheme.deepCTA : AuraTheme.primaryGreen.opacity(0.16))
                .foregroundStyle(isRecommendedNow ? Color.white : AuraTheme.primaryGreen)
                .clipShape(Capsule())
            }
        }
        .padding()
        .background(AuraTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 15))
        .overlay(RoundedRectangle(cornerRadius: 15).stroke(AuraTheme.borderSubtle, lineWidth: 1))
    }
}

struct CalendarDay: View {
    let date: Date
    let status: SessionStatus?
    private var isToday: Bool { Calendar.current.isDateInToday(date) }

    private var dotColor: Color {
        switch status {
        case .attended: return .green
        case .scheduled: return .yellow
        case .skipped: return .orange.opacity(0.75)
        case nil: return .clear
        }
    }

    private var accessibleStatusText: String {
        switch status {
        case .attended: return "completed"
        case .scheduled: return "planned"
        case .skipped: return "earlier session not logged"
        case nil: return "no sessions"
        }
    }

    var body: some View {
        VStack(spacing: 8) {
            Text(date.weekdayShortString.uppercased())
                .font(.system(size: 10, weight: .bold))
            Text(date.dayNumberString)
                .font(.system(size: 16, weight: .bold))
            Circle()
                .fill(dotColor)
                .frame(width: 6, height: 6)
        }
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(isToday ? AuraTheme.primaryGreen.opacity(0.16) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(date.longDateString), \(accessibleStatusText)")
    }
}
