import SwiftData
import SwiftUI

@MainActor
struct RoutineDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(NotificationManager.self) private var notificationManager

    let routine: ScheduledRoutine
    let todayStatus: SessionStatus?
    var onStartSession: () -> Void

    @State private var showDeleteConfirm = false

    private var practice: Practice? {
        routine.practice
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(alignment: .center, spacing: 16) {
                        if let practice {
                            PracticeArtworkView(
                                imageName: practice.imageName,
                                width: 112,
                                height: 158,
                                cornerRadius: 16
                            )
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text(routine.title)
                                .font(.title2.bold())

                            VStack(alignment: .leading, spacing: 4) {
                                Label(practice?.name ?? "Meditation", systemImage: "leaf.fill")
                                Label("\(routine.durationMinutes) min", systemImage: "clock")
                                Label(routine.scheduledDate.shortTimeString, systemImage: "bell")
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    if !routine.formattedDays.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Weekly Rhythm")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Text(routine.formattedDays)
                                .font(.subheadline.bold())
                                .foregroundStyle(AuraTheme.primaryGreen)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(AuraTheme.cardBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(AuraTheme.borderSubtle, lineWidth: 1))
                    }

                    if !routine.recommendationReason.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Label("Why This Fits You", systemImage: "sparkles")
                                .font(.caption.bold())
                                .foregroundStyle(AuraTheme.primaryGreen)
                            Text(routine.recommendationReason)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(AuraTheme.subtleSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    let now = Date()
                    let canStartToday = routine.canStart(on: now)
                    let availabilityText = routine.availabilityLabel(on: now)

                    HStack(spacing: 10) {
                        Circle()
                            .fill(todayStatus == .attended ? Color.green : (canStartToday ? AuraTheme.primaryGreen : Color.secondary.opacity(0.5)))
                            .frame(width: 10, height: 10)
                        Text(statusMessage(for: todayStatus, availability: availabilityText, canStartToday: canStartToday))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AuraTheme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(AuraTheme.borderSubtle, lineWidth: 1))

                    if todayStatus == .attended {
                        Label("Done for Today", systemImage: "checkmark.circle.fill")
                            .font(.headline.bold())
                            .foregroundStyle(.green)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.green.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: AuraTheme.buttonCornerRadius))
                    } else {
                        Button {
                            dismiss()
                            onStartSession()
                        } label: {
                            Label(canStartToday ? "Start This Session" : "Start (\(availabilityText))", systemImage: "play.fill")
                                .font(.headline.bold())
                                .foregroundStyle(canStartToday ? Color.white : Color.secondary)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(canStartToday ? AuraTheme.deepCTA : Color.gray.opacity(0.18))
                                .clipShape(RoundedRectangle(cornerRadius: AuraTheme.buttonCornerRadius))
                        }
                        .disabled(!canStartToday)
                    }

                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Label("Remove from Weekly Plan", systemImage: "trash")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.red.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
                .padding()
                .auraAdaptiveContainer(maxWidth: 680)
            }
            .background(AuraTheme.background.ignoresSafeArea())
            .navigationTitle("Session Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .alert("Remove This Routine?", isPresented: $showDeleteConfirm) {
            Button("Cancel", role: .cancel) {}
            Button("Remove", role: .destructive) {
                notificationManager.cancelNotifications(for: routine.id)
                modelContext.delete(routine)
                try? modelContext.save()
                dismiss()
            }
        } message: {
            Text("You can always add it back or generate a new plan anytime.")
        }
    }

    private func statusMessage(for status: SessionStatus?, availability: String, canStartToday: Bool) -> String {
        if status == .attended {
            return "Completed today — marked Done for the entire day."
        }
        if canStartToday {
            return "Scheduled for today — you can start anytime today."
        }
        return "\(availability). Start is disabled until that scheduled day."
    }
}
