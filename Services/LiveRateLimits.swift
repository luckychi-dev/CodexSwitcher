import Foundation

extension AccountStore {
    func readLiveRateLimits(forProfile profileID: String) -> RateLimitSnapshot? {
        for authURL in usageAuthURLs(forProfile: profileID) {
            guard FileManager.default.fileExists(atPath: authURL.path) else { continue }
            let cacheKey = liveUsageCacheKey(for: authURL)
            if let cached = cachedLiveRateLimits(forKey: cacheKey) {
                return cached
            }
            if let snapshot = fetchLiveCodexRateLimits(authURL: authURL, initialCacheKey: cacheKey) {
                return snapshot
            }
        }
        return nil
    }

    func cachedLiveRateLimits(forKey cacheKey: String) -> RateLimitSnapshot? {
        liveUsageCacheLock.lock()
        defer { liveUsageCacheLock.unlock() }
        guard let cached = liveUsageCache[cacheKey],
              Date().timeIntervalSince(cached.fetchedAt) < liveUsageCacheTTL else {
            return nil
        }
        return cached.snapshot
    }

    func cacheLiveRateLimits(_ snapshot: RateLimitSnapshot, forKey cacheKey: String) {
        liveUsageCacheLock.lock()
        liveUsageCache[cacheKey] = (Date(), snapshot)
        liveUsageCacheLock.unlock()
    }

    func liveUsageCacheKey(for authURL: URL) -> String {
        let path = authURL.standardizedFileURL.path
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: path) else {
            return path
        }
        let modifiedAt = (attributes[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0
        let size = (attributes[.size] as? NSNumber)?.int64Value ?? 0
        return "\(path):\(size):\(modifiedAt)"
    }

    func fetchLiveCodexRateLimits(authURL: URL, initialCacheKey: String) -> RateLimitSnapshot? {
        guard let token = codexAccessTokenFresh(authURL: authURL) else {
            return nil
        }

        let cacheKey = liveUsageCacheKey(for: authURL)
        if cacheKey != initialCacheKey, let cached = cachedLiveRateLimits(forKey: cacheKey) {
            return cached
        }

        guard let url = URL(string: "https://chatgpt.com/backend-api/wham/usage"),
              let raw = requestJSON(
                url: url,
                method: "GET",
                headers: [
                    "Authorization": "Bearer \(token)",
                    "Accept": "application/json"
                ],
                body: nil
              ),
              let snapshot = parseCodexUsageEndpoint(raw) else {
            return nil
        }
        cacheLiveRateLimits(snapshot, forKey: cacheKey)
        return snapshot
    }
}
