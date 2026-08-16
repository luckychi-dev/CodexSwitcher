import Foundation

extension AccountStore {
    func profileAuthURL(_ name: String) -> URL {
        switcherHome
            .appendingPathComponent("profiles")
            .appendingPathComponent(name)
            .appendingPathComponent("auth")
            .appendingPathComponent("auth.json")
    }

    func profileEnvURL(_ name: String) -> URL {
        switcherHome
            .appendingPathComponent("profiles")
            .appendingPathComponent(name)
            .appendingPathComponent("profile.env")
    }

    func profileEnvValue(_ name: String, key: String, fallback: String = "-") -> String {
        let envURL = profileEnvURL(name)
        guard let text = try? String(contentsOf: envURL, encoding: .utf8) else {
            return fallback
        }
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            if line.hasPrefix("\(key)=") {
                return String(line.dropFirst(key.count + 1))
            }
        }
        return fallback
    }

    func writeProfileEnvValue(profile name: String, key: String, value: String?) throws {
        let envURL = profileEnvURL(name)
        var lines: [String] = []
        if let text = try? String(contentsOf: envURL, encoding: .utf8) {
            lines = text.split(separator: "\n", omittingEmptySubsequences: false)
                .map(String.init)
                .filter { !$0.hasPrefix("\(key)=") }
        } else {
            lines = ["name=\(name)"]
        }
        if let value, !value.isEmpty {
            lines.append("\(key)=\(value)")
        }
        let text = lines.joined(separator: "\n") + "\n"
        try text.write(to: envURL, atomically: true, encoding: .utf8)
    }

    func profileDesktopState(_ name: String) -> String {
        let url = profileAppSupportURL(name)
        return FileManager.default.fileExists(atPath: url.path) ? "Captured" : "Missing"
    }

    func profileAppSupportURL(_ name: String) -> URL {
        switcherHome
            .appendingPathComponent("profiles")
            .appendingPathComponent(name)
            .appendingPathComponent("app-support")
            .appendingPathComponent("Codex")
    }

    func profileCapturedAt(_ name: String) -> String {
        let envURL = switcherHome
            .appendingPathComponent("profiles")
            .appendingPathComponent(name)
            .appendingPathComponent("profile.env")
        guard let text = try? String(contentsOf: envURL, encoding: .utf8) else {
            return "-"
        }
        for line in text.split(separator: "\n") {
            if line.hasPrefix("captured_at=") {
                return String(line.dropFirst("captured_at=".count))
            }
        }
        return "-"
    }

    func profileNameForManagedHome(_ homeURL: URL, fallbackID: UUID) -> String {
        let metadata = readAuthMetadata(
            name: fallbackID.uuidString,
            authURL: homeURL.appendingPathComponent("auth.json"),
            capturedAt: "-",
            alias: "",
            desktopState: "-"
        )
        return uniqueProfileName(startingWith: sanitizedProfileBaseName(from: metadata))
    }

    /// Derives a profile-name base from account metadata, preferring the email local-part.
    func sanitizedProfileBaseName(from metadata: AuthMetadata) -> String {
        let base: String
        if metadata.email != "-" {
            base = metadata.email
                .split(separator: "@")
                .first
                .map(String.init) ?? "codex"
        } else if metadata.accountID != "-" {
            base = String(metadata.accountID.prefix(12))
        } else {
            base = "codex"
        }

        // Only ASCII letters/digits and the separators the shell validator allows.
        let cleaned = base
            .lowercased()
            .map { character -> Character in
                if character.isASCII,
                   character.isLetter || character.isNumber || character == "." || character == "_" || character == "-" {
                    return character
                }
                return "-"
            }
        let prefix = String(cleaned).trimmingCharacters(in: CharacterSet(charactersIn: ".-_"))
        return prefix.isEmpty ? "codex" : prefix
    }

    /// Chooses the profile to capture the machine-default account into when no active
    /// profile is recorded. Reuses an existing profile only when it is the same account
    /// (checked before any overwrite); otherwise picks a fresh unique name.
    func autoCaptureProfileName(for currentMetadata: AuthMetadata) -> String {
        let base = sanitizedProfileBaseName(from: currentMetadata)
        let profilesURL = switcherHome.appendingPathComponent("profiles")
        var candidate = base
        var index = 2
        while true {
            let exists = FileManager.default.fileExists(atPath: profilesURL.appendingPathComponent(candidate).path)
            if !exists {
                return candidate
            }
            if profilesRepresentSameAccount(currentMetadata, metadata(forProfile: candidate)) {
                return candidate
            }
            candidate = "\(base)-\(index)"
            index += 1
        }
    }

    func profilesRepresentSameAccount(_ a: AuthMetadata, _ b: AuthMetadata) -> Bool {
        if a.email != "-", b.email != "-", a.email == b.email { return true }
        if a.accountID != "-", b.accountID != "-", a.accountID == b.accountID { return true }
        return false
    }

    func uniqueProfileName(startingWith base: String) -> String {
        let profilesURL = switcherHome.appendingPathComponent("profiles")
        var candidate = base
        var index = 2
        while FileManager.default.fileExists(atPath: profilesURL.appendingPathComponent(candidate).path) {
            candidate = "\(base)-\(index)"
            index += 1
        }
        return candidate
    }
}
