import SwiftUI

struct ProfileCardButton: View {
    let row: ProfileRow
    let isSelected: Bool
    let privacyMode: Bool
    let snapshot: CodexUsageSnapshot
    let action: () -> Void
    let onHover: (Bool) -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: row.isCurrentAuth ? "bolt.circle.fill" : "person.crop.circle")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(iconColor)
                        .frame(width: 34, height: 34)
                        .background(iconColor.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 7))

                    VStack(alignment: .leading, spacing: 5) {
                        Text(row.displayName)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                        Text(maskEmail(in: row.subtitle, privacyMode: privacyMode))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Text(maskEmail(in: row.meta, privacyMode: privacyMode))
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                    .layoutPriority(1)

                    Spacer(minLength: 4)

                    VStack(alignment: .trailing, spacing: 6) {
                        if row.isActive {
                            StatusPill(text: "Active", color: .green, systemImage: "checkmark.circle.fill")
                        }
                        HealthBadge(health: row.health)
                    }
                    .frame(width: 92, alignment: .trailing)
                }

                MiniQuotaStrip(snapshot: snapshot)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(cardBackground)
                    )
            }
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(isSelected ? Color.accentColor.opacity(0.72) : Color.white.opacity(0.12), lineWidth: isSelected ? 1.3 : 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover(perform: onHover)
    }

    private var iconColor: Color {
        row.isCurrentAuth ? .blue : (row.isActive ? .green : .indigo)
    }

    private var cardBackground: Color {
        isSelected ? Color.accentColor.opacity(0.18) : Color.white.opacity(0.035)
    }
}

struct StatusPill: View {
    let text: String
    let color: Color
    let systemImage: String

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.system(size: 10, weight: .bold))
            .labelStyle(.titleAndIcon)
            .foregroundStyle(color)
            .lineLimit(1)
            .frame(width: 82, alignment: .center)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(.ultraThinMaterial)
            .overlay(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .stroke(color.opacity(0.22), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
    }
}

struct HealthBadge: View {
    let health: ProfileHealth

    var body: some View {
        Label(health.title, systemImage: health.systemImage)
            .font(.system(size: 10, weight: .semibold))
            .labelStyle(.titleAndIcon)
            .foregroundStyle(color)
            .lineLimit(1)
            .truncationMode(.tail)
            .frame(width: 82, alignment: .center)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(.ultraThinMaterial)
            .overlay(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .stroke(color.opacity(0.22), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
            .help(health.detail)
    }

    private var color: Color {
        switch health.level {
        case .healthy: return .green
        case .warning: return .orange
        case .error: return .red
        case .unknown: return .secondary
        }
    }
}
