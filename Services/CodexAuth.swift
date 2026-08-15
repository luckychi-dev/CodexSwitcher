import Foundation

extension AccountStore {
    func decodeJWTClaims(_ jwt: String?) -> [String: Any] {
        guard let jwt else { return [:] }
        let parts = jwt.split(separator: ".")
        guard parts.count >= 2 else { return [:] }
        var payload = String(parts[1])
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        while payload.count % 4 != 0 {
            payload.append("=")
        }
        guard let data = Data(base64Encoded: payload),
              let raw = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return [:]
        }
        return raw
    }

    func firstString(_ values: [Any?]) -> String {
        for value in values {
            if let string = value as? String, !string.isEmpty {
                return string
            }
            if let dict = value as? [String: Any] {
                if let accountID = dict["chatgpt_account_id"] as? String, !accountID.isEmpty {
                    return accountID
                }
                if let accountID = dict["account_id"] as? String, !accountID.isEmpty {
                    return accountID
                }
                if let userID = dict["user_id"] as? String, !userID.isEmpty {
                    return userID
                }
            }
        }
        return ""
    }

    func firstDictionary(_ values: [Any?]) -> [String: Any] {
        for value in values {
            if let dict = value as? [String: Any] {
                return dict
            }
        }
        return [:]
    }

    func buildTokenStatuses(tokens: [String: String]) -> [String: TokenStatus] {
        var statuses: [String: TokenStatus] = [:]
        statuses["access_token"] = expiringTokenStatus(
            key: "access_token",
            label: "Access",
            token: tokens["access_token"]
        )
        statuses["id_token"] = expiringTokenStatus(
            key: "id_token",
            label: "ID token",
            token: tokens["id_token"]
        )
        if tokens["refresh_token"]?.isEmpty == false {
            statuses["refresh_token"] = TokenStatus(
                key: "refresh_token",
                label: "Refresh",
                state: "Stored",
                detail: "Available for token refresh."
            )
        } else {
            statuses["refresh_token"] = TokenStatus(
                key: "refresh_token",
                label: "Refresh",
                state: "Missing",
                detail: "Re-authentication is likely required."
            )
        }
        return statuses
    }

    func expiringTokenStatus(key: String, label: String, token: String?) -> TokenStatus {
        guard let token, !token.isEmpty else {
            return TokenStatus(key: key, label: label, state: "Missing", detail: "Token is not present.")
        }
        guard let expiry = tokenExpiryDate(token) else {
            return TokenStatus(key: key, label: label, state: "Unknown", detail: "No expiry claim found.")
        }
        if expiry <= Date() {
            return TokenStatus(key: key, label: label, state: "Expired", detail: formatRelativeExpiry(expiry))
        }
        return TokenStatus(key: key, label: label, state: "Valid", detail: formatRelativeExpiry(expiry))
    }

    func tokenExpiryDate(_ token: String) -> Date? {
        let claims = decodeJWTClaims(token)
        guard let raw = claims["exp"] else { return nil }
        if let value = raw as? Int {
            return Date(timeIntervalSince1970: TimeInterval(value))
        }
        if let value = raw as? TimeInterval {
            return Date(timeIntervalSince1970: value)
        }
        if let value = raw as? NSNumber {
            return Date(timeIntervalSince1970: value.doubleValue)
        }
        if let value = raw as? String, let seconds = TimeInterval(value) {
            return Date(timeIntervalSince1970: seconds)
        }
        return nil
    }

    func formatRelativeExpiry(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }

    func profileHealth(
        exists: Bool,
        hasAPIKey: Bool,
        tokens: [String: String],
        tokenStatuses: [String: TokenStatus],
        desktopState: String
    ) -> ProfileHealth {
        guard exists else {
            return ProfileHealth(level: .error, title: "Missing auth", detail: "auth.json is missing.", systemImage: "xmark.octagon.fill")
        }
        if hasAPIKey {
            return ProfileHealth(level: .healthy, title: "API key auth", detail: "OPENAI_API_KEY is present.", systemImage: "terminal.fill")
        }
        if tokens.isEmpty {
            return ProfileHealth(level: .error, title: "No tokens", detail: "No usable token entries were found.", systemImage: "key.slash.fill")
        }
        if tokenStatuses["refresh_token"]?.state == "Missing" {
            return ProfileHealth(level: .error, title: "Reauth needed", detail: "Refresh token is missing.", systemImage: "person.badge.key.fill")
        }
        if tokenStatuses["access_token"]?.state == "Expired" {
            return ProfileHealth(level: .warning, title: "Refresh soon", detail: "Access token is expired; refresh token is stored.", systemImage: "clock.badge.exclamationmark.fill")
        }
        if desktopState == "Missing" {
            return ProfileHealth(level: .warning, title: "Auth only", detail: "Codex Desktop state was not captured.", systemImage: "macwindow.badge.exclamationmark")
        }
        return ProfileHealth(level: .healthy, title: "Ready", detail: "Auth and Desktop state look usable.", systemImage: "checkmark.seal.fill")
    }

    func stringValue(_ value: Any?, fallback: String) -> String {
        guard let value else { return fallback }
        if let string = value as? String, !string.isEmpty {
            return string
        }
        return "\(value)"
    }

    func intValue(_ value: Any?) -> Int? {
        if let int = value as? Int {
            return int
        }
        if let number = value as? NSNumber {
            return number.intValue
        }
        if let string = value as? String {
            return Int(string)
        }
        return nil
    }

    func doubleValue(_ value: Any?) -> Double? {
        if let double = value as? Double {
            return double
        }
        if let int = value as? Int {
            return Double(int)
        }
        if let number = value as? NSNumber {
            return number.doubleValue
        }
        if let string = value as? String {
            return Double(string)
        }
        return nil
    }

    func authSummary(for url: URL) -> String {
        let metadata = readAuthMetadata(name: "Current Codex", authURL: url, capturedAt: "-", alias: "", desktopState: "-")
        if metadata.email != "-" {
            return metadata.email
        }
        return shortAccount(metadata.accountID)
    }

    func profileContextLine(_ metadata: AuthMetadata) -> String {
        let plan = metadata.planType == "-" ? "unknown plan" : metadata.planType
        let workspace = metadata.workspaceLabel != "-" ? metadata.workspaceLabel : (metadata.workspaceID != "-" ? shortAccount(metadata.workspaceID) : "Personal / unknown workspace")
        return "\(plan) | \(workspace)"
    }

    func shortAccount(_ value: String) -> String {
        guard value != "-", value.count > 12 else { return value }
        return "\(value.prefix(8))...\(value.suffix(4))"
    }

    func normalizeSlug(_ value: String) -> String {
        value.replacingOccurrences(of: "_", with: " ").replacingOccurrences(of: "-", with: " ")
    }

    func isValidProfileName(_ value: String) -> Bool {
        value.range(of: #"^[A-Za-z0-9][A-Za-z0-9._-]*$"#, options: .regularExpression) != nil
    }
}
