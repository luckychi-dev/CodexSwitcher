import Foundation

extension AccountStore {
    func metadataForCurrentAuth() -> AuthMetadata {
        readAuthMetadata(
            name: "Current Codex",
            authURL: Self.currentAuthURL(),
            capturedAt: "-",
            alias: "",
            desktopState: "-"
        )
    }

    func metadata(forProfile name: String) -> AuthMetadata {
        readAuthMetadata(
            name: name,
            authURL: profileAuthURL(name),
            capturedAt: profileEnvValue(name, key: "captured_at"),
            alias: profileEnvValue(name, key: "local_alias", fallback: ""),
            desktopState: profileDesktopState(name)
        )
    }

    func readAuthMetadata(name: String, authURL: URL, capturedAt: String, alias: String, desktopState: String) -> AuthMetadata {
        guard let data = try? Data(contentsOf: authURL), !data.isEmpty else {
            return AuthMetadata(
                profileName: name,
                alias: alias,
                authURL: authURL,
                exists: false,
                authMode: "-",
                accountID: "-",
                email: "-",
                planType: "-",
                workspaceID: "-",
                workspaceLabel: "-",
                seatType: "-",
                lastRefresh: "-",
                capturedAt: capturedAt,
                desktopState: desktopState,
                hasAPIKey: false,
                tokens: [:],
                tokenStatuses: [:],
                health: ProfileHealth(level: .error, title: "Missing auth", detail: "auth.json is missing or empty.", systemImage: "xmark.octagon.fill")
            )
        }
        guard let raw = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return AuthMetadata(
                profileName: name,
                alias: alias,
                authURL: authURL,
                exists: true,
                authMode: "-",
                accountID: "-",
                email: "-",
                planType: "-",
                workspaceID: "-",
                workspaceLabel: "-",
                seatType: "-",
                lastRefresh: "-",
                capturedAt: capturedAt,
                desktopState: desktopState,
                hasAPIKey: false,
                tokens: [:],
                tokenStatuses: [:],
                health: ProfileHealth(level: .error, title: "Invalid auth", detail: "auth.json could not be parsed.", systemImage: "exclamationmark.triangle.fill")
            )
        }

        let tokenMap = raw["tokens"] as? [String: Any] ?? [:]
        var tokens: [String: String] = [:]
        let tokenAliases: [(String, [Any?])] = [
            ("access_token", [tokenMap["access_token"], tokenMap["accessToken"]]),
            ("refresh_token", [tokenMap["refresh_token"], tokenMap["refreshToken"]]),
            ("id_token", [tokenMap["id_token"], tokenMap["idToken"]])
        ]
        for (key, values) in tokenAliases {
            let value = firstString(values)
            if !value.isEmpty { tokens[key] = value }
        }

        let idTokenClaims = decodeJWTClaims(tokens["id_token"])
        let accessClaims = decodeJWTClaims(tokens["access_token"])
        let authClaims = firstDictionary([
            idTokenClaims["https://api.openai.com/auth"],
            accessClaims["https://api.openai.com/auth"]
        ])
        let email = firstString([
            idTokenClaims["email"],
            accessClaims["email"],
            accessClaims["https://api.openai.com/profile/email"]
        ])
        let accountID = firstString([
            tokenMap["account_id"],
            tokenMap["accountId"],
            idTokenClaims["https://api.openai.com/auth"],
            idTokenClaims["chatgpt_account_id"],
            idTokenClaims["sub"],
            accessClaims["sub"]
        ])
        let planType = firstString([
            authClaims["chatgpt_plan_type"],
            idTokenClaims["chatgpt_plan_type"],
            accessClaims["chatgpt_plan_type"]
        ])
        let workspaceID = firstString([
            authClaims["workspace_id"],
            authClaims["chatgpt_workspace_id"],
            authClaims["organization_id"],
            idTokenClaims["workspace_id"],
            idTokenClaims["organization_id"]
        ])
        let workspaceLabel = firstString([
            authClaims["workspace_label"],
            authClaims["workspace_name"],
            authClaims["organization_name"],
            idTokenClaims["workspace_label"],
            idTokenClaims["organization_name"]
        ])
        let seatType = firstString([
            authClaims["seat_type"],
            authClaims["chatgpt_seat_type"],
            idTokenClaims["seat_type"]
        ])
        let statuses = buildTokenStatuses(tokens: tokens)
        let hasAPIKey = (raw["OPENAI_API_KEY"] as? String)?.isEmpty == false
        let health = profileHealth(
            exists: true,
            hasAPIKey: hasAPIKey,
            tokens: tokens,
            tokenStatuses: statuses,
            desktopState: desktopState
        )
        let lastRefresh = firstString([raw["last_refresh"], raw["lastRefreshAt"], raw["lastRefresh"]])

        return AuthMetadata(
            profileName: name,
            alias: alias,
            authURL: authURL,
            exists: true,
            authMode: stringValue(raw["auth_mode"], fallback: "-"),
            accountID: accountID.isEmpty ? "-" : accountID,
            email: email.isEmpty ? "-" : email,
            planType: planType.isEmpty ? "-" : normalizeSlug(planType),
            workspaceID: workspaceID.isEmpty ? "-" : workspaceID,
            workspaceLabel: workspaceLabel.isEmpty ? "-" : workspaceLabel,
            seatType: seatType.isEmpty ? "-" : normalizeSlug(seatType),
            lastRefresh: lastRefresh.isEmpty ? "-" : lastRefresh,
            capturedAt: capturedAt,
            desktopState: desktopState,
            hasAPIKey: hasAPIKey,
            tokens: tokens,
            tokenStatuses: statuses,
            health: health
        )
    }
}
