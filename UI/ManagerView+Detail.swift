import SwiftUI

extension ManagerView {
    var dashboardPanel: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Label("Manager Dashboard", systemImage: "rectangle.grid.2x2.fill")
                        .font(.system(size: 20, weight: .semibold))
                    Text("Active \(activeProfileDisplay) | \(profileCount) saved profiles")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    store.reload()
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .disabled(store.isWorking)
            }

            HStack(spacing: 10) {
                FleetStatTile(
                    title: "Active",
                    value: activeProfileDisplay,
                    systemImage: "bolt.fill",
                    color: .green
                )
                FleetStatTile(
                    title: "Ready",
                    value: profileCount == 0 ? "0/0" : "\(readyProfileCount)/\(profileCount)",
                    systemImage: "checkmark.seal.fill",
                    color: .blue
                )
                FleetStatTile(
                    title: "Quota Risk",
                    value: "\(quotaRiskCount)",
                    systemImage: quotaRiskCount == 0 ? "gauge.with.dots.needle.0percent" : "gauge.with.dots.needle.100percent",
                    color: quotaRiskCount == 0 ? .green : .orange
                )
                FleetStatTile(
                    title: "Live Update",
                    value: latestUsageText,
                    systemImage: "antenna.radiowaves.left.and.right",
                    color: .cyan
                )
            }

            LazyVGrid(columns: dashboardColumns, alignment: .leading, spacing: 12) {
                ForEach(dashboardRows) { row in
                    DashboardAccountCard(
                        row: row,
                        snapshot: store.usageSnapshot(for: row.id),
                        isSelected: store.selectedID == row.id,
                        privacyMode: store.privacyMode
                    ) {
                        store.selectedID = row.id
                    }
                }
            }
        }
        .padding(18)
        .liquidGlass(cornerRadius: 8, tint: store.themeMode.accent, isProminent: true)
    }

    var dashboardColumns: [GridItem] {
        [GridItem(.adaptive(minimum: 220, maximum: 320), spacing: 12)]
    }

    var dashboardRows: [ProfileRow] {
        store.rows
    }

    var headerPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: selectedIcon)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(selectedIconColor)
                    .frame(width: 54, height: 54)
                    .liquidGlass(cornerRadius: 8, tint: selectedIconColor, isProminent: true)

                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 8) {
                        aliasHeader
                        if store.selectedID == store.activeProfile {
                            StatusPill(text: "Active", color: .green, systemImage: "checkmark.circle.fill")
                        }
                        if store.selectedID == currentSelection {
                            StatusPill(text: "Live auth", color: .blue, systemImage: "bolt.fill")
                        }
                    }

                    Text(selectedSubtitle)
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                        .lineLimit(1)
                        .truncationMode(.middle)

                    profileNameControl
                }

                Spacer()

                Button {
                    store.reload()
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .disabled(store.isWorking)
            }

            HStack(spacing: 10) {
                SummaryTile(title: "Health", value: store.selectedMetadata.health.title, systemImage: store.selectedMetadata.health.systemImage, color: healthColor(store.selectedMetadata.health))
                SummaryTile(title: "Auth file", value: store.selectedMetadata.exists ? "Found" : "Missing", systemImage: "doc.text.magnifyingglass", color: store.selectedMetadata.exists ? .green : .red)
                SummaryTile(title: "Tokens", value: "\(store.selectedMetadata.tokens.count)", systemImage: "key.horizontal.fill", color: .orange)
                SummaryTile(title: "API key", value: store.selectedMetadata.hasAPIKey ? "Present" : "None", systemImage: "terminal.fill", color: store.selectedMetadata.hasAPIKey ? .purple : .secondary)
            }
        }
        .padding(18)
        .liquidGlass(cornerRadius: 8, tint: selectedIconColor, isProminent: true)
    }
}
