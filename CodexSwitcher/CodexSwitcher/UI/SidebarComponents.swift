import SwiftUI

/// Uppercased initials for an account or person name ("Lucky Chi" -> "LC", "alice" -> "A").
func avatarInitials(for name: String) -> String {
    let cleaned = name.trimmingCharacters(in: .whitespacesAndNewlines)
    let words = cleaned.split(separator: " ").prefix(2)
    let letters = words.compactMap { $0.first }.map(String.init).joined()
    let result = letters.isEmpty ? String(cleaned.prefix(1)) : letters
    return result.uppercased()
}

private let avatarPalette: [Color] = [.blue, .indigo, .purple, .teal, .brown, .orange]

/// Deterministic muted color for an account, so each account keeps a subtle identity.
func avatarColor(for name: String) -> Color {
    let hash = name.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0x7fffffff }
    return avatarPalette[hash % avatarPalette.count]
}

/// Small circular avatar: solid color fill with white initials. Clean and strong.
struct AccountAvatarView: View {
    let name: String
    var size: CGFloat = 30

    var body: some View {
        ZStack {
            Circle()
                .fill(avatarColor(for: name))
            Text(avatarInitials(for: name))
                .font(.system(size: size * 0.36, weight: .bold))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
    }
}

/// Short account name derived from the email local part, e.g. alice@x.com -> alice.
func shortAccountName(for row: ProfileRow) -> String {
    if row.subtitle.contains("@") {
        let local = row.subtitle.split(separator: "@", maxSplits: 1).first.map(String.init) ?? ""
        if !local.isEmpty { return local }
    }
    return row.displayName
}

/// Plan badge text (PLUS, PRO, ...) or nil when unknown/unavailable.
func planLabel(for row: ProfileRow) -> String? {
    let piece = row.meta
        .split(separator: "|", maxSplits: 1)
        .first
        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) } ?? ""
    guard !piece.isEmpty, piece != "unknown plan", piece != "-" else { return nil }
    return piece.uppercased()
}

struct SidebarPlanBadge: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 9, weight: .heavy, design: .monospaced))
            .foregroundStyle(Color.orange)
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(Color.orange.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
    }
}

/// Top profile section of the sidebar. Mock data for now.
struct SidebarProfileHeader: View {
    var body: some View {
        HStack(spacing: 10) {
            AccountAvatarView(name: "Lucky Chi", size: 34)

            VStack(alignment: .leading, spacing: 1) {
                Text("Lucky Chi")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.primary)
                Text("CodexSwitcher")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 4)

            Image(systemName: "chevron.down")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor).opacity(0.6))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color(nsColor: .separatorColor).opacity(0.3), lineWidth: 1)
        )
    }
}
