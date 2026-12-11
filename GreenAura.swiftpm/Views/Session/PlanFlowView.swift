import SwiftData
import SwiftUI

@MainActor
struct PlanFlowView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(NotificationManager.self) private var notificationManager
    @Query private var profiles: [UserProfile]

    @State private var scheduleType: ScheduleType = .repetitive
    @State private var selectedDate = Date()
    @State private var selectedDays: Set<Int> = [2, 4, 6] // Mon, Wed, Fri default
    @State private var selectedPractice: Practice = allPractices[0]
    @State private var durationMinutes: Int = 5
    @State private var customTitle: String = ""
    @State private var validationError: String?

    private let days = ["S", "M", "T", "W", "T", "F", "S"]
    private let fullDayNames = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    private var ageGroup: AgeGroup { profiles.first?.ageGroup ?? .adult }

    private var eligiblePractices: [Practice] {
        AgeSafetyPolicy.eligiblePractices(for: ageGroup)
    }

    private var allowedDurations: [Int] {
        AgeSafetyPolicy.allowedDurations(for: ageGroup)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    Picker("Schedule Type", selection: $scheduleType) {
                        Text("One Time").tag(ScheduleType.oneTime)
                        Text("Repetitive").tag(ScheduleType.repetitive)
                    }
                    .pickerStyle(.segmented)

                    VStack(alignment: .leading, spacing: 14) {
                        Text("Routine Details")
                            .font(.headline)

                        TextField("Session Title (optional)", text: $customTitle)
                            .textFieldStyle(.roundedBorder)

                        LabeledContent("Practice") {
                            Picker("Practice", selection: $selectedPractice) {
                                ForEach(eligiblePractices) { practice in
                                    Text(practice.name).tag(practice)
                                }
                            }
                            .pickerStyle(.menu)
                        }

                        LabeledContent("Duration") {
                            Picker("Duration", selection: $durationMinutes) {
                                ForEach(allowedDurations, id: \.self) { mins in
                                    Text("\(mins) min").tag(mins)
                                }
                            }
                            .pickerStyle(.menu)
                        }
                    }
                    .padding()
                    .background(AuraTheme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(AuraTheme.borderSubtle, lineWidth: 1))

                    VStack(spacing: 14) {
                        if scheduleType == .oneTime {
                            DatePicker(
                                "Select Date and Time",
                                selection: $selectedDate,
                                in: Date()...
                            )
                            .datePickerStyle(.wheel)
                            .labelsHidden()
                        } else {
                            DatePicker(
                                "Select Time",
                                selection: $selectedDate,
                                displayedComponents: .hourAndMinute
                            )
                            .datePickerStyle(.wheel)
                            .labelsHidden()

                            VStack(spacing: 8) {
                                Text("Repeat on")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.secondary)

                                HStack(spacing: 10) {
                                    ForEach(1...7, id: \.self) { index in
                                        let isSelected = selectedDays.contains(index)
                                        Button {
                                            if isSelected {
                                                selectedDays.remove(index)
                                            } else {
                                                selectedDays.insert(index)
                                            }
                                            validationError = nil
                                        } label: {
                                            Text(days[index - 1])
                                                .font(.subheadline.bold())
                                                .frame(width: 36, height: 36)
                                                .background(isSelected ? AuraTheme.primaryGreen : AuraTheme.subtleSurface)
                                                .foregroundStyle(isSelected ? .white : .primary)
                                                .clipShape(Circle())
                                        }
                                        .buttonStyle(.plain)
                                        .accessibilityLabel(fullDayNames[index - 1])
                                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                                    }
                                }
                            }
                            .padding(.top, 6)
                        }
                    }
                    .padding()
                    .background(AuraTheme.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(AuraTheme.borderSubtle, lineWidth: 1))

                    if let validationError {
                        Text(validationError)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }

                    Button {
                        saveRoutine()
                    } label: {
                        Text("Confirm Schedule")
                            .font(.headline.bold())
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(AuraTheme.deepCTA)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                }
                .padding()
                .auraAdaptiveContainer(maxWidth: 660)
            }
            .background(AuraTheme.background.ignoresSafeArea())
            .navigationTitle("Plan Your Flow")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .onAppear {
            if let first = eligiblePractices.first {
                selectedPractice = first
            }
            if !allowedDurations.contains(durationMinutes), let firstDuration = allowedDurations.first {
                durationMinutes = firstDuration
            }
        }
    }

    private func saveRoutine() {
        if scheduleType == .repetitive && selectedDays.isEmpty {
            validationError = "Please select at least one day for a repeating routine."
            return
        }

        let trimmedTitle = customTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let title = trimmedTitle.isEmpty ? "\(selectedPractice.name) Flow" : trimmedTitle

        let routine = ScheduledRoutine(
            title: title,
            practiceId: selectedPractice.id,
            scheduleType: scheduleType,
            scheduledDate: selectedDate,
            repeatWeekdays: scheduleType == .repetitive ? Array(selectedDays).sorted() : [],
            durationMinutes: durationMinutes
        )

        modelContext.insert(routine)
        try? modelContext.save()

        let profile = profiles.first
        if (profile?.notificationsEnabled ?? false) && (profile?.gentleRemindersEnabled ?? true) {
            notificationManager.scheduleNotifications(for: routine)
        }
        dismiss()
    }
}
