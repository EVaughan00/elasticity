import UIKit
import CoreHaptics

// MARK: - HapticEngine

/// Centralised haptic feedback. Uses UIFeedbackGenerator for broad compatibility
/// and layers in CoreHaptics patterns where more nuance is needed.
enum HapticEngine {

    // MARK: - Progress: gentle satisfying pulse

    static func progressPulse() {
        // Simple medium impact — reliable, immediate, satisfying
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.prepare()
        generator.impactOccurred(intensity: 0.78)
    }

    // MARK: - Undo: light tap to confirm reversal

    static func undoTap() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred(intensity: 0.50)
    }

    // MARK: - Relapse: warning signal with a second beat

    static func relapseWarning() {
        // First: a sharp warning
        let warning = UINotificationFeedbackGenerator()
        warning.prepare()
        warning.notificationOccurred(.warning)

        // Second: a softer follow-on beat to close the loop
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            let soft = UIImpactFeedbackGenerator(style: .soft)
            soft.impactOccurred(intensity: 0.55)
        }
    }
}
