import Foundation
import Observation

@MainActor
@Observable
final class Entitlements {
    static let shared = Entitlements()

    private(set) var isLifetimeUnlocked: Bool = false

    private init() {}

    func setUnlocked(_ unlocked: Bool) {
        isLifetimeUnlocked = unlocked
    }

    /// Convenience: unlocked OR active trial.
    var hasAccess: Bool {
        isLifetimeUnlocked || TrialState.default.isActive
    }
}
