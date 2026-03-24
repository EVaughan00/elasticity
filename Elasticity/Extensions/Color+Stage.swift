import SwiftUI

// MARK: - Warm palette tokens

extension Color {
    static let warmCream = Color(red: 1.00, green: 0.95, blue: 0.88)
    static let warmAmber = Color(red: 0.93, green: 0.62, blue: 0.28)
    static let warmCoral = Color(red: 0.95, green: 0.45, blue: 0.30)
    static let warmGold  = Color(red: 1.00, green: 0.80, blue: 0.40)
    static let warmText  = Color(red: 1.00, green: 0.96, blue: 0.92)
    static let warmMuted = Color(red: 0.65, green: 0.55, blue: 0.45)
}

// MARK: - Stage background color

extension Color {

    static func stageBackground(for day: Int) -> Color {
        let t = Double(max(0, min(day, 90))) / 90.0

        let keyframes: [(t: Double, r: Double, g: Double, b: Double)] = [
            (0.000, 0.10, 0.06, 0.04),   // deep warm black
            (0.155, 0.14, 0.08, 0.05),   // warm dark brown (withdrawal)
            (0.500, 0.16, 0.10, 0.06),   // rich warm brown (early rewiring)
            (0.833, 0.14, 0.11, 0.07),   // golden-brown (deep rewiring)
            (1.000, 0.12, 0.10, 0.06),   // settled warm dark (rewired)
        ]

        var lower = keyframes.first!
        var upper = keyframes.last!

        for i in 0..<(keyframes.count - 1) {
            if t >= keyframes[i].t && t <= keyframes[i + 1].t {
                lower = keyframes[i]
                upper = keyframes[i + 1]
                break
            }
        }

        let span  = upper.t - lower.t
        let local = span > 0 ? (t - lower.t) / span : 0

        return Color(
            red:   lower.r + local * (upper.r - lower.r),
            green: lower.g + local * (upper.g - lower.g),
            blue:  lower.b + local * (upper.b - lower.b)
        )
    }
}

// MARK: - Stage accent colors

extension Stage {
    var accentColor: Color {
        switch self {
        case .notStarted:    return Color(red: 0.70, green: 0.50, blue: 0.30)
        case .withdrawal:    return Color(red: 0.95, green: 0.45, blue: 0.30)
        case .earlyRewiring: return Color(red: 0.93, green: 0.62, blue: 0.28)
        case .deepRewiring:  return Color(red: 1.00, green: 0.75, blue: 0.35)
        case .rewired:       return Color(red: 1.00, green: 0.85, blue: 0.45)
        }
    }
}
