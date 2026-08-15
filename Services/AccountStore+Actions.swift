import Foundation

extension AccountStore {
    func captureCurrent() {
        let trimmed = newProfileName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            message = "Enter a profile name before capturing."
            return
        }
        guard isValidProfileName(trimmed) else {
            message = "Profile names may only use letters, numbers, dots, dashes, and underscores."
            return
        }
        perform(["capture", trimmed], successMessage: "Captured \(trimmed)") {
            self.selectedID = trimmed
            self.newProfileName = ""
        }
    }

    func addAccountWithCodexLogin() {
        guard !isWorking else { return }
        let accountID = UUID()
        let homeURL = managedHomesRoot.appendingPathComponent(accountID.uuidString, isDirectory: true)
        isWorking = true
        message = "Adding account... Complete the Codex login in the browser or terminal prompt."

        DispatchQueue.global(qos: .userInitiated).async {
            let result = self.runCodexLogin(homeURL: homeURL, timeout: 120)
            guard result.status == 0 else {
                try? FileManager.default.removeItem(at: homeURL)
                DispatchQueue.main.async {
                    self.isWorking = false
                    self.message = result.output.isEmpty ? "Codex login failed." : result.output
                }
                return
            }

            let profileName = self.profileNameForManagedHome(homeURL, fallbackID: accountID)
            let importResult = self.run(["import-home", profileName, homeURL.path])
            DispatchQueue.main.async {
                self.isWorking = false
                if importResult.status == 0 {
                    self.selectedID = profileName
                    self.message = "Added \(profileName)."
                    self.reload()
                } else {
                    try? FileManager.default.removeItem(at: homeURL)
                    self.message = importResult.output.isEmpty ? "Failed to import logged-in account." : importResult.output
                }
            }
        }
    }

    func switchSelected() {
        guard selectedID != currentSelection else {
            message = "Choose a saved profile to switch."
            return
        }
        guard selectedID != activeProfile else {
            message = "\(selectedID) is already the active profile."
            return
        }
        cacheUsageSnapshotForActiveProfile()
        let targetProfile = selectedID
        perform(["switch", targetProfile], successMessage: "Switched to \(targetProfile)", refreshUsage: false) {
            self.markUsageValidFromNow(for: targetProfile)
        }
    }

    func saveActiveProfile() {
        guard !activeProfile.isEmpty else {
            message = "No active profile yet. Capture the current login first."
            return
        }
        perform(["capture", activeProfile], successMessage: "Saved \(activeProfile)")
    }

    func saveActiveAuthNow() {
        guard !activeProfile.isEmpty else {
            message = "No active profile yet. Capture the current login first."
            return
        }
        perform(["save-auth", activeProfile], successMessage: "Saved fresh token into \(activeProfile)")
    }

    func deleteSelected() {
        guard selectedID != currentSelection else {
            message = "Current Codex cannot be deleted."
            return
        }
        guard selectedID != activeProfile else {
            message = "The active profile cannot be deleted. Switch to another profile first."
            return
        }
        let deleting = selectedID
        perform(["delete", deleting], successMessage: "Deleted \(deleting)") {
            self.selectedID = currentSelection
        }
    }
}
