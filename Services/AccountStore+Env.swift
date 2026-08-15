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

        let cleaned = base
            .lowercased()
            .map { character -> Character in
                if character.isLetter || character.isNumber || character == "." || character == "_" || character == "-" {
                    return character
                }
                return "-"
            }
        let prefix = String(cleaned).trimmingCharacters(in: CharacterSet(charactersIn: ".-_"))
        let candidate = prefix.isEmpty ? "codex" : prefix
        return uniqueProfileName(startingWith: candidate)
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
