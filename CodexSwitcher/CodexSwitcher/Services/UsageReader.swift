import Foundation

extension AccountStore {
    func readUsageSnapshot(forProfile profileID: String, minRateLimitDate: Date?) -> CodexUsageSnapshot? {
        let liveLimits = readLiveRateLimits(forProfile: profileID)
        for root in usageRoots(forProfile: profileID) {
            if let snapshot = readUsageSnapshot(from: root, minRateLimitDate: minRateLimitDate) {
                return CodexUsageSnapshot(
                    contextUsed: snapshot.contextUsed,
                    contextWindow: snapshot.contextWindow,
                    model: snapshot.model,
                    updatedAt: snapshot.updatedAt,
                    observedAt: liveLimits?.observedAt ?? snapshot.observedAt,
                    primaryLimit: liveLimits?.primary ?? snapshot.primaryLimit,
                    secondaryLimit: liveLimits?.secondary ?? snapshot.secondaryLimit
                )
            }
        }
        if let liveLimits {
            return CodexUsageSnapshot(
                contextUsed: 0,
                contextWindow: 272000,
                model: "-",
                updatedAt: nil,
                observedAt: liveLimits.observedAt,
                primaryLimit: liveLimits.primary,
                secondaryLimit: liveLimits.secondary
            )
        }
        return nil
    }

    func readUsageSnapshot(from root: URL, minRateLimitDate: Date?) -> CodexUsageSnapshot? {
        let stateDB = root.appendingPathComponent("state_5.sqlite")
        guard FileManager.default.fileExists(atPath: stateDB.path) else {
            return nil
        }

        let query = "select coalesce(tokens_used,0), coalesce(model,''), coalesce(updated_at_ms, updated_at * 1000) from threads where tokens_used > 0 order by updated_at desc limit 1;"
        let result = runExecutable("/usr/bin/sqlite3", ["-separator", "\t", stateDB.path, query])
        guard result.status == 0 else {
            debugLog("usage snapshot sqlite failed: \(result.output)")
            return nil
        }

        let parts = result.output
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .split(separator: "\t", omittingEmptySubsequences: false)
            .map(String.init)
        guard parts.count >= 3 else {
            return nil
        }

        let used = Int(parts[0]) ?? 0
        let model = parts[1].isEmpty ? "-" : parts[1]
        let updatedMillis = TimeInterval(parts[2]) ?? 0
        let contextWindow = contextWindowForModel(model)
        let limits = readRateLimits(from: root, minDate: minRateLimitDate)

        return CodexUsageSnapshot(
            contextUsed: used,
            contextWindow: contextWindow,
            model: model,
            updatedAt: updatedMillis > 0 ? Date(timeIntervalSince1970: updatedMillis / 1000) : nil,
            observedAt: limits?.observedAt,
            primaryLimit: limits?.primary,
            secondaryLimit: limits?.secondary
        )
    }

    func usageRoots(forProfile profileID: String) -> [URL] {
        var roots: [URL] = []
        if profileID == currentSelection || profileID == activeProfile {
            roots.append(codexHome)
            roots.append(codexAppSupport)
        }
        if profileID != currentSelection {
            let profileSupport = profileAppSupportURL(profileID)
            roots.append(profileSupport)
            let managedHome = profileEnvValue(profileID, key: "managed_codex_home", fallback: "")
            if !managedHome.isEmpty {
                roots.append(URL(fileURLWithPath: managedHome, isDirectory: true))
            }
        }
        var seen: Set<String> = []
        return roots.filter { seen.insert($0.standardizedFileURL.path).inserted }
    }

    func usageAuthURLs(forProfile profileID: String) -> [URL] {
        var urls: [URL] = []
        if profileID == currentSelection || profileID == activeProfile {
            urls.append(Self.currentAuthURL())
        }
        if profileID != currentSelection {
            urls.append(profileAuthURL(profileID))
            let managedHome = profileEnvValue(profileID, key: "managed_codex_home", fallback: "")
            if !managedHome.isEmpty {
                urls.append(URL(fileURLWithPath: managedHome, isDirectory: true).appendingPathComponent("auth.json"))
            }
        }
        var seen: Set<String> = []
        return urls.filter { seen.insert($0.standardizedFileURL.path).inserted }
    }

    func readRateLimits(from root: URL, minDate: Date?) -> RateLimitSnapshot? {
        let logsDB = root.appendingPathComponent("logs_2.sqlite")
        guard FileManager.default.fileExists(atPath: logsDB.path) else {
            return nil
        }

        let minSeconds = minDate.map { Int($0.timeIntervalSince1970) } ?? 0
        let query = "select ts, feedback_log_body from logs where ts >= \(minSeconds) and feedback_log_body like '%\"type\":\"codex.rate_limits\"%' order by ts desc, ts_nanos desc, id desc limit 1;"
        let result = runExecutable("/usr/bin/sqlite3", ["-separator", "\t", logsDB.path, query])
        guard result.status == 0 else {
            debugLog("rate limit sqlite failed: \(result.output)")
            return nil
        }

        let parts = result.output
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .split(separator: "\t", maxSplits: 1, omittingEmptySubsequences: false)
            .map(String.init)
        guard parts.count == 2,
              let observedSeconds = TimeInterval(parts[0]),
              let range = parts[1].range(of: #"{"type":"codex.rate_limits""#),
              let data = String(parts[1][range.lowerBound...])
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .data(using: .utf8),
              let raw = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rateLimits = raw["rate_limits"] as? [String: Any] else {
            return nil
        }

        return RateLimitSnapshot(
            primary: parseUsageLimit(rateLimits["primary"]),
            secondary: parseUsageLimit(rateLimits["secondary"]),
            observedAt: Date(timeIntervalSince1970: observedSeconds)
        )
    }

    func parseUsageLimit(_ value: Any?) -> UsageLimitWindow? {
        guard let raw = value as? [String: Any],
              let usedPercent = doubleValue(raw["used_percent"]),
              let windowMinutes = intValue(raw["window_minutes"]) else {
            return nil
        }
        let resetAt: Date?
        if let seconds = doubleValue(raw["reset_at"]) {
            resetAt = Date(timeIntervalSince1970: seconds)
        } else {
            resetAt = nil
        }
        return UsageLimitWindow(
            usedPercent: usedPercent,
            windowMinutes: windowMinutes,
            resetAt: resetAt
        )
    }

    func contextWindowForModel(_ model: String) -> Int {
        let windows = [
            "gpt-5.5": 272000,
            "gpt-5.2": 272000,
            "gpt-5.1": 272000,
            "gpt-5": 272000
        ]
        return windows[model] ?? 272000
    }
}
