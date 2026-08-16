import SwiftUI

/// Compact, restrained sidebar row: short account name, remaining percentage,
/// and a tiny weekly reset. Clicking only selects the account to open its
/// details — it never switches Codex accounts.
struct SidebarAccountRow: View {
    let row: ProfileRow
    let snapshot: CodexUsageSnapshot
    let isSelected: Bool
    let onSelect: () -> Void

    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter
    }()

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 10) {
                AccountAvatarView(name: shortAccountName(for: row), size: 30)

                VStack(alignment: .leading, spacing: 2) {
                    Text(shortAccountName(for: row))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .truncationMode(.tail)

                    if let reset = weeklyResetText {
                        Text(reset)
                            .font(.system(size: 9))
                            .foregroundStyle(.tertiary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                }

                Spacer(minLength: 4)

                HStack(spacing: 4) {
                    Text(usageText)
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(usageRemaining == nil ? Color.secondary : usageColor)
                    if row.isActive {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 6, height: 6)
                            .shadow(color: Color.green.opacity(0.4), radius: 3)
                    }
                }
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 11)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(row.isActive ? Color.green.opacity(0.05) : Color(nsColor: .controlBackgroundColor).opacity(0.55))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(borderColor, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .help(row.isActive ? "Viewing active account" : "View account details")
    }

    private var borderColor: Color {
        if isSelected { return Color.accentColor.opacity(0.5) }
        if row.isActive { return Color.green.opacity(0.35) }
        return Color(nsColor: .separatorColor).opacity(0.28)
    }

    private var usageRemaining: Double? {
        snapshot.secondaryLimit?.leftPercent ?? snapshot.primaryLimit?.leftPercent
    }

    private var usageText: String {
        guard let usageRemaining else { return "—" }
        return "\(Int(usageRemaining.rounded()))%"
    }

    private var usageColor: Color {
        quotaLevelColor(usageRemaining, fallback: .secondary)
    }

    /// Weekly reset only, in tiny muted text. Hidden entirely when unavailable.
    private var weeklyResetText: String? {
        guard let resetAt = snapshot.secondaryLimit?.resetAt else { return nil }
        return "Weekly reset \(Self.dayFormatter.string(from: resetAt))"
    }
}
