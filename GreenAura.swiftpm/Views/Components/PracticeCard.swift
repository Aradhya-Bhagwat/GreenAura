import SwiftUI

struct PracticeCard: View {
    let practice: Practice
    var reasonBadge: String? = nil

    private var isPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(practice.imageName)
                .resizable()
                .scaledToFill()
                .frame(width: isPad ? 200 : 148, height: isPad ? 250 : 180)
                .clipShape(RoundedRectangle(cornerRadius: 16))

            VStack(alignment: .leading, spacing: 3) {
                Text(practice.name)
                    .font(isPad ? .headline.bold() : .subheadline.bold())
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Text(practice.category)
                    .font(isPad ? .subheadline : .caption)
                    .foregroundStyle(AuraTheme.primaryGreen)

                if let reasonBadge, !reasonBadge.isEmpty {
                    Text(reasonBadge)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
        }
        .frame(width: isPad ? 200 : 148, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
