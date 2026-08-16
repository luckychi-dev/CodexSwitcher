import SwiftUI

struct MenuBarUsageView: View {
    let snapshot: CodexUsageSnapshot
    let profileName: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 7) {
                Image(systemName: "chart.bar.xaxis")
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 16)
                Text("Codex Usage")
                    .font(.system(size: 12, weight: .semibold))
                Spacer()
                Text(profileName)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }

            MenuBarUsageMeterRow(
                title: "Context",
                remainingPercent: snapshot.contextLeftPercent,
                detail: "\(compactNumber(snapshot.contextUsed))/\(compactNumber(snapshot.contextWindow))"
            )

            if snapshot.primaryLimit != nil {
                MenuBarUsageMeterRow(
                    title: "5h",
                    remainingPercent: snapshot.primaryLimit?.leftPercent,
                    detail: resetText(for: snapshot.primaryLimit)
                )
            }

            MenuBarUsageMeterRow(
                title: "7d",
                remainingPercent: snapshot.secondaryLimit?.leftPercent,
                detail: resetText(for: snapshot.secondaryLimit)
            )
        }
        .padding(10)
        .liquidGlass(cornerRadius: 8, tint: Color.accentColor)
    }

    private func resetText(for limit: UsageLimitWindow?) -> String {
        guard let limit, let resetAt = limit.resetAt else { return "No data" }
        return relativeTimeText(from: resetAt)
    }
}

struct MenuBarUsageMeterRow: View {
    let title: String
    let remainingPercent: Double?
    let detail: String

    var body: some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(width: 46, alignment: .leading)

            GeometryReader { proxy in
                let progress = max(0, min(1, (remainingPercent ?? 0) / 100))
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color(nsColor: .separatorColor).opacity(0.32))
                    RoundedRectangle(cornerRadius: 3)
                        .fill(remainingPercent == nil ? Color.secondary.opacity(0.25) : Color.accentColor.opacity(0.78))
                        .frame(width: proxy.size.width * progress)
                }
            }
            .frame(height: 9)

            VStack(alignment: .trailing, spacing: 1) {
                Text(leftText)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(remainingPercent == nil ? .secondary : .primary)
                Text(detail)
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(width: 76, alignment: .trailing)
        }
    }

    private var leftText: String {
        guard let remainingPercent else { return "--%" }
        return "\(Int(remainingPercent.rounded()))%"
    }
}
