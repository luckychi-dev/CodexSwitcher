import Foundation

extension AccountStore {
    func perform(_ args: [String], successMessage: String, refreshUsage: Bool = true, afterSuccess: (() -> Void)? = nil, completion: ((Bool) -> Void)? = nil) {
        isWorking = true
        message = "Working..."
        DispatchQueue.global(qos: .userInitiated).async {
            let result = self.run(args)
            DispatchQueue.main.async {
                self.isWorking = false
                if result.status == 0 {
                    afterSuccess?()
                    self.message = successMessage
                    self.reload(refreshUsage: refreshUsage)
                    completion?(true)
                } else {
                    self.message = result.output.isEmpty ? "Command failed." : result.output
                    completion?(false)
                }
            }
        }
    }

    func startAutoSaveTimer() {
        autoSaveTimer?.invalidate()
        autoSaveTimer = Timer.scheduledTimer(withTimeInterval: 8, repeats: true) { [weak self] _ in
            self?.autoSaveActiveAuthIfNeeded()
            self?.refreshUsageSnapshotsAsync()
        }
        autoSaveActiveAuthIfNeeded()
        refreshUsageSnapshotsAsync()
    }

    func autoSaveActiveAuthIfNeeded() {
        guard !isWorking, !isAutoSaving, !activeProfile.isEmpty else { return }

        let profile = activeProfile
        let currentURL = Self.currentAuthURL()
        let savedURL = profileAuthURL(profile)
        guard let currentData = try? Data(contentsOf: currentURL),
              !currentData.isEmpty,
              authLooksUsable(currentData) else {
            return
        }

        let savedData = try? Data(contentsOf: savedURL)
        guard savedData != currentData else { return }

        let fingerprint = "\(profile):\(currentData.count):\(currentData.hashValue)"
        guard fingerprint != lastAutoSaveFingerprint else { return }

        isAutoSaving = true
        DispatchQueue.global(qos: .utility).async {
            let result = self.run(["save-auth", profile])
            DispatchQueue.main.async {
                self.isAutoSaving = false
                self.lastAutoSaveFingerprint = fingerprint
                if result.status == 0 {
                    self.message = "Auto-saved fresh token into \(profile)."
                    self.reload()
                } else {
                    debugLog("auto save auth failed: \(result.output)")
                }
            }
        }
    }

    func authLooksUsable(_ data: Data) -> Bool {
        guard let raw = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return false
        }
        if let apiKey = raw["OPENAI_API_KEY"] as? String, !apiKey.isEmpty {
            return true
        }
        guard let tokens = raw["tokens"] as? [String: Any] else {
            return false
        }
        let hasAccess = firstString([tokens["access_token"], tokens["accessToken"]]).isEmpty == false
        let hasRefresh = firstString([tokens["refresh_token"], tokens["refreshToken"]]).isEmpty == false
        return hasAccess || hasRefresh
    }
}
