import SwiftUI

@MainActor
struct QuickActivitiesBar: View {
    let actions: [QuickWellnessAction]
    var onSelect: (QuickWellnessAction) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Quick Wellness Activities")
                .font(.headline)
                .padding(.horizontal)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(actions) { action in
                        actionButton(action)
                    }
                }
                .padding(.horizontal)
            }
        }
    }

    private func actionButton(_ action: QuickWellnessAction) -> some View {
        Button {
            onSelect(action)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: action.systemImage)
                    .font(.title2)
                    .foregroundStyle(AuraTheme.primaryGreen)

                Text(action.title)
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Text(action.subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Spacer(minLength: 0)
            }
            .frame(width: 140, height: 92, alignment: .topLeading)
            .padding(14)
            .auraCardStyle(cornerRadius: 16)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(action.title), \(action.subtitle)")
    }
}
