import SwiftUI

/// Visual info card presented from the `(i)` button on `My Aura`, clearly explaining percentage-based weekly growth.
@MainActor
struct AuraInfoSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion

    let gender: GenderOption
    let scheduledCount: Int
    let attendedCount: Int
    let reduceMotionPreference: Bool

    @State private var previewCompletedSteps: Int = 1

    private var effectiveTotalSteps: Int {
        scheduledCount > 0 ? scheduledCount : 5
    }

    private var disableMotion: Bool {
        systemReduceMotion || reduceMotionPreference
    }

    private var previewFraction: Double {
        Double(previewCompletedSteps) / Double(max(1, effectiveTotalSteps))
    }

    private var previewPercent: Int {
        Int((previewFraction * 100).rounded())
    }

    private var currentPercent: Int {
        let clampedAttended = min(effectiveTotalSteps, max(0, attendedCount))
        return Int(((Double(clampedAttended) / Double(max(1, effectiveTotalSteps))) * 100).rounded())
    }

    private var perSessionPercent: Int {
        Int((100.0 / Double(max(1, effectiveTotalSteps))).rounded())
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    VStack(spacing: 14) {
                        AuraGlowFigureView(
                            gender: gender,
                            percentage: previewFraction,
                            stepCount: effectiveTotalSteps,
                            size: 190,
                            reduceMotion: disableMotion
                        )

                        VStack(spacing: 6) {
                            Text(previewHeadline)
                                .font(.headline)
                                .foregroundStyle(AuraTheme.primaryGreen)
                                .multilineTextAlignment(.center)

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(Color.gray.opacity(0.15))
                                        .frame(height: 10)

                                    Capsule()
                                        .fill(AuraTheme.auraGradient)
                                        .frame(
                                            width: max(0, geo.size.width * CGFloat(min(max(previewFraction, 0), 1))),
                                            height: 10
                                        )
                                        .animation(disableMotion ? nil : .spring(response: 0.6, dampingFraction: 0.8), value: previewFraction)
                                }
                            }
                            .frame(height: 10)
                            .padding(.horizontal, 12)
                        }

                        Text("Tap any percentage below to preview a \(effectiveTotalSteps)-session week:")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        let stepCountTotal = effectiveTotalSteps + 1
                        let columnCount = stepCountTotal <= 6 ? stepCountTotal : (stepCountTotal % 4 == 0 ? 4 : 3)
                        let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: columnCount)
                        LazyVGrid(columns: columns, spacing: 8) {
                            ForEach(0...effectiveTotalSteps, id: \.self) { step in
                                let pct = Int(((Double(step) / Double(max(1, effectiveTotalSteps))) * 100).rounded())
                                let isSelected = previewCompletedSteps == step
                                Button {
                                    withAnimation(disableMotion ? nil : .spring(response: 0.65, dampingFraction: 0.8)) {
                                        previewCompletedSteps = step
                                    }
                                } label: {
                                    Text("\(pct)%")
                                        .font(.caption.bold())
                                        .frame(maxWidth: .infinity, minHeight: 38)
                                        .background(isSelected ? AuraTheme.primaryGreen : AuraTheme.subtleSurface)
                                        .foregroundStyle(isSelected ? .white : .primary)
                                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding()
                    .auraCardStyle(cornerRadius: 20)

                    VStack(spacing: 12) {
                        infoRow(
                            icon: "percent",
                            title: "Your Aura Grows From 0% to 100%",
                            detail: "Every completed session adds an equal share toward 100% based on your weekly plan. For example, in a \(effectiveTotalSteps)-session week, each session adds about \(perSessionPercent)% green glow around you—and if you schedule 7 sessions, each session adds about 14% until you reach 100%."
                        )

                        infoRow(
                            icon: "sparkles",
                            title: "This Week So Far: \(currentPercent)% Aura",
                            detail: scheduledCount > 0
                                ? "You have completed \(attendedCount) of \(scheduledCount) scheduled sessions this week, lighting up \(currentPercent)% of your weekly green aura."
                                : "You have completed \(attendedCount) mindful sessions so far this week (\(currentPercent)%). Add a weekly plan anytime to customize your target."
                        )

                        infoRow(
                            icon: "leaf.circle.fill",
                            title: "100% Aura = Connected with Nature",
                            detail: "Completing 100% of your weekly sessions illuminates the full radiant green aura around you—celebrating steady well-being, inner calm, and connection with nature."
                        )
                    }
                }
                .padding()
                .auraAdaptiveContainer(maxWidth: 620)
            }
            .background(AuraTheme.background.ignoresSafeArea())
            .navigationTitle("How My Aura Works")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.bold)
                        .foregroundStyle(AuraTheme.primaryGreen)
                }
            }
        }
        .onAppear {
            if attendedCount > 0 {
                previewCompletedSteps = min(effectiveTotalSteps, attendedCount)
            } else {
                previewCompletedSteps = 1
            }
        }
    }

    private var previewHeadline: String {
        if previewPercent >= 100 {
            return "100% Full Green Aura — Connected with Nature!"
        }
        if previewPercent == 0 {
            return "0% Aura — Complete your first session to begin glowing"
        }
        return "\(previewPercent)% Green Aura (\(previewCompletedSteps) of \(effectiveTotalSteps) sessions)"
    }

    private func infoRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(AuraTheme.primaryGreen)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.bold())
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .auraCardStyle(cornerRadius: 16)
    }
}
