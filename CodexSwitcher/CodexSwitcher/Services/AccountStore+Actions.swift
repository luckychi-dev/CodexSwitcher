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

    func switchSelected(completion: ((Bool) -> Void)? = nil) {
        guard selectedID != currentSelection else {
            message = "Choose a saved profile to switch."
            completion?(false)
            return
        }
        guard selectedID != activeProfile else {
            message = "\(selectedID) is already the active profile."
            completion?(false)
            return
        }
        cacheUsageSnapshotForActiveProfile()
        let targetProfile = selectedID
        if activeProfile.isEmpty {
            autoCaptureCurrentAuthThenSwitch(to: targetProfile, completion: completion)
        } else {
            switchToProfile(targetProfile, completion: completion)
        }
    }

    private func switchToProfile(_ targetProfile: String, completion: ((Bool) -> Void)? = nil) {
        perform(["switch", targetProfile], successMessage: "Switched to \(targetProfile)", refreshUsage: false, afterSuccess: {
            self.markUsageValidFromNow(for: targetProfile)
        }, completion: completion)
    }

    /// First-use flow: no active profile is recorded, so the `switch` command cannot
    /// preserve the current machine-default account for rollback. Capture it first
    /// (named after its metadata/email, without overwriting a different saved
    /// account), which also marks it active, then continue with the requested switch.
    private func autoCaptureCurrentAuthThenSwitch(to targetProfile: String, completion: ((Bool) -> Void)? = nil) {
        let captureName = autoCaptureProfileName(for: metadataForCurrentAuth())
        perform(["capture", captureName], successMessage: "Captured \(captureName)", completion: { ok in
            if ok {
                self.perform(["switch", targetProfile], successMessage: "Switched to \(targetProfile)", refreshUsage: false, afterSuccess: {
                    self.markUsageValidFromNow(for: targetProfile)
                }, completion: completion)
            } else {
                completion?(false)
            }
        })
    }

    /// Entry point for the explicit "Switch to this account" action. Drives the
    /// loading/success/error overlay states and guards against starting a second
    /// switch while one is in flight.
    func switchAccount(_ profileID: String) {
        guard switchingProfileID == nil, !isWorking else { return }
        guard profileID != currentSelection else { return }
        guard profileID != activeProfile else { return }
        successClearWorkItem?.cancel()
        selectedID = profileID
        loadSelected()
        switchingProfileID = profileID
        switchSucceeded = false
        switchError = nil
        switchErrorProfileID = nil
        switchSelected { [weak self] succeeded in
            guard let self else { return }
            self.switchingProfileID = nil
            if succeeded {
                self.switchSucceeded = true
                self.scheduleSwitchSuccessClear()
            } else {
                self.switchErrorProfileID = profileID
                self.switchError = self.message
            }
        }
    }

    func retrySwitch() {
        guard let profileID = switchErrorProfileID else { return }
        switchErrorProfileID = nil
        switchError = nil
        switchAccount(profileID)
    }

    private func scheduleSwitchSuccessClear() {
        successClearWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in
            self?.switchSucceeded = false
        }
        successClearWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8, execute: item)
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
