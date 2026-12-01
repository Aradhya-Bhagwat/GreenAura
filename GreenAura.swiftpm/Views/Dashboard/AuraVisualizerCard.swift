import SwiftUI

@MainActor
struct AuraVisualizerCard: View {
    let gender: GenderOption
    let auraPercentage: Double
    let motivationText: String
    var onInfoTap: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Text("My Aura")
                    .font(.headline)
                Button(action: onInfoTap) {
                    Image(systemName: "info.circle")
                        .foregroundStyle(AuraTheme.primaryGreen)
                        .font(.subheadline)
                }
                .accessibilityLabel("How Aura Resonance is calculated")
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            ZStack {
                Circle()
                    .fill(AuraTheme.primaryGreen.opacity(0.18 + (auraPercentage * 0.35)))
                    .frame(width: 200)
                    .blur(radius: 20 + (CGFloat(auraPercentage) * 18))
                    .scaleEffect(0.85 + (auraPercentage * 0.32))

                if let imageName = gender.auraImageName {
                    Image(imageName)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 140)
                } else {
                    Image(systemName: "leaf.circle.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 120, height: 120)
                        .foregroundStyle(AuraTheme.auraGradient)
                }
            }
            .frame(height: 175)

            VStack(spacing: 8) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.gray.opacity(0.15))
                            .frame(height: 10)

                        Capsule()
                            .fill(AuraTheme.auraGradient)
                            .frame(
                                width: max(0, geo.size.width * CGFloat(min(max(auraPercentage, 0), 1))),
                                height: 10
                            )
                    }
                }
                .frame(height: 10)

                Text("\(Int(auraPercentage * 100))% Weekly Resonance")
                    .font(.system(.caption, design: .rounded).bold())
                    .foregroundStyle(AuraTheme.primaryGreen)
            }

            Text(motivationText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
        .padding()
        .background(AuraTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: AuraTheme.cardCornerRadius))
        .overlay(RoundedRectangle(cornerRadius: AuraTheme.cardCornerRadius).stroke(AuraTheme.borderSubtle, lineWidth: 1))
        .padding(.horizontal)
    }
}
