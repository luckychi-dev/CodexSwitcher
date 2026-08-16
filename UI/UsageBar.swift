import SwiftUI

struct MiniQuotaStrip: View {
    let snapshot: CodexUsageSnapshot

    var body: some View {
        HStack(spacing: 8) {
            if snapshot.primaryLimit != nil {
                MiniQuotaBar(title: "5h", limit: snapshot.primaryLimit, color: .green)
            }
            MiniQuotaBar(title: "7d", limit: snapshot.secondaryLimit, color: .orange)
        }
    }
}

struct MiniQuotaBar: View {
    let title: String
    let limit: UsageLimitWindow?
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Text(title)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 2)
                Text(percentText)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(limit == nil ? .secondary : levelColor)
            }
            QuotaProgressBar(remainingPercent: limit?.leftPercent, color: levelColor)
                .frame(height: 6)
        }
    }

    private var percentText: String {
        guard let limit else { return "--" }
        return "\(Int(limit.leftPercent.rounded()))%"
    }

    private var levelColor: Color {
        quotaLevelColor(limit?.leftPercent, fallback: color)
    }
}

struct DashboardQuotaLine: View {
    let title: String
    let remainingPercent: Double?
    let detail: String
    let color: Color

    init(title: String, limit: UsageLimitWindow?, color: Color) {
        self.title = title
        self.remainingPercent = limit?.leftPercent
        self.detail = DashboardQuotaLine.resetText(for: limit)
        self.color = color
    }

    init(title: String, remainingPercent: Double?, detail: String, color: Color) {
        self.title = title
        self.remainingPercent = remainingPercent
        self.detail = detail
        self.color = color
    }

    var body: some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(width: 30, alignment: .leading)

            QuotaProgressBar(remainingPercent: remainingPercent, color: levelColor)
                .frame(height: 8)

            VStack(alignment: .trailing, spacing: 1) {
                Text(percentText)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(remainingPercent == nil ? .secondary : levelColor)
                Text(detail)
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .frame(width: 74, alignment: .trailing)
        }
    }

    private var percentText: String {
        guard let remainingPercent else { return "--%" }
        return "\(Int(remainingPercent.rounded()))%"
    }

    private var levelColor: Color {
        quotaLevelColor(remainingPercent, fallback: color)
    }

    private static func resetText(for limit: UsageLimitWindow?) -> String {
        guard let limit else { return "No data" }
        guard let resetAt = limit.resetAt else { return "Reset ?" }
        return relativeTimeText(from: resetAt)
    }
}

struct QuotaProgressBar: View {
    let remainingPercent: Double?
    let color: Color

    var body: some View {
        GeometryReader { proxy in
            let progress = max(0, min(1, (remainingPercent ?? 0) / 100))
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(Color(nsColor: .separatorColor).opacity(0.30))
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(remainingPercent == nil ? Color.secondary.opacity(0.24) : color.opacity(0.82))
                    .frame(width: proxy.size.width * progress)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
    }
}

struct UsageMeterRow: View {
    let title: String
    let remainingPercent: Double?
    let detail: String?
    let resetText: String
    let color: Color

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 0) {
            GridRow {
                Text(title)
                    .font(.system(size: 13, weight: .medium, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .frame(width: 82, alignment: .leading)

                meterBar
                    .frame(minWidth: 240, maxWidth: .infinity)

                HStack(spacing: 5) {
                    Text(leftText)
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .foregroundStyle(remainingPercent == nil ? .secondary : .primary)
                    if let detail {
                        Text("(\(detail))")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    } else {
                        Text(resetText)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                .frame(width: 250, alignment: .leading)
            }
        }
    }

    private var meterBar: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let progress = max(0, min(1, (remainingPercent ?? 0) / 100))

            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color(nsColor: .separatorColor).opacity(0.32))

                RoundedRectangle(cornerRadius: 3)
                    .fill(remainingPercent == nil ? Color.secondary.opacity(0.24) : color.opacity(0.78))
                    .frame(width: max(0, width * progress))
            }
        }
        .frame(height: 12)
        .clipShape(RoundedRectangle(cornerRadius: 3))
    }

    private var leftText: String {
        guard let remainingPercent else { return "-- remaining" }
        return "\(Int(remainingPercent.rounded()))% remaining"
    }
}
