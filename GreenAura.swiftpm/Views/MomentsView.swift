import SwiftData
import SwiftUI

@MainActor
struct MomentsView: View {
    @Environment(ImageStorageService.self) private var imageStorage
    @Query private var profiles: [UserProfile]
    @Query(sort: \MomentEntry.date, order: .reverse) private var moments: [MomentEntry]
    @Query(sort: \SessionRecord.startedAt, order: .reverse) private var sessionRecords: [SessionRecord]

    @State private var viewModel = MomentsViewModel()
    @State private var selectedCategoryFilter: String? = nil
    @State private var selectedMoment: MomentEntry?

    private var ageGroup: AgeGroup { profiles.first?.ageGroup ?? .adult }

    var body: some View {
        let categories = viewModel.availableCategories(from: moments)
        let filtered = viewModel.filteredMoments(from: moments, selectedCategory: selectedCategoryFilter)
        let dateSections = viewModel.groupByDate(filtered)
        let progress = viewModel.progressSummary(records: sessionRecords, moments: moments, ageGroup: ageGroup)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Moments")
                            .font(.largeTitle.bold())
                        Text("Your Personal Growth Branch")
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal)
                    .padding(.top, 20)

                    personalProgressCard(progress: progress)

                    if categories.count > 1 {
                        filterChipsBar(categories: categories)
                    }

                    if dateSections.isEmpty {
                        emptyStateView
                    } else {
                        ZStack(alignment: .top) {
                            BranchPath()
                                .stroke(
                                    AuraTheme.branchBrown.opacity(0.55),
                                    style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
                                )
                                .frame(height: CGFloat(max(filtered.count, 1)) * 300 + CGFloat(dateSections.count * 40))
                                .padding(.top, 28)
                                .accessibilityHidden(true)

                            VStack(spacing: 28) {
                                ForEach(dateSections) { section in
                                    VStack(spacing: 24) {
                                        Text(section.dateTitle)
                                            .font(.caption.bold())
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 6)
                                            .background(AuraTheme.cardBackground)
                                            .foregroundStyle(AuraTheme.primaryGreen)
                                            .clipShape(Capsule())
                                            .overlay(Capsule().stroke(AuraTheme.borderSubtle, lineWidth: 1))

                                        ForEach(Array(section.moments.enumerated()), id: \.element.id) { index, moment in
                                            Button {
                                                selectedMoment = moment
                                            } label: {
                                                MemoryCard(
                                                    moment: moment,
                                                    beforeImage: imageStorage.loadImage(named: moment.beforePhotoFilename),
                                                    afterImage: imageStorage.loadImage(named: moment.afterPhotoFilename)
                                                )
                                            }
                                            .buttonStyle(.plain)
                                            .offset(x: index.isMultiple(of: 2) ? -22 : 22)
                                            .rotationEffect(.degrees(index.isMultiple(of: 2) ? -2.0 : 2.0))
                                        }
                                    }
                                }
                            }
                            .padding(.top, 8)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.bottom, 80)
                .auraAdaptiveContainer(maxWidth: 820)
            }
            .background(AuraTheme.background.ignoresSafeArea())
        }
        .sheet(item: $selectedMoment) { moment in
            MomentDetailSheet(moment: moment, viewModel: viewModel)
        }
    }

    private func personalProgressCard(progress: MomentsProgressSummary) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Personal Progress", systemImage: "leaf.circle.fill")
                .font(.headline)
                .foregroundStyle(AuraTheme.primaryGreen)

            HStack(spacing: 10) {
                progressTile(value: "\(progress.totalSessions)", label: "Sessions")
                progressTile(value: "\(progress.totalMinutes)m", label: "Mindful Time")
                progressTile(value: "\(progress.practicesExploredCount)", label: "Practices")
                if progress.extraSessionsCount > 0 {
                    progressTile(value: "+\(progress.extraSessionsCount)", label: "Extra Plan")
                }
            }

            Text(progress.encouragingMessage)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(AuraTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: AuraTheme.cardCornerRadius))
        .overlay(RoundedRectangle(cornerRadius: AuraTheme.cardCornerRadius).stroke(AuraTheme.borderSubtle, lineWidth: 1))
        .padding(.horizontal)
    }

    private func progressTile(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.subheadline.bold())
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(AuraTheme.subtleSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func filterChipsBar(categories: [String]) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(title: "All", isSelected: selectedCategoryFilter == nil) {
                    selectedCategoryFilter = nil
                }
                ForEach(categories, id: \.self) { category in
                    filterChip(title: category, isSelected: selectedCategoryFilter == category) {
                        selectedCategoryFilter = category
                    }
                }
            }
            .padding(.horizontal)
        }
    }

    private func filterChip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? AuraTheme.primaryGreen : AuraTheme.cardBackground)
                .foregroundStyle(isSelected ? .white : .primary)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(AuraTheme.borderSubtle, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var emptyStateView: some View {
        VStack(spacing: 14) {
            Image(systemName: "leaf.circle")
                .font(.system(size: 52))
                .foregroundStyle(AuraTheme.primaryGreen.opacity(0.7))

            Text("Your Branch Awaits")
                .font(.headline)

            Text("Complete a breathing or nature session to grow your first Moment along the branch.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 64)
        .background(AuraTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(AuraTheme.borderSubtle, lineWidth: 1))
        .padding(.horizontal)
    }
}

@MainActor
struct MemoryCard: View {
    let moment: MomentEntry
    let beforeImage: UIImage?
    let afterImage: UIImage?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 0) {
                if let before = beforeImage, let after = afterImage {
                    Image(uiImage: before)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 118, height: 155)
                        .clipped()

                    Image(uiImage: after)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 118, height: 155)
                        .clipped()
                        .overlay(alignment: .bottomTrailing) {
                            Text("AFTER")
                                .font(.caption2.bold())
                                .foregroundStyle(.white)
                                .padding(4)
                                .background(Color.black.opacity(0.55))
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                                .padding(6)
                        }
                } else if let single = beforeImage ?? afterImage {
                    Image(uiImage: single)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 236, height: 155)
                        .clipped()
                } else {
                    Rectangle()
                        .fill(AuraTheme.subtleSurface)
                        .frame(width: 236, height: 120)
                        .overlay {
                            VStack(spacing: 6) {
                                Image(systemName: "leaf.fill")
                                    .font(.largeTitle)
                                    .foregroundStyle(AuraTheme.primaryGreen.opacity(0.55))
                                Text("A Moment of Peace")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                }
            }
            .frame(width: 236)
            .clipped()

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(moment.categoryName.uppercased())
                        .font(.caption2.bold())
                        .foregroundStyle(AuraTheme.primaryGreen)

                    if moment.isExtraActivity {
                        Text("EXTRA")
                            .font(.caption2.bold())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.mint.opacity(0.20))
                            .foregroundStyle(AuraTheme.primaryGreen)
                            .clipShape(Capsule())
                    }

                    Spacer()
                    Text("\(moment.durationMinutes)m")
                        .font(.caption2.bold())
                        .foregroundStyle(.secondary)
                }

                Text(moment.practiceName)
                    .font(.headline.bold())

                if moment.isExtraActivity {
                    Text("Beyond your decided schedule")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(AuraTheme.primaryGreen)
                }

                if let shift = moment.moodShiftSummary {
                    Text(shift)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AuraTheme.primaryGreen)
                }

                if let firstTag = moment.predefinedReflections.first {
                    Text(firstTag)
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(AuraTheme.subtleSurface)
                        .foregroundStyle(AuraTheme.primaryGreen)
                        .clipShape(Capsule())
                }

                if let reflection = moment.reflectionText, !reflection.isEmpty {
                    Text(reflection)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                Label("\(moment.startTimeText) – \(moment.endTimeText)", systemImage: "clock")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding([.horizontal, .bottom], 12)
        }
        .frame(width: 236)
        .background(AuraTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(AuraTheme.borderSubtle, lineWidth: 1))
        .shadow(color: .black.opacity(0.08), radius: 10, x: 0, y: 4)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Tap to view or edit moment details")
    }
}

struct BranchPath: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let h = rect.height
        path.move(to: CGPoint(x: w * 0.5, y: 0))
        path.addCurve(
            to: CGPoint(x: w * 0.5, y: h * 0.35),
            control1: CGPoint(x: w * 0.78, y: h * 0.1),
            control2: CGPoint(x: w * 0.22, y: h * 0.25)
        )
        path.addCurve(
            to: CGPoint(x: w * 0.5, y: h * 0.65),
            control1: CGPoint(x: w * 0.78, y: h * 0.45),
            control2: CGPoint(x: w * 0.22, y: h * 0.55)
        )
        path.addCurve(
            to: CGPoint(x: w * 0.5, y: h),
            control1: CGPoint(x: w * 0.78, y: h * 0.8),
            control2: CGPoint(x: w * 0.22, y: h * 0.9)
        )
        return path
    }
}
