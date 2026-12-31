import UIKit

@MainActor
public enum Haptics {
    public static var enabled: Bool = true
    private static let lightGen = UIImpactFeedbackGenerator(style: .light)
    private static let medGen = UIImpactFeedbackGenerator(style: .medium)
    private static let heavyGen = UIImpactFeedbackGenerator(style: .heavy)
    private static let notifGen = UINotificationFeedbackGenerator()

    public static func tap(crit: Bool = false) {
        guard enabled else { return }
        if crit {
            medGen.impactOccurred(intensity: 0.9)
        } else {
            lightGen.impactOccurred(intensity: 0.55)
        }
    }

    public static func upgrade() {
        guard enabled else { return }
        lightGen.impactOccurred(intensity: 0.75)
    }

    public static func skill() {
        guard enabled else { return }
        heavyGen.impactOccurred(intensity: 0.85)
    }

    public static func success() {
        guard enabled else { return }
        notifGen.notificationOccurred(.success)
    }

    public static func warning() {
        guard enabled else { return }
        notifGen.notificationOccurred(.warning)
    }
}
