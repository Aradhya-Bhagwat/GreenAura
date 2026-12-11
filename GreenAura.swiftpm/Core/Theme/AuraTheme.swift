import SwiftUI
import UIKit

/// Semantic color and layout tokens supporting Light Mode and Dark Mode across GreenAura.
enum AuraTheme {
    static let background = Color(
        uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.06, green: 0.09, blue: 0.07, alpha: 1.0)
                : UIColor(red: 0.97, green: 0.99, blue: 0.97, alpha: 1.0)
        }
    )

    static let cardBackground = Color(
        uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.11, green: 0.16, blue: 0.13, alpha: 1.0)
                : UIColor.white
        }
    )

    static let subtleSurface = Color(
        uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.14, green: 0.21, blue: 0.17, alpha: 1.0)
                : UIColor(red: 0.92, green: 0.96, blue: 0.93, alpha: 1.0)
        }
    )

    static let primaryGreen = Color(
        uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.33, green: 0.80, blue: 0.50, alpha: 1.0)
                : UIColor(red: 0.15, green: 0.50, blue: 0.28, alpha: 1.0)
        }
    )

    static let deepCTA = Color(
        uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.19, green: 0.58, blue: 0.34, alpha: 1.0)
                : UIColor(red: 0.12, green: 0.42, blue: 0.22, alpha: 1.0)
        }
    )

    static let branchBrown = Color(
        uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.58, green: 0.44, blue: 0.30, alpha: 1.0)
                : UIColor(red: 0.35, green: 0.25, blue: 0.15, alpha: 1.0)
        }
    )

    static let borderSubtle = Color(
        uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor.white.withAlphaComponent(0.10)
                : UIColor.black.withAlphaComponent(0.07)
        }
    )

    static let sessionCanvas = Color.black

    static let auraGradient = LinearGradient(
        colors: [primaryGreen, Color.mint],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let cardCornerRadius: CGFloat = 18
    static let buttonCornerRadius: CGFloat = 24
}

/// Centers content cleanly on iPad and wide screens while staying fluid on iPhone and compact split-screen layouts.
private struct AuraAdaptiveContainerModifier: ViewModifier {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    let maxWidth: CGFloat

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: horizontalSizeClass == .regular ? maxWidth : .infinity)
            .frame(maxWidth: .infinity, alignment: .center)
    }
}

/// Displays GreenAura's portrait botanical illustrations crisply edge-to-edge without blurry borders or head cropping.
struct PracticeArtworkView: View {
    let imageName: String
    var width: CGFloat? = nil
    var height: CGFloat = 220
    var cornerRadius: CGFloat = 20

    var body: some View {
        Image(imageName)
            .resizable()
            .scaledToFill()
            .frame(width: width, height: height)
            .frame(maxWidth: width == nil ? .infinity : width)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(AuraTheme.borderSubtle, lineWidth: 1)
            )
    }
}

extension View {
    /// Constrains width symmetrically on regular-width layouts (iPad / landscape) while staying responsive on iPhone.
    func auraAdaptiveContainer(maxWidth: CGFloat = 680) -> some View {
        modifier(AuraAdaptiveContainerModifier(maxWidth: maxWidth))
    }

    /// Standard symmetrical GreenAura card styling.
    func auraCardStyle(cornerRadius: CGFloat = AuraTheme.cardCornerRadius, fill: Color = AuraTheme.cardBackground) -> some View {
        self
            .background(fill)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(AuraTheme.borderSubtle, lineWidth: 1)
            )
    }
}
