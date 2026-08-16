import AppKit
import Foundation
import UniformTypeIdentifiers

extension AccountStore {
    func importAuthFile() {
        let trimmed = newProfileName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            message = "Enter a profile name before importing auth.json."
            return
        }
        guard isValidProfileName(trimmed) else {
            message = "Profile names may only use letters, numbers, dots, dashes, and underscores."
            return
        }

        let panel = NSOpenPanel()
        panel.title = "Import auth.json"
        panel.prompt = "Import"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.json]
        guard panel.runModal() == .OK, let url = panel.url else {
            message = "Import cancelled."
            return
        }

        perform(["import-auth", trimmed, url.path], successMessage: "Imported auth.json as \(trimmed)") {
            self.selectedID = trimmed
            self.newProfileName = ""
        }
    }

    func exportSelectedProfile() {
        guard selectedID != currentSelection else {
            message = "Choose a saved profile to export a backup."
            return
        }

        let panel = NSSavePanel()
        panel.title = "Export Profile Backup"
        panel.prompt = "Export"
        panel.nameFieldStringValue = "\(selectedID).codex-profile.zip"
        panel.allowedContentTypes = [.zip]
        guard panel.runModal() == .OK, let url = panel.url else {
            message = "Export cancelled."
            return
        }

        perform(["export-profile", selectedID, url.path], successMessage: "Exported \(selectedID) backup. Keep it private; it contains auth data.")
    }

    func openProfilesFolder() {
        _ = run(["open-folder"])
    }

    func openCodex() {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        task.arguments = ["-a", "Codex"]
        try? task.run()
    }
}
