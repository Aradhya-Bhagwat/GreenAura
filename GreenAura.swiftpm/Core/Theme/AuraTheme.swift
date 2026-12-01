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
