import SwiftUI

// Allows users to schedule new meditation sessions
struct PlanFlowView: View {
    @Environment(\.dismiss) var dismiss
    @State private var scheduleType: ScheduleType = .oneTime
    @State private var selectedDate = Date()
    @State private var selectedDays: Set<Int> = []
    
    let days = ["S", "M", "T", "W", "T", "F", "S"]
    var onConfirm: (ScheduledSession) -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                Color(UIColor.secondarySystemBackground).ignoresSafeArea()
                
                VStack(spacing: 25) {
                    Picker("", selection: $scheduleType) {
                        Text("One Time").tag(ScheduleType.oneTime)
                        Text("Repetitive").tag(ScheduleType.repetitive)
                    }.pickerStyle(.segmented).padding(.horizontal)

                    VStack {
                        if scheduleType == .oneTime {
                            // Date and time picker for one-time sessions
                            DatePicker("Select Date and Time", selection: $selectedDate, in: Date()...).datePickerStyle(.wheel).labelsHidden()
                        } else {
                            // Time and weekday selection for repetitive sessions
                            DatePicker("Select Time", selection: $selectedDate, in: Date()..., displayedComponents: .hourAndMinute).datePickerStyle(.wheel).labelsHidden()
                            
                            HStack(spacing: 12) {
                                ForEach(1...7, id: \.self) { index in
                                    Text(days[index-1]).font(.system(size: 14, weight: .bold)).frame(width: 35, height: 35).background(selectedDays.contains(index) ? Color.green : Color.white).foregroundColor(selectedDays.contains(index) ? .white : .primary).clipShape(Circle()).shadow(color: .black.opacity(0.05), radius: 2).onTapGesture { if selectedDays.contains(index) { selectedDays.remove(index) } else { selectedDays.insert(index) } }
                                }
                            }.padding(.top)
                        }
                    }.padding().background(Color.white).cornerRadius(20).padding(.horizontal)
                    
                    Button(action: {
                        let title = scheduleType == .oneTime ? "One-time Ritual" : "Daily Flow"
                        let newSession = ScheduledSession(title: title, type: scheduleType, date: selectedDate, repeatDays: selectedDays)
                        NotificationManager.shared.scheduleNotifications(for: newSession)
                        onConfirm(newSession)
                        dismiss()
                    }) {
                        Text("Confirm Schedule").font(.headline).foregroundColor(.white).frame(maxWidth: .infinity).padding().background(Color.green).cornerRadius(15)
                    }.padding(.horizontal).padding(.bottom, 5)
                }
            }.navigationTitle("Plan your Flow").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}
