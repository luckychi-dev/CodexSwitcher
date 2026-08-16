import Foundation

extension AccountStore {
    func codexAccessTokenFresh(authURL: URL) -> String? {
        guard let data = try? Data(contentsOf: authURL),
              var raw = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            return nil
        }
        var tokenMap = raw["tokens"] as? [String: Any] ?? [:]
        let accessToken = firstString([tokenMap["access_token"], tokenMap["accessToken"]])
        guard !accessToken.isEmpty else { return nil }

        let refreshThreshold = Date().addingTimeInterval(300)
        if tokenExpiryDate(accessToken).map({ $0 > refreshThreshold }) ?? true {
            return accessToken
        }

        let refreshToken = firstString([tokenMap["refresh_token"], tokenMap["refreshToken"]])
        guard !refreshToken.isEmpty,
              let refreshed = refreshCodexTokens(refreshToken: refreshToken) else {
            return nil
        }
        let newAccessToken = firstString([refreshed["access_token"], refreshed["accessToken"]])
        guard !newAccessToken.isEmpty else { return nil }

        updateTokenMap(&tokenMap, snakeKey: "access_token", camelKey: "accessToken", value: newAccessToken)
        for (snakeKey, camelKey) in [("refresh_token", "refreshToken"), ("id_token", "idToken")] {
            let value = firstString([refreshed[snakeKey], refreshed[camelKey]])
            if !value.isEmpty {
                updateTokenMap(&tokenMap, snakeKey: snakeKey, camelKey: camelKey, value: value)
            }
        }
        raw["tokens"] = tokenMap
        raw["last_refresh"] = ISO8601DateFormatter().string(from: Date())
        writeCodexAuth(raw, to: authURL)
        return newAccessToken
    }

    func refreshCodexTokens(refreshToken: String) -> [String: Any]? {
        guard let url = URL(string: "https://auth.openai.com/oauth/token"),
              let body = formURLEncodedData([
                ("client_id", "app_EMoamEEZ73f0CkXaXp7hrann"),
                ("grant_type", "refresh_token"),
                ("refresh_token", refreshToken)
              ]) else {
            return nil
        }
        return requestJSON(
            url: url,
            method: "POST",
            headers: [
                "Content-Type": "application/x-www-form-urlencoded",
                "Accept": "application/json"
            ],
            body: body
        )
    }

    func updateTokenMap(_ tokenMap: inout [String: Any], snakeKey: String, camelKey: String, value: String) {
        tokenMap[snakeKey] = value
        if tokenMap[camelKey] != nil {
            tokenMap[camelKey] = value
        }
    }

    func writeCodexAuth(_ raw: [String: Any], to authURL: URL) {
        guard JSONSerialization.isValidJSONObject(raw),
              let data = try? JSONSerialization.data(withJSONObject: raw, options: [.prettyPrinted, .sortedKeys]) else {
            return
        }
        do {
            try data.write(to: authURL, options: .atomic)
            try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: authURL.path)
        } catch {
            debugLog("could not write refreshed Codex auth: \(error.localizedDescription)")
        }
    }

    func requestJSON(url: URL, method: String, headers: [String: String], body: Data?) -> [String: Any]? {
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.httpMethod = method
        request.httpBody = body
        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }

        let semaphore = DispatchSemaphore(value: 0)
        var result: [String: Any]?
        var statusCode = 0
        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            defer { semaphore.signal() }
            if let error {
                debugLog("usage endpoint request failed: \(error.localizedDescription)")
                return
            }
            statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard (200..<300).contains(statusCode),
                  let data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                return
            }
            result = json
        }
        task.resume()
        if semaphore.wait(timeout: .now() + 25) == .timedOut {
            task.cancel()
            debugLog("usage endpoint request timed out")
            return nil
        }
        if statusCode >= 400 {
            debugLog("usage endpoint returned HTTP \(statusCode)")
        }
        return result
    }

    func parseCodexUsageEndpoint(_ raw: [String: Any]) -> RateLimitSnapshot? {
        guard let rateLimit = raw["rate_limit"] as? [String: Any] else {
            return nil
        }

        var primary: UsageLimitWindow?
        var secondary: UsageLimitWindow?
        for key in ["primary_window", "secondary_window"] {
            guard let window = rateLimit[key] as? [String: Any],
                  let usedPercent = doubleValue(window["used_percent"]) else {
                continue
            }
            let windowSeconds = intValue(window["limit_window_seconds"])
                ?? intValue(window["window_seconds"])
                ?? (key == "secondary_window" ? 604800 : 18000)
            let resetAt = doubleValue(window["reset_at"]).map { Date(timeIntervalSince1970: $0) }
            let parsed = UsageLimitWindow(
                usedPercent: max(0, min(100, usedPercent)),
                windowMinutes: max(1, windowSeconds / 60),
                resetAt: resetAt
            )
            if key == "secondary_window" || windowSeconds >= 86_400 {
                secondary = parsed
            } else {
                primary = parsed
            }
        }

        guard primary != nil || secondary != nil else {
            return nil
        }
        return RateLimitSnapshot(primary: primary, secondary: secondary, observedAt: Date())
    }

    func formURLEncodedData(_ pairs: [(String, String)]) -> Data? {
        let body = pairs
            .map { "\(formEncode($0.0))=\(formEncode($0.1))" }
            .joined(separator: "&")
        return body.data(using: .utf8)
    }

    func formEncode(_ value: String) -> String {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: ":#[]@!$&'()*+,;=")
        return value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
    }
}
