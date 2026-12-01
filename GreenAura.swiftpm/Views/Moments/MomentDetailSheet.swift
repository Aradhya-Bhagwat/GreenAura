import SwiftData
import SwiftUI

@MainActor
struct MomentDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(ImageStorageService.self) private var imageStorage
    @Query private var profiles: [UserProfile]

    @Bindable var moment: MomentEntry

    @State private var editableReflection: String = ""
    @State private var showDeleteAlert = false

    private var profile: UserProfile? { profiles.first }
    private var ageGroup: AgeGroup { profile?.ageGroup ?? .adult }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Photo comparison or emblem
                    photoComparisonSection

                    VStack(alignment: .leading, spacing: 8) {
                        Text(moment.practiceName)
                            .font(.title2.bold())

                        HStack(spacing: 14) {
                            Label(moment.date.longDateString, systemImage: "calendar")
                            Label("\(moment.startTimeText) – \(moment.endTimeText)", systemImage: "clock")
                            Label("\(moment.durationMinutes)m", systemImage: "timer")
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }

                    if let shift = moment.moodShiftSummary {
                        HStack(spacing: 10) {
                            Image(systemName: "sparkles")
                                .foregroundStyle(AuraTheme.primaryGreen)
                            Text(shift)
                                .font(.subheadline.weight(.semibold))
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(AuraTheme.subtleSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    if !moment.extractedThemes.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Themes")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            HStack(spacing: 8) {
                                ForEach(moment.extractedThemes, id: \.self) { theme in
                                    Text(theme)
                                        .font(.caption.weight(.medium))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(AuraTheme.subtleSurface)
                                        .foregroundStyle(AuraTheme.primaryGreen)
                                        .clipShape(Capsule())
                                }
                            }
                        }
                    }

                    if ageGroup.supportsFreeTextJournaling {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Reflection Note")
                                .font(.subheadline.weight(.semibold))

                            TextField("Add or update a reflection...", text: $editableReflection, axis: .vertical)
                                .lineLimit(3...6)
                                .textFieldStyle(.roundedBorder)
                        }
                        .padding()
                        .background(AuraTheme.cardBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AuraTheme.borderSubtle, lineWidth: 1))
                    }

                    Button(role: .destructive) {
                        showDeleteAlert = true
                    } label: {
                        Label("Delete Moment", systemImage: "trash")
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
            .navigationTitle("Moment Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                if ageGroup.supportsFreeTextJournaling {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            saveReflection()
                            dismiss()
                        }
                        .fontWeight(.bold)
                        .foregroundStyle(AuraTheme.primaryGreen)
                    }
                }
            }
        }
        .onAppear {
            editableReflection = moment.reflectionText ?? ""
        }
        .alert("Delete This Moment?", isPresented: $showDeleteAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                deleteMoment()
            }
        } message: {
            Text("This removes the moment and its saved photos from your device.")
        }
    }

    @ViewBuilder
    private var photoComparisonSection: some View {
        let before = imageStorage.loadImage(named: moment.beforePhotoFilename)
        let after = imageStorage.loadImage(named: moment.afterPhotoFilename)

        if let before, let after {
            HStack(spacing: 10) {
                photoTile(image: before, label: "BEFORE")
                photoTile(image: after, label: "AFTER")
            }
        } else if let single = before ?? after {
            photoTile(image: single, label: before != nil ? "BEFORE" : "AFTER")
        }
    }

    private func photoTile(image: UIImage, label: String) -> some View {
        Image(uiImage: image)
            .resizable()
            .scaledToFill()
            .frame(maxWidth: .infinity)
            .frame(height: 220)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(alignment: .bottomLeading) {
                Text(label)
                    .font(.caption2.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.black.opacity(0.6))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .padding(8)
            }
    }

    private func saveReflection() {
        let cleaned = editableReflection.trimmingCharacters(in: .whitespacesAndNewlines)
        moment.reflectionText = cleaned.isEmpty ? nil : cleaned
        let analysis = NaturalLanguageReflectionAnalyzer.analyze(
            text: cleaned,
            ageGroup: ageGroup,
            optInEnabled: profile?.optInReflectionInsights ?? false
        )
        moment.extractedThemes = analysis.themes
        try? modelContext.save()
    }

    private func deleteMoment() {
        imageStorage.deleteImage(named: moment.beforePhotoFilename)
        imageStorage.deleteImage(named: moment.afterPhotoFilename)
        modelContext.delete(moment)
        try? modelContext.save()
        dismiss()
    }
}
