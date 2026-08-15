import AppKit
import SwiftUI

extension ManagerView {
    var profileCount: Int {
        store.rows.filter { !$0.isCurrentAuth }.count
    }

    var activeProfileDisplay: String {
        if let active = store.rows.first(where: { $0.id == store.activeProfile }) {
            return active.displayName
        }
        return store.activeProfile.isEmpty ? "None" : store.activeProfile
    }

    var readyProfileCount: Int {
        store.rows
            .filter { !$0.isCurrentAuth }
            .filter { $0.health.level == .healthy }
            .count
    }

    var quotaRiskCount: Int {
        dashboardRows.filter { row in
            let snapshot = store.usageSnapshot(for: row.id)
            return snapshot.primaryLimit?.usedPercent ?? 0 >= 90
                || snapshot.secondaryLimit?.usedPercent ?? 0 >= 90
        }.count
    }

    var latestUsageText: String {
        let latest = dashboardRows
            .compactMap { store.usageSnapshot(for: $0.id).observedAt }
            .max()
        guard let latest else { return "No live data" }
        return relativeTimeText(from: latest)
    }

    var selectedSubtitle: String {
        if store.selectedMetadata.alias.isEmpty == false, store.selectedMetadata.profileName != "Current Codex" {
            let email = store.selectedMetadata.email != "-" ? store.displaySensitive(store.selectedMetadata.email) : store.selectedMetadata.profileName
            return "\(email) | \(workspaceDisplay)"
        }
        if store.selectedMetadata.email != "-" {
            return store.displaySensitive(store.selectedMetadata.email)
        }
        if store.selectedMetadata.accountID != "-" {
            return store.displaySensitive(store.selectedMetadata.accountID)
        }
        return store.selectedMetadata.authURL.path
    }

    var workspaceDisplay: String {
        if store.selectedMetadata.workspaceLabel != "-" {
            return store.selectedMetadata.workspaceLabel
        }
        if store.selectedMetadata.workspaceID != "-" {
            return store.displaySensitive(store.selectedMetadata.workspaceID)
        }
        return "Personal / unknown workspace"
    }

    var selectedIcon: String {
        store.selectedID == currentSelection ? "bolt.circle.fill" : "person.crop.circle.fill"
    }

    var selectedIconColor: Color {
        store.selectedID == currentSelection ? .blue : .indigo
    }

    var messageColor: Color {
        let lower = store.message.lowercased()
        if lower.contains("failed") || lower.contains("error") || lower.contains("khong") || lower.contains("cannot") {
            return .red
        }
        if lower.contains("saved") || lower.contains("captured") || lower.contains("switched") || lower.contains("copied") || lower.contains("added") {
            return .green
        }
        return .secondary
    }

    var messageIcon: String {
        messageColor == .red ? "exclamationmark.triangle.fill" : "info.circle.fill"
    }

    var statusDisplayText: String {
        let trimmed = store.message.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.contains("Starting local login server") {
            return "Login started. Continue in the browser, then return here."
        }
        return trimmed.isEmpty ? "Ready" : trimmed
    }

    func healthColor(_ health: ProfileHealth) -> Color {
        switch health.level {
        case .healthy: return .green
        case .warning: return .orange
        case .error: return .red
        case .unknown: return .secondary
        }
    }

    func tokenStatusColor(_ status: TokenStatus) -> Color {
        switch status.state.lowercased() {
        case "valid", "stored", "parsed": return .green
        case "expired", "missing": return .red
        case "unknown": return .orange
        default: return .secondary
        }
    }

    func confirmDelete() {
        let alert = NSAlert()
        alert.messageText = "Delete profile \(store.selectedID)?"
        alert.informativeText = "This removes the saved auth and Codex Desktop state for this profile from the switcher store."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Delete")
        alert.addButton(withTitle: "Cancel")
        if alert.runModal() == .alertFirstButtonReturn {
            store.deleteSelected()
        }
    }

    func resetText(for limit: UsageLimitWindow?) -> String {
        guard let limit else { return "No recent data" }
        guard let resetAt = limit.resetAt else { return "Reset unknown" }
        return "resets \(relativeTimeText(from: resetAt))"
    }

    func usageUpdatedText(_ snapshot: CodexUsageSnapshot) -> String {
        if let observedAt = snapshot.observedAt {
            return "quota updated \(relativeTimeText(from: observedAt))"
        }
        if let updatedAt = snapshot.updatedAt {
            return "thread updated \(relativeTimeText(from: updatedAt))"
        }
        return "waiting for usage data"
    }
}
