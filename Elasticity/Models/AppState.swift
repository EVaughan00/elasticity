import SwiftUI
import Observation

// MARK: - Action

enum DayAction: String, Codable {
    case progressed
    case relapsed
}

// MARK: - Stage

enum Stage: String, Equatable {
    case notStarted
    case withdrawal      // Day 1–14
    case earlyRewiring   // Day 15–45
    case deepRewiring    // Day 46–75
    case rewired         // Day 76–90+

    var label: String {
        switch self {
        case .notStarted:    return ""
        case .withdrawal:    return "Withdrawal"
        case .earlyRewiring: return "Early Rewiring"
        case .deepRewiring:  return "Deep Rewiring"
        case .rewired:       return "Rewired"
        }
    }

    /// 0–1 progress fraction within the current stage
    func stageProgress(day: Int) -> Double {
        switch self {
        case .notStarted:    return 0
        case .withdrawal:    return Double(max(0, day - 1)) / 13.0
        case .earlyRewiring: return Double(max(0, day - 15)) / 30.0
        case .deepRewiring:  return Double(max(0, day - 46)) / 29.0
        case .rewired:       return Double(max(0, day - 76)) / 14.0
        }
    }
}

// MARK: - AppState

@Observable
final class AppState {

    // MARK: Stored state
    private(set) var currentDay: Int = 0
    private(set) var startDate: Date?
    private(set) var dailyLog: [String: DayAction] = [:]
    private(set) var lastActionDate: Date?

    // Decays from 1.0 → 0.0 with each "Progressed" tap after a relapse
    private(set) var relapseIntensity: Double = 0.0

    // MARK: Walkthrough
    private(set) var hasSeenWalkthrough: Bool = false

    // MARK: Transient (not persisted)
    var triggerProgressAnimation: Bool = false
    var triggerRelapseAnimation: Bool = false

    // Undo support – snapshot taken before each action
    private(set) var canUndo: Bool = false
    private var snapshotDay: Int = 0
    private var snapshotRelapseIntensity: Double = 0
    private var snapshotDailyLogKey: String?
    private var snapshotLastActionDate: Date?

    // MARK: Computed

    var stage: Stage {
        switch currentDay {
        case 0:      return .notStarted
        case 1...14:  return .withdrawal
        case 15...45: return .earlyRewiring
        case 46...75: return .deepRewiring
        default:      return .rewired
        }
    }

    /// 0–1 over the full 90-day arc
    var globalProgress: Double {
        min(Double(currentDay) / 90.0, 1.0)
    }

    var displayDay: Int {
        min(currentDay, 90)
    }

    /// True if the user has not yet tapped any button today
    var canActToday: Bool {
        guard let last = lastActionDate else { return true }
        return !Calendar.current.isDateInToday(last)
    }

    var todayAction: DayAction? {
        guard let last = lastActionDate,
              Calendar.current.isDateInToday(last) else { return nil }
        return dailyLog[dateKey(for: last)]
    }

    // MARK: Actions

    @discardableResult
    func markProgressed() -> Bool {
        guard canActToday else { return false }
        takeSnapshot()

        let key = dateKey(for: Date())
        dailyLog[key] = .progressed
        currentDay = min(currentDay + 1, 90)
        lastActionDate = Date()

        if startDate == nil { startDate = Date() }

        // Each progressed tap after a relapse decays the flare by 50 %
        relapseIntensity = max(0, relapseIntensity - 0.5)

        triggerProgressAnimation = true
        save()
        return true
    }

    @discardableResult
    func markRelapsed() -> Bool {
        guard canActToday else { return false }
        takeSnapshot()

        let key = dateKey(for: Date())
        dailyLog[key] = .relapsed
        currentDay = currentDay <= 3 ? 0 : currentDay - 3
        lastActionDate = Date()
        relapseIntensity = 1.0

        triggerRelapseAnimation = true
        save()
        return true
    }

    /// Reverts the last action taken today
    @discardableResult
    func undoLastAction() -> Bool {
        guard canUndo else { return false }

        // Remove today's log entry
        if let key = snapshotDailyLogKey {
            dailyLog.removeValue(forKey: key)
        }

        currentDay = snapshotDay
        relapseIntensity = snapshotRelapseIntensity
        lastActionDate = snapshotLastActionDate
        canUndo = false

        triggerProgressAnimation = true   // gentle visual reset
        save()
        return true
    }

    private func takeSnapshot() {
        snapshotDay = currentDay
        snapshotRelapseIntensity = relapseIntensity
        snapshotDailyLogKey = dateKey(for: Date())
        snapshotLastActionDate = lastActionDate
        canUndo = true
    }

    func completeWalkthrough() {
        hasSeenWalkthrough = true
        UserDefaults.standard.set(true, forKey: Keys.hasSeenWalkthrough)
    }

    // MARK: Debug (temporary – remove before release)

    func debugSetDay(_ day: Int) {
        currentDay = max(0, min(day, 90))
        triggerProgressAnimation = true
    }

    // MARK: Persistence

    func load() {
        let d = UserDefaults.standard
        hasSeenWalkthrough = d.bool(forKey: Keys.hasSeenWalkthrough)
        currentDay        = d.integer(forKey: Keys.currentDay)
        startDate         = d.object(forKey: Keys.startDate) as? Date
        lastActionDate    = d.object(forKey: Keys.lastActionDate) as? Date
        relapseIntensity  = d.double(forKey: Keys.relapseIntensity)

        if let data = d.data(forKey: Keys.dailyLog),
           let decoded = try? JSONDecoder().decode([String: DayAction].self, from: data) {
            dailyLog = decoded
        }

        // Restore undo snapshot
        if d.object(forKey: Keys.canUndo) != nil {
            canUndo                  = d.bool(forKey: Keys.canUndo)
            snapshotDay              = d.integer(forKey: Keys.snapshotDay)
            snapshotRelapseIntensity = d.double(forKey: Keys.snapshotRelapseIntensity)
            snapshotDailyLogKey      = d.string(forKey: Keys.snapshotDailyLogKey)
            snapshotLastActionDate   = d.object(forKey: Keys.snapshotLastActionDate) as? Date
        } else if let last = lastActionDate, Calendar.current.isDateInToday(last) {
            canUndo = true
            snapshotDailyLogKey = dateKey(for: last)
            let wasRelapse = dailyLog[dateKey(for: last)] == .relapsed
            snapshotDay = wasRelapse ? min(currentDay + 3, 90) : max(0, currentDay - 1)
            snapshotRelapseIntensity = relapseIntensity
            snapshotLastActionDate = nil
        }

        // Reset transient flags on launch
        triggerProgressAnimation = false
        triggerRelapseAnimation  = false
    }

    private func save() {
        let d = UserDefaults.standard
        d.set(currentDay,       forKey: Keys.currentDay)
        d.set(startDate,        forKey: Keys.startDate)
        d.set(lastActionDate,   forKey: Keys.lastActionDate)
        d.set(relapseIntensity, forKey: Keys.relapseIntensity)

        if let encoded = try? JSONEncoder().encode(dailyLog) {
            d.set(encoded, forKey: Keys.dailyLog)
        }

        d.set(canUndo,                  forKey: Keys.canUndo)
        d.set(snapshotDay,              forKey: Keys.snapshotDay)
        d.set(snapshotRelapseIntensity, forKey: Keys.snapshotRelapseIntensity)
        d.set(snapshotDailyLogKey,      forKey: Keys.snapshotDailyLogKey)
        d.set(snapshotLastActionDate,   forKey: Keys.snapshotLastActionDate)
    }

    // MARK: Private helpers

    private func dateKey(for date: Date) -> String {
        DateFormatter.dailyKey.string(from: date)
    }

    private enum Keys {
        static let currentDay       = "elasticity.currentDay"
        static let startDate        = "elasticity.startDate"
        static let dailyLog         = "elasticity.dailyLog"
        static let lastActionDate   = "elasticity.lastActionDate"
        static let relapseIntensity = "elasticity.relapseIntensity"
        static let hasSeenWalkthrough = "elasticity.hasSeenWalkthrough"
        static let canUndo                  = "elasticity.canUndo"
        static let snapshotDay              = "elasticity.snapshotDay"
        static let snapshotRelapseIntensity = "elasticity.snapshotRelapseIntensity"
        static let snapshotDailyLogKey      = "elasticity.snapshotDailyLogKey"
        static let snapshotLastActionDate   = "elasticity.snapshotLastActionDate"
    }
}

// MARK: - DateFormatter convenience

extension DateFormatter {
    static let dailyKey: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        return f
    }()
}
