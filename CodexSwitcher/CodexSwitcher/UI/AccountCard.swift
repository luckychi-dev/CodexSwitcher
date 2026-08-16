import SwiftUI

struct DashboardAccountCard: View {
    let row: ProfileRow
    let snapshot: CodexUsageSnapshot
    let isSelected: Bool
    let privacyMode: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: row.isCurrentAuth ? "bolt.circle.fill" : "person.crop.circle")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(iconColor)
                        .frame(width: 36, height: 36)
                        .background(iconColor.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))

                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(row.displayName)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                                .truncationMode(.tail)
                            if row.isActive {
                                Circle()
                                    .fill(Color.green)
                                    .frame(width: 7, height: 7)
                            }
                        }
                        Text(maskEmail(in: row.subtitle, privacyMode: privacyMode))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                    .layoutPriority(1)

                    HealthBadge(health: row.health)
                }

                VStack(spacing: 8) {
                    if snapshot.primaryLimit != nil {
                        DashboardQuotaLine(title: "5h", limit: snapshot.primaryLimit, color: .green)
                    }
                    DashboardQuotaLine(title: "7d", limit: snapshot.secondaryLimit, color: .orange)
                    DashboardQuotaLine(
                        title: "Ctx",
                        remainingPercent: remainingPercent(fromUsed: contextUsedPercent),
                        detail: contextDetail,
                        color: .blue
                    )
                }

                HStack(spacing: 6) {
                    Image(systemName: snapshot.observedAt == nil ? "clock.badge.questionmark" : "antenna.radiowaves.left.and.right")
                        .foregroundStyle(.secondary)
                    Text(observedText)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Spacer()
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 172, alignment: .topLeading)
            .background {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(isSelected ? Color.accentColor.opacity(0.16) : Color.white.opacity(0.035))
                    )
            }
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(isSelected ? Color.accentColor.opacity(0.70) : Color.white.opacity(0.12), lineWidth: isSelected ? 1.3 : 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var iconColor: Color {
        row.isCurrentAuth ? .blue : (row.isActive ? .green : .indigo)
    }

    private var contextUsedPercent: Double? {
        guard snapshot.contextWindow > 0, snapshot.contextUsed > 0 else { return nil }
        return max(0, min(100, Double(snapshot.contextUsed) / Double(snapshot.contextWindow) * 100))
    }

    private var contextDetail: String {
        guard snapshot.contextUsed > 0 else { return "No thread" }
        return "\(compactNumber(snapshot.contextUsed))/\(compactNumber(snapshot.contextWindow))"
    }

    private var observedText: String {
        guard let observedAt = snapshot.observedAt else { return "No live quota yet" }
        return "Live \(relativeTimeText(from: observedAt))"
    }
}
