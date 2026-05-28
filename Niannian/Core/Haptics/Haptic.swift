import UIKit

enum HapticKind {
    case soft, light, medium, rigid, success
}

@MainActor
enum Haptic {
    private static let impactSoft   = UIImpactFeedbackGenerator(style: .soft)
    private static let impactLight  = UIImpactFeedbackGenerator(style: .light)
    private static let impactMedium = UIImpactFeedbackGenerator(style: .medium)
    private static let impactRigid  = UIImpactFeedbackGenerator(style: .rigid)
    private static let notif        = UINotificationFeedbackGenerator()

    static func fire(_ kind: HapticKind) {
        switch kind {
        case .soft:    impactSoft.impactOccurred(intensity: 0.5)
        case .light:   impactLight.impactOccurred()
        case .medium:  impactMedium.impactOccurred()
        case .rigid:   impactRigid.impactOccurred()
        case .success: notif.notificationOccurred(.success)
        }
    }

    static func prepare() {
        impactSoft.prepare()
        impactLight.prepare()
        impactMedium.prepare()
        impactRigid.prepare()
        notif.prepare()
    }
}
