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
    @State private var showRetakeQuestionnaire = false
    @State private var showAuraInfo = false
    @State private var launchRequest: SessionLaunchRequest?

    private var profile: UserProfile? { profiles.first }
    private var ageGroup: AgeGroup { profile?.ageGroup ?? .adult }
    private var gender: GenderOption { profile?.gender ?? .preferNotToSay }

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 30)) { context in
                let now = context.date
                let auraPercentage = viewModel.calculateAuraPercentage(routines: routines, referenceDate: now)
                let rankedPractices = viewModel.recommendations(
                    profile: profile,
                    snapshot: snapshots.first,
                    records: sessionRecords,
                    now: now
                )
                let insights = viewModel.insightsSummary(from: sessionRecords, ageGroup: ageGroup)

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        headerSection(now: now)

                        if let topRecommendation = rankedPractices.first {
                            todaysMeditationCard(recommended: topRecommendation)
                        }

                        quickActionRow(now: now)

                        WeeklyRhythmStrip(
                            weekDates: viewModel.fetchCurrentWeek(from: now),
                            statusProvider: { date in
                                viewModel.getStatusForDate(date, routines: routines, now: now)
                            }
                        )

                        AuraVisualizerCard(
                            gender: gender,
                            auraPercentage: auraPercentage,
                            motivationText: viewModel.auraMotivation(for: auraPercentage, ageGroup: ageGroup),
                            onInfoTap: { showAuraInfo = true }
                        )

                        myPlanSection(now: now)

                        recommendedActivitiesSection(ranked: rankedPractices)

                        PersonalInsightsCard(insights: insights)

                        Spacer(minLength: 32)
                    }
                }
                .background(AuraTheme.background.ignoresSafeArea())
            }
        }
        .sheet(isPresented: $showPlanFlow) {
            PlanFlowView()
        }
        .sheet(isPresented: $isProfileEditPresented) {
            if let profile {
                ProfileEditView(profile: profile) {
                    showRetakeQuestionnaire = true
                }
            }
        }
        .sheet(isPresented: $showRetakeQuestionnaire) {
            if let profile {
                QuestionnaireFlowView(
                    profile: profile,
                    existingSnapshot: snapshots.first,
                    isPresentedAsSheet: true
                )
            }
        }
        .fullScreenCover(isPresented: $showQuickBreath) {
            QuickBreathingSheet(
                ageGroup: ageGroup,
                reduceMotionPreference: profile?.reduceMotionEnabled ?? false
            )
        }
        .fullScreenCover(item: $launchRequest) { request in
            let now = Date()
            let startPct = viewModel.calculateAuraPercentage(routines: routines, referenceDate: now)
            let endPct = viewModel.calculateAuraPercentage(
                routines: routines,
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
                if profile?.notificationsEnabled ?? true {
                    let granted = await notificationManager.requestPermission()
                    if granted {
                        notificationManager.rescheduleAll(routines: routines)
                    }
                }
            }
        }
        .alert("Aura Calculation", isPresented: $showAuraInfo) {
            Button("Got it", role: .cancel) {}
        } message: {
            Text("Your Aura Resonance reflects your weekly consistency—comparing completed sessions against your planned sessions for this week.")
        }
    }

    private func headerSection(now: Date) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("The Blend")
                    .font(.system(size: 34, weight: .bold))
                Text(viewModel.personalizedGreeting(for: profile, now: now))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                isProfileEditPresented = true
            } label: {
                avatarView
                    .frame(width: 46, height: 46)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(AuraTheme.borderSubtle, lineWidth: 1))
            }
            .accessibilityLabel("Edit profile and settings")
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

    private func todaysMeditationCard(recommended: RecommendedPractice) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Today's Meditation", systemImage: "sparkles")
                    .font(.caption.bold())
                    .foregroundStyle(AuraTheme.primaryGreen)
                Spacer()
                Text("\(recommended.recommendedDurationMinutes) min")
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
                    .frame(width: 68, height: 68)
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
                Label("Begin Today's Session", systemImage: "play.fill")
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
        .padding(.horizontal)
    }

    private func quickActionRow(now: Date) -> some View {
        HStack(spacing: 12) {
            Button {
                showQuickBreath = true
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "wind")
                        .font(.title3)
                        .foregroundStyle(AuraTheme.primaryGreen)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Quick Breath")
                            .font(.subheadline.bold())
                        Text("1-min calm reset")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(14)
                .background(AuraTheme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(AuraTheme.borderSubtle, lineWidth: 1))
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                Label("Next Reminder", systemImage: "bell.fill")
                    .font(.caption2.bold())
                    .foregroundStyle(AuraTheme.primaryGreen)

                if let next = viewModel.nextUpcomingRoutine(from: routines, now: now) {
                    Text("\(next.practice?.name ?? next.title)")
                        .font(.subheadline.bold())
                        .lineLimit(1)
                    Text(next.scheduledDate.shortTimeString)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                } else {
                    Text("No reminders set")
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    Text("Tap + in My Plan")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(AuraTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(AuraTheme.borderSubtle, lineWidth: 1))
        }
        .padding(.horizontal)
    }

    private func myPlanSection(now: Date) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("My Plan")
                    .font(.headline)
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
                VStack(spacing: 10) {
                    Text("Your plan is open")
                        .font(.subheadline.weight(.semibold))
                    Text("Add a custom routine or refresh your questionnaire in Profile to generate a weekly schedule.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(AuraTheme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.borderSubtle, lineWidth: 1))
                .padding(.horizontal)
            } else {
                List {
                    ForEach(routines) { routine in
                        let todayStatus = routine.status(for: now, now: now)
                        let isLive = routine.isWithinRecommendedWindow(now: now)
                        SessionRow(
                            title: routine.title,
                            practiceName: routine.practice?.name ?? "Meditation",
                            time: routine.scheduledDate.shortTimeString,
                            days: routine.scheduleType == .repetitive ? routine.formattedDays : nil,
                            todayStatus: todayStatus,
                            isRecommendedNow: isLive
                        ) {
                            launchRequest = SessionLaunchRequest(practice: routine.practice, routine: routine)
                        }
                        .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                    }
                    .onDelete(perform: deleteRoutines)
                }
                .listStyle(.plain)
                .scrollDisabled(true)
                .frame(height: CGFloat(routines.count * 90))
            }
        }
    }

    private func recommendedActivitiesSection(ranked: [RecommendedPractice]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recommended Activities")
                .font(.headline)
                .padding(.horizontal)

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

    private func deleteRoutines(at offsets: IndexSet) {
        for index in offsets {
            let routine = routines[index]
            notificationManager.cancelNotifications(for: routine.id)
            modelContext.delete(routine)
        }
        try? modelContext.save()
    }
}

struct SessionRow: View {
    let title: String
    let practiceName: String
    let time: String
    let days: String?
    let todayStatus: SessionStatus?
    let isRecommendedNow: Bool
    var startAction: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.bold())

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

            Spacer()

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

    var body: some View {
        VStack(spacing: 8) {
            Text(date.weekdayShortString.uppercased())
                .font(.system(size: 10, weight: .bold))
            Text(date.dayNumberString)
                .font(.system(size: 16, weight: .bold))
            Circle()
                .fill(status?.color ?? Color.clear)
                .frame(width: 6, height: 6)
        }
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(isToday ? AuraTheme.primaryGreen.opacity(0.16) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(date.longDateString), \(status?.accessibilityLabel ?? "no sessions")")
    }
}
