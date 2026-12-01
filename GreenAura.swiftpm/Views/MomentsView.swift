import SwiftData
import SwiftUI

@MainActor
struct MomentsView: View {
    @Environment(ImageStorageService.self) private var imageStorage
    @Query(sort: \MomentEntry.date, order: .reverse) private var moments: [MomentEntry]

    @State private var selectedPracticeFilter: String? = nil
    @State private var selectedMoment: MomentEntry?

    private var availableFilterNames: [String] {
        Array(Set(moments.map(\.practiceName))).sorted()
    }

    private var filteredMoments: [MomentEntry] {
        guard let selectedPracticeFilter else { return moments }
        return moments.filter { $0.practiceName == selectedPracticeFilter }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Moments")
                            .font(.system(size: 34, weight: .bold))
                        Text("Your Personal Growth Branch")
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal)
                    .padding(.top, 20)

                    if availableFilterNames.count > 1 {
                        filterChipsBar
                    }

                    if filteredMoments.isEmpty {
                        emptyStateView
                    } else {
                        ZStack(alignment: .top) {
                            BranchPath()
                                .stroke(
                                    AuraTheme.branchBrown.opacity(0.6),
                                    style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
                                )
                                .frame(height: CGFloat(max(filteredMoments.count, 1)) * 285)
                                .padding(.top, 20)

                            VStack(spacing: 40) {
                                ForEach(Array(filteredMoments.enumerated()), id: \.element.id) { index, moment in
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
                                    .offset(x: index.isMultiple(of: 2) ? -24 : 24)
                                    .rotationEffect(.degrees(index.isMultiple(of: 2) ? -2.0 : 2.0))
                                }
                            }
                            .padding(.top, 10)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.bottom, 80)
            }
            .background(AuraTheme.background.ignoresSafeArea())
        }
        .sheet(item: $selectedMoment) { moment in
            MomentDetailSheet(moment: moment)
        }
    }

    private var filterChipsBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(title: "All", isSelected: selectedPracticeFilter == nil) {
                    selectedPracticeFilter = nil
                }
                ForEach(availableFilterNames, id: \.self) { name in
                    filterChip(title: name, isSelected: selectedPracticeFilter == name) {
                        selectedPracticeFilter = name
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
                        .frame(width: 118, height: 165)
                        .clipped()

                    Image(uiImage: after)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 118, height: 165)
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
                        .frame(width: 236, height: 165)
                        .clipped()
                } else {
                    Rectangle()
                        .fill(AuraTheme.subtleSurface)
                        .frame(width: 236, height: 130)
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

            VStack(alignment: .leading, spacing: 5) {
                Text(moment.practiceName)
                    .font(.headline.bold())

                if let shift = moment.moodShiftSummary {
                    Text(shift)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AuraTheme.primaryGreen)
                }

                if let reflection = moment.reflectionText, !reflection.isEmpty {
                    Text(reflection)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                Label(moment.date.longDateString, systemImage: "calendar")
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
