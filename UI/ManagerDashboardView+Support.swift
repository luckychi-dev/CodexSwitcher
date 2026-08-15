import AppKit
import SwiftUI

extension ManagerDashboardView {
    var gridColumns: [GridItem] {
        [GridItem(.adaptive(minimum: 360, maximum: 440), spacing: 18)]
    }

    var activeProfileDisplay: String {
        if let active = store.rows.first(where: { $0.id == store.activeProfile }) {
            return active.displayName
        }
        return store.activeProfile.isEmpty ? "None" : store.activeProfile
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

    func select(_ row: ProfileRow) {
        store.selectedID = row.id
        store.loadSelected()
    }

    func canUse(_ row: ProfileRow) -> Bool {
        !store.isWorking && !row.isCurrentAuth && !row.isActive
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
}
