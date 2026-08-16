import Foundation

let usageSnapshotsDefaultsKey = "CodexSwitcherUsageSnapshotsByProfile.v2"
let usageValidSinceDefaultsKey = "CodexSwitcherUsageValidSinceByProfile.v2"

struct UsageLimitWindow: Codable {
    let usedPercent: Double
    let windowMinutes: Int
    let resetAt: Date?

    var leftPercent: Double {
        remainingPercent(fromUsed: usedPercent) ?? 0
    }
}

struct CodexUsageSnapshot: Codable {
    let contextUsed: Int
    let contextWindow: Int
    let model: String
    let updatedAt: Date?
    let observedAt: Date?
    let primaryLimit: UsageLimitWindow?
    let secondaryLimit: UsageLimitWindow?

    static let empty = CodexUsageSnapshot(
        contextUsed: 0,
        contextWindow: 272000,
        model: "-",
        updatedAt: nil,
        observedAt: nil,
        primaryLimit: nil,
        secondaryLimit: nil
    )

    var contextLeftPercent: Double {
        guard contextWindow > 0 else { return 0 }
        return remainingPercent(fromUsed: Double(contextUsed) / Double(contextWindow) * 100) ?? 0
    }
}

struct RateLimitSnapshot {
    let primary: UsageLimitWindow?
    let secondary: UsageLimitWindow?
    let observedAt: Date
}
