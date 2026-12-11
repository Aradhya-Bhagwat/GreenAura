import SwiftData
import SwiftUI

private struct SessionLaunchRequest: Identifiable {
    let id = UUID()
    let practice: Practice?
    let routine: ScheduledRoutine?
    let origin: SessionLaunchOrigin
}

@MainActor
struct TheBlendView: View {
    @Environment(\.modelContext) private var modelContext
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

                        if !viewModel.hasCompletedTodayRecommendationOrPlan(
                            routines: routines,
                            records: sessionRecords,
                            now: now
                        ) {
                            todaySection(rankedPractices: rankedPractices)
                                .padding(.horizontal)
                        }

                        AuraVisualizerCard(
                            gender: gender,
                            progress: progress,
                            auraPercentage: auraPercentage,
                            motivationText: viewModel.auraMotivation(for: progress, ageGroup: ageGroup),
                            reduceMotionPreference: profile?.reduceMotionEnabled ?? false,
                            onInfoTap: { showAuraInfo = true }
                        )
                        .padding(.horizontal)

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
                    launchRequest = SessionLaunchRequest(practice: routine.practice, routine: routine, origin: .weeklyPlan)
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
            let isExtraQuick = request.origin == .quickWellness
            let matchedRoutine = isExtraQuick ? nil : (
                request.routine ?? viewModel.matchingPendingTodayRoutine(
                    forPracticeID: request.practice?.id,
                    routines: routines,
                    now: now
                )
            )
            let startPct = viewModel.calculateAuraPercentage(
                routines: routines,
                records: sessionRecords,
                referenceDate: now
            )
            let endPct = isExtraQuick ? startPct : viewModel.calculateAuraPercentage(
                routines: routines,
                records: sessionRecords,
                referenceDate: now,
                includingRoutineID: matchedRoutine?.id,
                includingUnlinkedPracticeID: request.practice?.id ?? matchedRoutine?.practiceId
            )
            SessionCoordinatorView(
                initialPractice: request.practice ?? matchedRoutine?.practice,
                routine: matchedRoutine,
                origin: request.origin,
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
        .sheet(isPresented: $showAuraInfo) {
            let summary = viewModel.weeklyProgressSummary(
                routines: routines,
                records: sessionRecords,
                referenceDate: Date()
            )
            AuraInfoSheet(
                gender: profile?.gender ?? .preferNotToSay,
                scheduledCount: summary.scheduledCount,
                attendedCount: summary.scheduledCount > 0 ? summary.attendedScheduledCount : min(5, summary.totalCompletedThisWeek),
                reduceMotionPreference: profile?.reduceMotionEnabled ?? false
            )
        }
    }

    private func headerSection(now: Date) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("The Blend")
                    .font(.largeTitle.bold())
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

                Spacer(minLength: 0)
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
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
                PracticeArtworkView(
                    imageName: recommended.practice.imageName,
                    width: 88,
                    height: 126,
                    cornerRadius: 14
                )

                VStack(alignment: .leading, spacing: 6) {
                    Text(recommended.practice.name)
                        .font(.title3.bold())
                    Text(recommended.practice.tagline)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AuraTheme.primaryGreen)
                    Text(recommended.explanationSummary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(4)
                }
            }

            Spacer(minLength: 0)

            Button {
                launchRequest = SessionLaunchRequest(practice: recommended.practice, routine: nil, origin: .todaysRecommendation)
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
        .frame(maxWidth: .infinity, alignment: .leading)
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
                        if next.canStart(on: now) {
                            Text("Today: \(next.practice?.name ?? next.title) • Available anytime today")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else if let nextDate = next.nextScheduledDate(from: now) {
                            Text("Next: \(next.practice?.name ?? next.title) on \(nextDate.weekdayFullString) at \(next.scheduledDate.shortTimeString)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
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
                        let canStartToday = routine.canStart(on: now)
                        let availabilityText = routine.availabilityLabel(on: now)
                        SessionRow(
                            title: routine.title,
                            practiceName: routine.practice?.name ?? "Meditation",
                            time: routine.scheduledDate.shortTimeString,
                            days: routine.scheduleType == .repetitive ? routine.formattedDays : nil,
                            todayStatus: todayStatus,
                            canStartToday: canStartToday,
                            availabilityText: availabilityText,
                            isRecommendedNow: isLive,
                            inspectAction: {
                                selectedRoutineForDetail = routine
                            },
                            startAction: {
                                launchRequest = SessionLaunchRequest(practice: routine.practice, routine: routine, origin: .weeklyPlan)
                            }
                        )
                    }
                }
                .padding(.horizontal)
            }
        }
    }

    private func recommendedActivitiesSection(ranked: [RecommendedPractice]) -> some View {
        let rankedIDs = Set(ranked.map { $0.practice.id })
        let additionalCatalog = allPractices.filter { !rankedIDs.contains($0.id) }

        return VStack(alignment: .leading, spacing: 12) {
            Text("Explore Practices")
                .font(.headline)
                .padding(.horizontal)

            if ranked.isEmpty && additionalCatalog.isEmpty {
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

                        ForEach(additionalCatalog) { practice in
                            NavigationLink(
                                destination: PracticeDetailView(
                                    practice: practice,
                                    recommendationReason: nil
                                )
                            ) {
                                PracticeCard(
                                    practice: practice,
                                    reasonBadge: (practice.requiresTeenOrAdult && ageGroup == .child) ? "Best for Ages 13+" : nil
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
            launchRequest = SessionLaunchRequest(practice: practice, routine: nil, origin: .quickWellness)
        }
    }
}

struct SessionRow: View {
    let title: String
    let practiceName: String
    let time: String
    let days: String?
    let todayStatus: SessionStatus?
    var canStartToday: Bool = true
    var availabilityText: String = ""
    let isRecommendedNow: Bool
    var inspectAction: () -> Void
    var startAction: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: inspectAction) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)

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

                    if !availabilityText.isEmpty {
                        Text(availabilityText)
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(todayStatus == .attended ? .green : (canStartToday ? AuraTheme.primaryGreen : .secondary))
                    }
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
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Color.green.opacity(0.12))
                    .clipShape(Capsule())
            } else {
                Button(isRecommendedNow && canStartToday ? "Start Now" : "Start") {
                    startAction()
                }
                .disabled(!canStartToday)
                .font(.caption.bold())
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    canStartToday
                        ? (isRecommendedNow ? AuraTheme.deepCTA : AuraTheme.primaryGreen.opacity(0.16))
                        : Color.gray.opacity(0.14)
                )
                .foregroundStyle(
                    canStartToday
                        ? (isRecommendedNow ? Color.white : AuraTheme.primaryGreen)
                        : Color.secondary.opacity(0.7)
                )
                .clipShape(Capsule())
                .accessibilityLabel(canStartToday ? "Start \(title), \(practiceName)" : "Start disabled until \(availabilityText)")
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
                .font(.caption2.bold())
            Text(date.dayNumberString)
                .font(.headline.bold())
            Circle()
                .fill(dotColor)
                .frame(width: 6, height: 6)
        }
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(isToday ? AuraTheme.subtleSurface : AuraTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(isToday ? AuraTheme.primaryGreen.opacity(0.45) : AuraTheme.borderSubtle, lineWidth: isToday ? 1.25 : 1)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(date.longDateString), \(accessibleStatusText)")
    }
}
