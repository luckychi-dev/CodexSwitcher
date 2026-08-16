import Foundation

/// Sentinel profile ID that refers to the live `~/.codex/auth.json`.
let currentSelection = "__current_codex_auth__"

enum ProfileHealthLevel: String {
    case healthy
    case warning
    case error
    case unknown
}

struct ProfileHealth {
    let level: ProfileHealthLevel
    let title: String
    let detail: String
    let systemImage: String
}

struct TokenStatus {
    let key: String
    let label: String
    let state: String
    let detail: String
}

struct AuthMetadata {
    let profileName: String
    let alias: String
    let authURL: URL
    let exists: Bool
    let authMode: String
    let accountID: String
    let email: String
    let planType: String
    let workspaceID: String
    let workspaceLabel: String
    let seatType: String
    let lastRefresh: String
    let capturedAt: String
    let desktopState: String
    let hasAPIKey: Bool
    let tokens: [String: String]
    let tokenStatuses: [String: TokenStatus]
    let health: ProfileHealth

    var tokenLengths: [String: Int] {
        tokens.mapValues { $0.count }
    }

    var displayName: String {
        alias.isEmpty ? profileName : alias
    }
}

struct ProfileRow: Identifiable {
    let id: String
    let name: String
    let displayName: String
    let isCurrentAuth: Bool
    let isActive: Bool
    let subtitle: String
    let meta: String
    let health: ProfileHealth
}
