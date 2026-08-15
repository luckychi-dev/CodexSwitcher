import AppKit
import Combine
import Foundation
import SwiftUI

let managedHomesFolderName = "managed-codex-homes"

final class AccountStore: ObservableObject {
    @Published var rows: [ProfileRow] = []
    @Published var selectedID: String = currentSelection
    @Published var activeProfile: String = ""
    @Published var selectedMetadata: AuthMetadata = AccountStore.emptyMetadata()
    @Published var newProfileName: String = ""
    @Published var selectedTokenKey: String = "access_token"
    @Published var revealToken: Bool = false
    @Published var privacyMode: Bool
    @Published var themeMode: AppThemeMode
    @Published var aliasDraft: String = ""
    @Published var isEditingAlias: Bool = false
    @Published var profileNameDraft: String = ""
    @Published var isEditingProfileName: Bool = false
    @Published var isWorking: Bool = false
    @Published var message: String = "Ready"
    @Published var usageSnapshot: CodexUsageSnapshot = .empty
    @Published var usageSnapshotsByProfile: [String: CodexUsageSnapshot] = [:]
    var usageValidSinceByProfile: [String: Date] = [:]

    let switcherHome: URL
    var scriptPath: String
    let codexHome: URL
    let codexAppSupport: URL
    let managedHomesRoot: URL
    let liveUsageCacheTTL: TimeInterval = 60
    let liveUsageCacheLock = NSLock()
    var liveUsageCache: [String: (fetchedAt: Date, snapshot: RateLimitSnapshot)] = [:]
    var autoSaveTimer: Timer?
    var isAutoSaving = false
    var lastAutoSaveFingerprint = ""

    init() {
        let home = FileManager.default.homeDirectoryForCurrentUser
        switcherHome = home
            .appendingPathComponent("Library")
            .appendingPathComponent("Application Support")
            .appendingPathComponent("CodexSwitcher")
        codexHome = home.appendingPathComponent(".codex")
        codexAppSupport = home
            .appendingPathComponent("Library")
            .appendingPathComponent("Application Support")
            .appendingPathComponent("Codex")
        managedHomesRoot = switcherHome.appendingPathComponent(managedHomesFolderName)

        if let bundled = Bundle.main.path(forResource: "codex-account-switcher", ofType: "sh") {
            scriptPath = bundled
        } else {
            scriptPath = FileManager.default.currentDirectoryPath + "/codex-account-switcher.sh"
        }
        privacyMode = UserDefaults.standard.bool(forKey: "CodexSwitcherPrivacyMode")
        let storedThemeMode = UserDefaults.standard.string(forKey: themeModeDefaultsKey) ?? AppThemeMode.dark.rawValue
        themeMode = AppThemeMode(rawValue: storedThemeMode) ?? .dark
        usageSnapshotsByProfile = loadUsageSnapshotsByProfile()
        usageValidSinceByProfile = loadUsageValidSinceByProfile()

        reload()
        startAutoSaveTimer()
    }

    deinit {
        autoSaveTimer?.invalidate()
    }

    static func emptyMetadata() -> AuthMetadata {
        AuthMetadata(
            profileName: "Current Codex",
            alias: "",
            authURL: currentAuthURL(),
            exists: false,
            authMode: "-",
            accountID: "-",
            email: "-",
            planType: "-",
            workspaceID: "-",
            workspaceLabel: "-",
            seatType: "-",
            lastRefresh: "-",
            capturedAt: "-",
            desktopState: "-",
            hasAPIKey: false,
            tokens: [:],
            tokenStatuses: [:],
            health: ProfileHealth(level: .unknown, title: "Unknown", detail: "No auth metadata loaded.", systemImage: "questionmark.circle.fill")
        )
    }

    static func currentAuthURL() -> URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".codex")
            .appendingPathComponent("auth.json")
    }

    func reload(refreshUsage: Bool = true) {
        activeProfile = run(["active"]).output.trimmingCharacters(in: .whitespacesAndNewlines)
        let profileNames = run(["list", "--plain"]).output
            .split(separator: "\n")
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        var nextRows: [ProfileRow] = [
            ProfileRow(
                id: currentSelection,
                name: "Current Codex",
                displayName: "Current Codex",
                isCurrentAuth: true,
                isActive: false,
                subtitle: authSummary(for: Self.currentAuthURL()),
                meta: "Live auth file",
                health: metadataForCurrentAuth().health
            )
        ]

        for name in profileNames {
            let metadata = metadata(forProfile: name)
            let label = metadata.email != "-" ? metadata.email : shortAccount(metadata.accountID)
            let meta = profileContextLine(metadata)
            nextRows.append(
                ProfileRow(
                    id: name,
                    name: name,
                    displayName: metadata.displayName,
                    isCurrentAuth: false,
                    isActive: name == activeProfile,
                    subtitle: label,
                    meta: meta,
                    health: metadata.health
                )
            )
        }

        rows = nextRows
        if !rows.contains(where: { $0.id == selectedID }) {
            selectedID = rows.first?.id ?? currentSelection
        }
        loadSelected()
        if refreshUsage {
            refreshUsageSnapshotsAsync()
        }
    }

    func loadSelected() {
        if selectedID == currentSelection {
            selectedMetadata = metadataForCurrentAuth()
        } else {
            selectedMetadata = metadata(forProfile: selectedID)
        }
        if selectedMetadata.tokens[selectedTokenKey] == nil {
            selectedTokenKey = selectedMetadata.tokens.keys.sorted().first ?? "access_token"
        }
        aliasDraft = selectedMetadata.alias
        isEditingAlias = false
        profileNameDraft = selectedID == currentSelection ? "" : selectedID
        isEditingProfileName = false
    }

    func togglePrivacyMode() {
        privacyMode.toggle()
        UserDefaults.standard.set(privacyMode, forKey: "CodexSwitcherPrivacyMode")
    }

    func setThemeMode(_ mode: AppThemeMode) {
        themeMode = mode
        UserDefaults.standard.set(mode.rawValue, forKey: themeModeDefaultsKey)
    }

    func displaySensitive(_ value: String) -> String {
        guard privacyMode, value != "-", !value.isEmpty else { return value }
        if value.contains("@") {
            let parts = value.split(separator: "@", maxSplits: 1).map(String.init)
            let name = parts.first ?? ""
            let domain = parts.count > 1 ? parts[1] : ""
            return "\(String(name.prefix(2)))***@\(domain)"
        }
        return shortAccount(value)
    }
}
