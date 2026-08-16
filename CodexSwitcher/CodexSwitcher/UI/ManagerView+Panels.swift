import SwiftUI

extension ManagerView {
    var usagePanel: some View {
        let snapshot = store.usageSnapshot(for: usageProfileID)
        return SectionPanel(title: "Codex Usage", systemImage: "chart.bar.xaxis") {
            VStack(spacing: 12) {
                UsageMeterRow(
                    title: "Context",
                    remainingPercent: snapshot.contextLeftPercent,
                    detail: "\(formatNumber(snapshot.contextUsed)) used / \(compactNumber(snapshot.contextWindow))",
                    resetText: snapshot.model == "-" ? "No thread data" : snapshot.model,
                    color: .blue
                )

                if snapshot.primaryLimit != nil {
                    UsageMeterRow(
                        title: "5h limit",
                        remainingPercent: snapshot.primaryLimit?.leftPercent,
                        detail: nil,
                        resetText: resetText(for: snapshot.primaryLimit),
                        color: .green
                    )
                }

                UsageMeterRow(
                    title: "7d limit",
                    remainingPercent: snapshot.secondaryLimit?.leftPercent,
                    detail: nil,
                    resetText: resetText(for: snapshot.secondaryLimit),
                    color: .orange
                )

                HStack(spacing: 8) {
                    Label(snapshot.observedAt == nil ? "Local fallback" : "Live endpoint", systemImage: snapshot.observedAt == nil ? "clock.badge.questionmark" : "antenna.radiowaves.left.and.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(snapshot.observedAt == nil ? Color.secondary : Color.cyan)
                    Spacer()
                    Text(usageUpdatedText(snapshot))
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
    }

    var usageProfileID: String {
        hoveredProfileID ?? store.selectedID
    }

    var metadataPanel: some View {
        SectionPanel(title: "Profile Details", systemImage: "list.bullet.rectangle") {
            Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 12) {
                metadataRow("Auth mode", store.selectedMetadata.authMode)
                metadataRow("Email", store.displaySensitive(store.selectedMetadata.email))
                metadataRow("Account ID", store.displaySensitive(store.selectedMetadata.accountID))
                metadataRow("Plan", store.selectedMetadata.planType)
                metadataRow("Workspace", workspaceDisplay)
                metadataRow("Seat", store.selectedMetadata.seatType)
                metadataRow("Last refresh", store.selectedMetadata.lastRefresh)
                metadataRow("Captured at", store.selectedMetadata.capturedAt)
                metadataRow("Desktop state", store.selectedMetadata.desktopState)
                metadataRow("Auth path", store.selectedMetadata.authURL.path)
            }
        }
    }

    var tokenStatusPanel: some View {
        SectionPanel(title: "Token Status", systemImage: "key.radiowaves.forward.fill") {
            VStack(spacing: 8) {
                ForEach(["access_token", "refresh_token", "id_token"], id: \.self) { key in
                    let status = store.selectedMetadata.tokenStatuses[key] ?? TokenStatus(key: key, label: store.friendlyTokenName(key), state: "Missing", detail: "Token is not present.")
                    TokenStatusRow(status: status, color: tokenStatusColor(status))
                }
            }
        }
    }

    func metadataRow(_ title: String, _ value: String) -> some View {
        GridRow {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: 96, alignment: .leading)
            Text(value)
                .font(.system(size: 13))
                .textSelection(.enabled)
                .lineLimit(1)
                .truncationMode(.middle)
        }
    }

    var tokenVault: some View {
        SectionPanel(title: "Token Vault", systemImage: "lock.shield.fill") {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Picker("Token", selection: $store.selectedTokenKey) {
                        ForEach(store.selectedMetadata.tokens.keys.sorted(), id: \.self) { key in
                            let length = store.selectedMetadata.tokenLengths[key] ?? 0
                            Text("\(store.friendlyTokenName(key)) (\(length))").tag(key)
                        }
                    }
                    .frame(width: 210)

                    Toggle("Reveal token", isOn: $store.revealToken)
                        .toggleStyle(.checkbox)

                    Spacer()

                    Button {
                        store.copySelectedToken()
                    } label: {
                        Label("Copy", systemImage: "doc.on.doc")
                    }
                    .disabled(store.selectedMetadata.tokens[store.selectedTokenKey] == nil)
                }

                ScrollView {
                    Text(store.tokenDisplay())
                        .font(.system(size: 12, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                }
                .frame(height: 132)
                .liquidGlass(cornerRadius: 8, tint: Color.accentColor)

            }
        }
    }
}
