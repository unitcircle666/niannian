import Foundation

struct TrialState {
    let firstLaunchKey: String
    let trialDays: Int

    static let `default` = TrialState(firstLaunchKey: "niannian.firstLaunch", trialDays: 7)

    /// Returns remaining days of free trial (0 if expired).
    /// If no first-launch timestamp exists yet, writes `now` to Keychain and returns full trialDays.
    func remainingDays(now: Date) -> Int {
        let formatter = ISO8601DateFormatter()
        if let stored = KeychainHelper.read(key: firstLaunchKey),
           let firstDate = formatter.date(from: stored) {
            let elapsed = Calendar(identifier: .gregorian)
                .dateComponents([.day], from: firstDate, to: now).day ?? 0
            return max(0, trialDays - elapsed)
        } else {
            KeychainHelper.save(key: firstLaunchKey, value: formatter.string(from: now))
            return trialDays
        }
    }

    var isActive: Bool { remainingDays(now: Date()) > 0 }
}
