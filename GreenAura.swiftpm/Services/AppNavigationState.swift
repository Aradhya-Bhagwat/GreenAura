import Observation
import Foundation

@Observable
@MainActor
final class AppNavigationState {
    var selectedTab: Int = 0
}
