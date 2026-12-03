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
                    if let practice {
                        Image(practice.imageName)
                            .resizable()
                            .scaledToFill()
                            .frame(height: 180)
                            .frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text(routine.title)
                            .font(.title2.bold())

                        HStack(spacing: 12) {
                            Label(practice?.name ?? "Meditation", systemImage: "leaf.fill")
                            Label("\(routine.durationMinutes) min", systemImage: "clock")
                            Label(routine.scheduledDate.shortTimeString, systemImage: "bell")
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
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

                    if let todayStatus {
                        HStack(spacing: 10) {
                            Circle()
                                .fill(todayStatus == .skipped ? Color.orange : todayStatus.color)
                                .frame(width: 10, height: 10)
                            Text(statusMessage(for: todayStatus))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(AuraTheme.cardBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(AuraTheme.borderSubtle, lineWidth: 1))
                    }

                    Button {
                        dismiss()
                        onStartSession()
                    } label: {
                        Label(todayStatus == .attended ? "Practise Again" : "Start This Session", systemImage: "play.fill")
                            .font(.headline.bold())
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(AuraTheme.deepCTA)
                            .clipShape(RoundedRectangle(cornerRadius: AuraTheme.buttonCornerRadius))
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

    private func statusMessage(for status: SessionStatus) -> String {
        switch status {
        case .attended: return "Completed today—wonderful consistency."
        case .scheduled: return "Scheduled for today when you're ready."
        case .skipped: return "Earlier today passed by—you can still start anytime without pressure."
        }
    }
}
