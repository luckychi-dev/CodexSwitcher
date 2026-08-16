import SwiftUI

extension MenuBarSwitcherView {
    var savedRows: [ProfileRow] {
        store.rows.filter { !$0.isCurrentAuth }
    }

    var selectedRow: ProfileRow? {
        savedRows.first { $0.id == state.selectedProfileID }
    }

    var activeText: String {
        if let active = savedRows.first(where: { $0.id == store.activeProfile }) {
            return "Active: \(active.displayName)"
        }
        return "No active account"
    }

    var switchTitle: String {
        guard let selectedRow else { return "Switch" }
        return selectedRow.isActive ? "Already Active" : "Switch to \(selectedRow.displayName)"
    }

    var canSwitch: Bool {
        guard let selectedRow else { return false }
        return !store.isWorking && !selectedRow.isActive
    }

    var usageProfileID: String {
        if let hoveredProfileID = state.hoveredProfileID {
            return hoveredProfileID
        }
        if !state.selectedProfileID.isEmpty {
            return state.selectedProfileID
        }
        if !store.activeProfile.isEmpty {
            return store.activeProfile
        }
        return currentSelection
    }

    var usageProfileName: String {
        if let row = savedRows.first(where: { $0.id == usageProfileID }) {
            return row.displayName
        }
        return usageProfileID == currentSelection ? "Current Codex" : usageProfileID
    }

    var messageColor: Color {
        let lower = store.message.lowercased()
        if lower.contains("failed") || lower.contains("error") || lower.contains("cannot") {
            return .red
        }
        if lower.contains("saved") || lower.contains("captured") || lower.contains("switched") || lower.contains("copied") {
            return .green
        }
        return .secondary
    }

    var menuMessageText: String {
        let trimmed = store.message.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.contains("Starting local login server") {
            return "Login started. Continue in the browser, then return here."
        }
        return trimmed
    }
}
