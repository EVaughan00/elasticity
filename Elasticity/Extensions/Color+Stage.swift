import SwiftUI

// MARK: - Stage background color

extension Color {

    /// Smoothly interpolates background color across the 90-day arc using
    /// five keyframe colors — one at the boundary of each stage.
    static func stageBackground(for day: Int) -> Color {
        let t = Double(max(0, min(day, 90))) / 90.0

        // Keyframes: (progress fraction, r, g, b)
        let keyframes: [(t: Double, r: Double, g: Double, b: Double)] = [
            // Day  0 — deep black-red (not yet started)
            (0.000, 0.07, 0.01, 0.01),
            // Day 14 — rich dark crimson (peak withdrawal)
            (0.155, 0.22, 0.04, 0.04),
            // Day 45 — warm dark amber (early rewiring)
            (0.500, 0.18, 0.10, 0.03),
            // Day 75 — cool deep blue (deep rewiring)
            (0.833, 0.03, 0.08, 0.20),
            // Day 90 — deep indigo glow (rewired)
            (1.000, 0.04, 0.06, 0.18),
        ]

        // Find the surrounding keyframe pair
        var lower = keyframes.first!
        var upper = keyframes.last!

        for i in 0..<(keyframes.count - 1) {
            if t >= keyframes[i].t && t <= keyframes[i + 1].t {
                lower = keyframes[i]
                upper = keyframes[i + 1]
                break
            }
        }

        let span = upper.t - lower.t
        let local = span > 0 ? (t - lower.t) / span : 0

        return Color(
            red:   lower.r + local * (upper.r - lower.r),
            green: lower.g + local * (upper.g - lower.g),
            blue:  lower.b + local * (upper.b - lower.b)
        )
    }
}

// MARK: - Stage accent colors (for potential future use)

extension Stage {
    /// The primary accent colour associated with this stage.
    var accentColor: Color {
        switch self {
        case .notStarted:    return Color(red: 0.45, green: 0.10, blue: 0.10)
        case .withdrawal:    return Color(red: 0.85, green: 0.20, blue: 0.10)
        case .earlyRewiring: return Color(red: 0.80, green: 0.45, blue: 0.12)
        case .deepRewiring:  return Color(red: 0.18, green: 0.45, blue: 0.90)
        case .rewired:       return Color(red: 0.30, green: 0.65, blue: 1.00)
        }
    }
}
