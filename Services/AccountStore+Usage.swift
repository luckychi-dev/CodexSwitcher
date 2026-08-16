import Foundation

extension AccountStore {
    func refreshUsageSnapshotsAsync() {
        let profileIDs = rows.map(\.id)
        DispatchQueue.global(qos: .utility).async {
            var snapshots: [String: CodexUsageSnapshot] = [:]
            for profileID in profileIDs {
                let minDate = self.usageValidSinceByProfile[profileID]
                if let snapshot = self.readUsageSnapshot(forProfile: profileID, minRateLimitDate: minDate) {
                    snapshots[profileID] = snapshot
                }
            }

            DispatchQueue.main.async {
                guard !snapshots.isEmpty else { return }
                for (profileID, snapshot) in snapshots {
                    self.usageSnapshotsByProfile[profileID] = snapshot
                }
                let activeID = self.activeProfile.isEmpty ? currentSelection : self.activeProfile
                self.usageSnapshot = snapshots[activeID] ?? snapshots[currentSelection] ?? self.usageSnapshot
                self.saveUsageSnapshotsByProfile()
            }
        }
    }

    /// Refreshes usage for a single profile (used by the sidebar row refresh action).
    func refreshUsageSnapshot(for profileID: String) {
        let minDate = usageValidSinceByProfile[profileID]
        DispatchQueue.global(qos: .utility).async {
            let snapshot = self.readUsageSnapshot(forProfile: profileID, minRateLimitDate: minDate)
            DispatchQueue.main.async {
                guard let snapshot else { return }
                self.usageSnapshotsByProfile[profileID] = snapshot
                self.saveUsageSnapshotsByProfile()
            }
        }
    }

    func refreshUsageSnapshotAsync() {
        let profileID = activeProfile.isEmpty ? currentSelection : activeProfile
        let minDate = usageValidSinceByProfile[profileID]
        DispatchQueue.global(qos: .utility).async {
            let snapshot = self.readUsageSnapshot(forProfile: profileID, minRateLimitDate: minDate)
            DispatchQueue.main.async {
                guard let snapshot else { return }
                self.usageSnapshot = snapshot
                self.usageSnapshotsByProfile[profileID] = snapshot
                self.saveUsageSnapshotsByProfile()
            }
        }
    }

    func cacheUsageSnapshotForActiveProfile() {
        let profileID = activeProfile.isEmpty ? currentSelection : activeProfile
        let snapshot = readUsageSnapshot(forProfile: profileID, minRateLimitDate: usageValidSinceByProfile[profileID])
        guard let snapshot else { return }
        usageSnapshot = snapshot
        usageSnapshotsByProfile[profileID] = snapshot
        saveUsageSnapshotsByProfile()
    }

    func markUsageValidFromNow(for profileID: String) {
        usageValidSinceByProfile[profileID] = Date()
        saveUsageValidSinceByProfile()
        usageSnapshot = usageSnapshot(for: profileID)
    }

    func usageSnapshot(for profileID: String) -> CodexUsageSnapshot {
        usageSnapshotsByProfile[profileID] ?? .empty
    }

    func loadUsageSnapshotsByProfile() -> [String: CodexUsageSnapshot] {
        guard let data = UserDefaults.standard.data(forKey: usageSnapshotsDefaultsKey),
              let snapshots = try? JSONDecoder().decode([String: CodexUsageSnapshot].self, from: data) else {
            return [:]
        }
        return snapshots
    }

    func saveUsageSnapshotsByProfile() {
        guard let data = try? JSONEncoder().encode(usageSnapshotsByProfile) else { return }
        UserDefaults.standard.set(data, forKey: usageSnapshotsDefaultsKey)
    }

    func loadUsageValidSinceByProfile() -> [String: Date] {
        guard let data = UserDefaults.standard.data(forKey: usageValidSinceDefaultsKey),
              let values = try? JSONDecoder().decode([String: Date].self, from: data) else {
            return [:]
        }
        return values
    }

    func saveUsageValidSinceByProfile() {
        guard let data = try? JSONEncoder().encode(usageValidSinceByProfile) else { return }
        UserDefaults.standard.set(data, forKey: usageValidSinceDefaultsKey)
    }
}
