import AppKit
import Foundation

extension AccountStore {
    func saveAlias() {
        guard selectedID != currentSelection else {
            message = "Current Codex cannot be aliased. Capture it as a profile first."
            return
        }
        let cleaned = aliasDraft
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            try writeProfileEnvValue(profile: selectedID, key: "local_alias", value: cleaned.isEmpty ? nil : cleaned)
            message = cleaned.isEmpty ? "Cleared alias for \(selectedID)." : "Saved alias for \(selectedID)."
            isEditingAlias = false
            reload()
        } catch {
            message = "Failed to save alias: \(error.localizedDescription)"
        }
    }

    func cancelAliasEdit() {
        aliasDraft = selectedMetadata.alias
        isEditingAlias = false
    }

    func renameSelectedProfile() {
        guard selectedID != currentSelection else {
            message = "Current Codex cannot be renamed. Capture it as a profile first."
            return
        }
        let oldName = selectedID
        let cleaned = profileNameDraft
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else {
            message = "Enter a new profile name before renaming."
            return
        }
        guard cleaned != oldName else {
            isEditingProfileName = false
            return
        }
        guard isValidProfileName(cleaned) else {
            message = "Profile names may only use letters, numbers, dots, dashes, and underscores."
            return
        }
        perform(["rename", oldName, cleaned], successMessage: "Renamed \(oldName) to \(cleaned)") {
            self.selectedID = cleaned
            self.profileNameDraft = cleaned
            self.isEditingProfileName = false
        }
    }

    func cancelProfileRename() {
        profileNameDraft = selectedID == currentSelection ? "" : selectedID
        isEditingProfileName = false
    }

    func copySelectedToken() {
        guard let token = selectedMetadata.tokens[selectedTokenKey], !token.isEmpty else {
            message = "This token is not available in auth.json."
            return
        }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(token, forType: .string)
        message = "Copied \(friendlyTokenName(selectedTokenKey)) token to clipboard."
    }

    func tokenDisplay() -> String {
        guard let token = selectedMetadata.tokens[selectedTokenKey], !token.isEmpty else {
            return "No token found."
        }
        if revealToken {
            return token
        }
        let visiblePrefix = String(token.prefix(8))
        let visibleSuffix = String(token.suffix(6))
        return "\(visiblePrefix)...\(visibleSuffix)  (\(token.count) chars, hidden)"
    }

    func friendlyTokenName(_ key: String) -> String {
        switch key {
        case "access_token": return "Access"
        case "refresh_token": return "Refresh"
        case "id_token": return "ID"
        default: return key
        }
    }
}
