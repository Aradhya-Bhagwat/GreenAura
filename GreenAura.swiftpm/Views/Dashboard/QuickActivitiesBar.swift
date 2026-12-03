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

                                Text(action.subtitle)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            .frame(width: 132, alignment: .leading)
                            .padding(14)
                            .background(AuraTheme.cardBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(AuraTheme.borderSubtle, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(action.title), \(action.subtitle)")
                    }
                }
                .padding(.horizontal)
            }
        }
    }
}
