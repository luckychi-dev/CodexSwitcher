import AppKit
import SwiftUI

/// Full account details shown in the main content area when a sidebar row is
/// selected. "Switch to this account" is the only action that triggers switching.
struct AccountDetailsView: View {
    @ObservedObject var store: AccountStore
    let row: ProfileRow
    let snapshot: CodexUsageSnapshot

    private static let dayTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d · HH:mm"
        return formatter
    }()

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                infoGrid
                actions
            }
            .padding(28)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            AccountAvatarView(name: shortAccountName(for: row), size: 44)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(shortAccountName(for: row))
                        .font(.system(size: 20, weight: .bold))
                        .lineLimit(1)
                        .truncationMode(.tail)
                    if let plan = planLabel(for: row) {
                        SidebarPlanBadge(text: plan)
                    }
                }
                Text(maskEmail(in: row.subtitle, privacyMode: store.privacyMode))
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .textSelection(.enabled)
            }

            Spacer(minLength: 8)

            StatusChip(
                text: row.isActive ? "Active" : "Inactive",
                color: row.isActive ? .green : .secondary,
                systemImage: row.isActive ? "checkmark.circle.fill" : nil
            )
        }
    }

    private var infoGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], alignment: .leading, spacing: 14) {
            AccountDetailItem(title: "Subscription plan", value: planLabel(for: row) ?? "—")
            AccountDetailItem(
                title: "Usage remaining",
                value: usageRemainingText,
                valueColor: usageColor,
                barRemaining: usageRemaining
            )
            if let resetAt = snapshot.secondaryLimit?.resetAt {
                AccountDetailItem(title: "Weekly reset", value: Self.dayTimeFormatter.string(from: resetAt))
            }
            if let resetAt = snapshot.primaryLimit?.resetAt {
                AccountDetailItem(title: "5-hour reset", value: Self.timeFormatter.string(from: resetAt))
            }
            AccountDetailItem(title: "Status", value: row.isActive ? "In use" : "Not in use", valueColor: row.isActive ? .green : .secondary)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor).opacity(0.6))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color(nsColor: .separatorColor).opacity(0.3), lineWidth: 1)
        )
    }

    private var actions: some View {
        HStack(spacing: 10) {
            Button {
                store.switchAccount(row.id)
            } label: {
                Label("Switch to this account", systemImage: "arrow.triangle.2.circlepath")
                    .padding(.horizontal, 4)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(store.isWorking || store.switchingProfileID != nil || row.isActive)
            .help(row.isActive ? "This account is already active" : "Switch Codex to this account")

            Button {
                store.refreshUsageSnapshot(for: row.id)
            } label: {
                Label("Refresh quota", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .disabled(store.isWorking)

            Button {
                confirmDelete()
            } label: {
                Label("Delete account", systemImage: "trash")
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .foregroundStyle(.red)
            .disabled(row.isActive || store.isWorking)
            .help(row.isActive ? "Switch to another account before deleting" : "Remove this account")
        }
    }

    private var usageRemaining: Double? {
        snapshot.secondaryLimit?.leftPercent ?? snapshot.primaryLimit?.leftPercent
    }

    private var usageRemainingText: String {
        guard let usageRemaining else { return "—" }
        return "\(Int(usageRemaining.rounded()))%"
    }

    private var usageColor: Color {
        quotaLevelColor(usageRemaining, fallback: .primary)
    }

    private func confirmDelete() {
        let alert = NSAlert()
        alert.messageText = "Delete \(shortAccountName(for: row))?"
        alert.informativeText = "This removes the saved auth and Codex Desktop state for \(row.subtitle) from the switcher store."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Delete")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        store.selectedID = row.id
        store.loadSelected()
        store.deleteSelected()
    }
}

struct AccountDetailItem: View {
    let title: String
    let value: String
    var valueColor: Color = .primary
    var barRemaining: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 15, weight: .semibold, design: .monospaced))
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .truncationMode(.middle)
            if let barRemaining {
                QuotaProgressBar(remainingPercent: barRemaining, color: quotaLevelColor(barRemaining, fallback: .accentColor))
                    .frame(height: 7)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor).opacity(0.45))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color(nsColor: .separatorColor).opacity(0.22), lineWidth: 1)
        )
    }
}
