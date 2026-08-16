import SwiftUI

struct AccountQuotaCard: View {
    let row: ProfileRow
    let snapshot: CodexUsageSnapshot
    let isSelected: Bool
    let privacyMode: Bool
    let canUse: Bool
    let useAction: () -> Void
    let refreshAction: () -> Void
    let deleteAction: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        if row.isActive {
                            Circle()
                                .fill(Color.green)
                                .frame(width: 9, height: 9)
                                .shadow(color: Color.green.opacity(0.45), radius: 6)
                        }

                        Text(row.displayName)
                            .font(.system(size: 17, weight: .bold))
                            .lineLimit(1)
                            .truncationMode(.tail)

                        PlanBadge(text: planText)
                    }

                    Text(row.isCurrentAuth ? "Machine default" : maskEmail(in: row.subtitle, privacyMode: privacyMode))
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Spacer(minLength: 8)

                StatusChip(text: row.isActive ? "In use" : row.health.title, color: row.isActive ? .green : healthColor, systemImage: nil)
            }

            VStack(spacing: 13) {
                usageRemainingLine
                if snapshot.primaryLimit != nil {
                    CardQuotaLine(title: "5-hour limit", limit: snapshot.primaryLimit, color: .green)
                }
                CardQuotaLine(title: "Weekly", limit: snapshot.secondaryLimit, color: .green)
            }

            HStack(spacing: 10) {
                Button(action: useAction) {
                    Label("Use", systemImage: "arrow.counterclockwise")
                        .frame(minWidth: 68)
                }
                .buttonStyle(CardActionButtonStyle(color: .secondary))
                .disabled(!canUse)

                Spacer()

                IconGlassButton(systemImage: "arrow.clockwise", color: .secondary, action: refreshAction)

                if !row.isCurrentAuth {
                    IconGlassButton(systemImage: "trash", color: .red, action: deleteAction)
                        .disabled(row.isActive)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 196, alignment: .topLeading)
        .background {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(isSelected ? Color.orange.opacity(0.07) : Color.black.opacity(0.03))
                )
        }
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(isSelected ? Color.orange.opacity(0.86) : Color.white.opacity(0.13), lineWidth: isSelected ? 1.5 : 1)
        )
        .shadow(color: Color.black.opacity(0.10), radius: 12, x: 0, y: 8)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var usageRemainingLine: some View {
        HStack {
            Text("Usage remaining")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.primary.opacity(0.88))
            Spacer()
            Text(usageRemainingText)
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundStyle(quotaLevelColor(usageRemainingPercent, fallback: .green))
        }
    }

    private var usageRemainingPercent: Double? {
        snapshot.secondaryLimit?.leftPercent ?? snapshot.primaryLimit?.leftPercent
    }

    private var usageRemainingText: String {
        guard let usageRemainingPercent else { return "--" }
        return "\(Int(usageRemainingPercent.rounded()))%"
    }

    private var planText: String {
        let pieces = row.meta.split(separator: "|", maxSplits: 1).map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
        let plan = pieces.first ?? ""
        if plan.isEmpty || plan == "unknown plan" { return "PLAN" }
        return plan.uppercased()
    }

    private var healthColor: Color {
        switch row.health.level {
        case .healthy: return .green
        case .warning: return .orange
        case .error: return .red
        case .unknown: return .secondary
        }
    }
}

struct CardQuotaLine: View {
    let title: String
    let limit: UsageLimitWindow?
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.primary.opacity(0.88))
                Spacer()
                Text(percentText)
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundStyle(.primary)
                Text(resetText)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .frame(width: 92, alignment: .trailing)
            }

            QuotaProgressBar(remainingPercent: limit?.leftPercent, color: levelColor)
                .frame(height: 8)
        }
    }

    private var percentText: String {
        guard let limit else { return "--" }
        return "\(Int(limit.leftPercent.rounded()))%"
    }

    private var resetText: String {
        guard let resetAt = limit?.resetAt else { return "--/--, --:--" }
        let formatter = DateFormatter()
        formatter.dateFormat = "MM/dd, HH:mm"
        return formatter.string(from: resetAt)
    }

    private var levelColor: Color {
        quotaLevelColor(limit?.leftPercent, fallback: color)
    }
}

struct PlanBadge: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .heavy, design: .monospaced))
            .foregroundStyle(Color.orange)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(Color.orange.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
    }
}
