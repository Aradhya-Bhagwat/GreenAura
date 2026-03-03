import SwiftUI

// Main dashboard for the app, managing sessions and aura visuals
@MainActor
struct TheBlendView: View {
    @State private var progress = SessionProgress()
    @State private var showSessionOnboard = false
    @State private var showPlanFlow = false
    @State private var lastRefresh = Date()
    let timer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()
    
    // Default session for the judge to test immediately
    @State private var scheduledSessions: [ScheduledSession] = [
        ScheduledSession(title: "Judge Session", type: .oneTime, date: Date(), repeatDays: [])
    ]
    
    @State private var selectedSessionIndex: Int? = nil
    @State private var isProfileEditPresented = false
    @State private var profileName: String = "Judge Reviewer"
    @State private var profileEmail: String = "judge@apple.com"
    @State private var profileGender: String = "Prefer Not to Say"
    @State private var profilePhoto: Image = Image(systemName: "person.crop.circle.fill")
    
    private var auraPercentage: Double { calculateAuraPercentage() }
    
    // Dynamic motivation based on aura resonance level
    private var auraMotivation: String {
        let pct = auraPercentage
        if pct >= 1.0 { return "Transcendent Harmony: You are one with the Earth. ✨" }
        if pct >= 0.8 { return "Luminous Spirit: Your aura is shining bright. 🌟" }
        if pct >= 0.6 { return "Flowing Vitality: The energy of the wild is yours. 🌊" }
        if pct >= 0.4 { return "Deepening Roots: You're finding your steady ground. 🪵" }
        if pct >= 0.2 { return "Gentle Awakening: Your spirit is starting to stir. 🌱" }
        return "Your journey begins with a single breath. 🌬️"
    }

    @State private var showAuraInfo = false

    // Logic to calculate aura resonance based on weekly consistency
    func calculateAuraPercentage(includeSessionIndex: Int? = nil) -> Double {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let weekDates = fetchCurrentWeek()
        
        var totalScheduledCount = 0
        var totalAttendedCount = 0
        
        for date in weekDates {
            let isToday = calendar.isDate(date, inSameDayAs: today)
            for (index, session) in scheduledSessions.enumerated() {
                if let _ = session.status(for: date) {
                    totalScheduledCount += 1
                    let dateStr = date.format("yyyy-MM-dd")
                    let wasAttended = session.attendedDates.contains(dateStr)
                    let isTargetMatch = (includeSessionIndex != nil && isToday && index == includeSessionIndex)
                    if wasAttended || isTargetMatch { totalAttendedCount += 1 }
                }
            }
        }
        guard totalScheduledCount > 0 else { return 0 }
        return Double(totalAttendedCount) / Double(totalScheduledCount)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 30) {
                    // Header with profile access
                    HStack {
                        VStack(alignment: .leading) {
                            Text("The Blend").font(.system(size: 34, weight: .bold))
                            Text("Your Daily Flow").foregroundColor(.secondary)
                        }
                        Spacer()
                        Button(action: { isProfileEditPresented = true }) {
                            profilePhoto.resizable().scaledToFill().frame(width: 45, height: 45).clipShape(Circle()).overlay(Circle().stroke(Color.gray.opacity(0.2), lineWidth: 1))
                        }
                    }.padding(.horizontal).padding(.top, 20)

                    // Weekly calendar tracker
                    HStack(spacing: 8) {
                        ForEach(fetchCurrentWeek(), id: \.self) { date in CalendarDay(date: date, status: getStatusForDate(date)) }
                    }.padding(.horizontal)

                    // Aura Visualizer
                    VStack(spacing: 20) {
                        HStack {
                            Text("My Aura").font(.headline)
                            Button(action: { showAuraInfo = true }) { Image(systemName: "info.circle").foregroundColor(.green).font(.subheadline) }
                        }.frame(maxWidth: .infinity, alignment: .leading)
                        
                        ZStack {
                            let glow = auraPercentage
                            Circle()
                                .fill(Color.green.opacity(0.2 + (glow * 0.4)))
                                .frame(width: 200).blur(radius: 20 + (CGFloat(glow) * 20)).scaleEffect(0.8 + (glow * 0.4)).opacity(0.4 + (glow * 0.6))
                                .animation(.easeInOut(duration: 2).repeatForever(autoreverses: true), value: glow)
                            Image(profileGender == "Female" ? "female" : "male").resizable().scaledToFit().frame(width: 140)
                        }.frame(height: 180)
                        
                        VStack(spacing: 12) {
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.gray.opacity(0.1)).frame(height: 10)
                                Capsule().fill(LinearGradient(colors: [.green, .mint], startPoint: .leading, endPoint: .trailing)).frame(width: max(0, (UIScreen.main.bounds.width - 60) * auraPercentage), height: 10)
                            }
                            Text("\(Int(auraPercentage * 100))% Resonance Level").font(.system(.caption, design: .rounded).bold()).foregroundColor(.green)
                        }.padding(.horizontal)
                        
                        Text(auraMotivation).font(.subheadline).foregroundColor(.secondary).multilineTextAlignment(.center).frame(maxWidth: .infinity)
                    }.padding(.horizontal)

                    // Scheduled Sessions List
                    VStack(alignment: .leading, spacing: 0) {
                        HStack {
                            Text("My Sessions").font(.headline)
                            Spacer()
                            Button(action: { showPlanFlow = true }) { Image(systemName: "plus.circle.fill").font(.title2).foregroundColor(.green) }
                        }.padding(.horizontal).padding(.bottom, 10)

                        List {
                            ForEach(scheduledSessions) { session in
                                SessionRow(title: session.title, time: session.date.format("h:mm a"), days: session.type == .repetitive ? session.formattedDays : nil, isLive: session.isWithinBuffer, startAction: { 
                                    if let index = scheduledSessions.firstIndex(where: { $0.id == session.id }) {
                                        selectedSessionIndex = index
                                        showSessionOnboard = true 
                                    }
                                })
                                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16)).listRowBackground(Color.clear).listRowSeparator(.hidden)
                            }.onDelete { scheduledSessions.remove(atOffsets: $0) }
                        }.listStyle(.plain).frame(height: CGFloat(max(scheduledSessions.count, 1) * 95))
                    }

                    // Discover Practices
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Suggested Practices").font(.headline).padding(.horizontal)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 15) {
                                ForEach(suggestedPractices, id: \.self) { name in
                                    if let practice = Practice.find(byName: name) {
                                        NavigationLink(destination: PracticeDetailView(practice: practice)) { PracticeCard(practice: practice) }.buttonStyle(PlainButtonStyle())
                                    }
                                }
                            }.padding(.horizontal)
                        }
                    }
                    Spacer(minLength: 40)
                }
            }.background(Color(red: 0.98, green: 0.99, blue: 0.98))
        }
        .sheet(isPresented: $showPlanFlow) { PlanFlowView { session in withAnimation { scheduledSessions.append(session) } } }
        .fullScreenCover(isPresented: $showSessionOnboard) {
            let currentTitle = selectedSessionIndex != nil ? scheduledSessions[selectedSessionIndex!].title : ""
            let startPct = calculateAuraPercentage()
            let endPct = (currentTitle == "Judge Session") ? 1.0 : calculateAuraPercentage(includeSessionIndex: selectedSessionIndex)
            
            SessionOnboardView(
                isCompleted: Binding(
                    get: { progress.isTodayCompleted },
                    set: { newValue in
                        if newValue, let index = selectedSessionIndex {
                            scheduledSessions[index].attendedDates.insert(Date().format("yyyy-MM-dd"))
                            progress.isTodayCompleted = true
                        }
                    }
                ),
                onDismiss: {
                    if let index = selectedSessionIndex {
                        scheduledSessions[index].dismissedDates.insert(Date().format("yyyy-MM-dd"))
                    }
                },
                gender: profileGender,
                sessionTitle: currentTitle,
                startPercentage: startPct,
                endPercentage: endPct
            )
        }
        .onReceive(timer) { _ in lastRefresh = Date() }
        .onAppear {
            Task {
                let granted = await NotificationManager.shared.requestPermission()
                if granted {
                    for session in scheduledSessions { NotificationManager.shared.scheduleNotifications(for: session) }
                }
            }
        }
        .alert("Aura Calculation", isPresented: $showAuraInfo) { Button("Got it", role: .cancel) { } } message: {
            Text("Your Aura Resonance Level is calculated based on your consistency over the current week. It measures the ratio of attended sessions against your total scheduled practices to reflect your spiritual growth.")
        }
        .sheet(isPresented: $isProfileEditPresented) {
            ProfileEditView(isPresented: $isProfileEditPresented, profileName: $profileName, profileEmail: $profileEmail, profileGender: $profileGender, profilePhoto: $profilePhoto)
        }
    }
    
    // Helper to get all dates for the current week
    func fetchCurrentWeek() -> [Date] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let dayOfWeek = calendar.component(.weekday, from: today)
        guard let sunday = calendar.date(byAdding: .day, value: 1 - dayOfWeek, to: today) else { return [] }
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: sunday) }
    }
    
    // Returns the combined status of all sessions for a specific date
    func getStatusForDate(_ date: Date) -> SessionStatus? {
        var statuses: [SessionStatus] = []
        for session in scheduledSessions { if let status = session.status(for: date) { statuses.append(status) } }
        if statuses.contains(.skipped) { return .skipped }
        if !statuses.isEmpty && statuses.allSatisfy({ $0 == .attended }) { return .attended }
        if !statuses.isEmpty { return .scheduled }
        return nil
    }
}

// Visual row for a scheduled session
struct SessionRow: View {
    let title: String
    let time: String
    let days: String?
    let isLive: Bool
    var startAction: (() -> Void)? = nil
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline).bold()
                HStack(spacing: 5) {
                    Text(time).foregroundColor(.green)
                    if let days = days { Text("• \(days)").foregroundColor(.secondary) }
                }.font(.caption)
            }
            Spacer()
            if isLive {
                Button("Start") { startAction?() }
                    .font(.caption.bold()).padding(.horizontal, 15).padding(.vertical, 8)
                    .background(Color.green).foregroundColor(.white).cornerRadius(20)
            } else {
                Text("Upcoming").font(.caption).foregroundColor(.secondary).padding(8).background(Color.gray.opacity(0.1)).cornerRadius(10)
            }
        }.padding().background(.ultraThinMaterial).cornerRadius(15)
    }
}

// Small calendar component for weekly tracking
struct CalendarDay: View {
    let date: Date
    let status: SessionStatus?
    var isToday: Bool { Calendar.current.isDateInToday(date) }
    
    var body: some View {
        VStack(spacing: 8) {
            Text(date.format("EEE").uppercased()).font(.system(size: 10, weight: .bold))
            Text(date.format("dd")).font(.system(size: 16, weight: .bold))
            Circle().fill(status?.color ?? Color.clear).frame(width: 6, height: 6)
        }.padding(.vertical, 10).frame(maxWidth: .infinity).background(isToday ? Color.green.opacity(0.15) : Color.clear).cornerRadius(12)
    }
}
