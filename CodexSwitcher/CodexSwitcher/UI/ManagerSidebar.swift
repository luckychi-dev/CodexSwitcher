import AppKit
import SwiftUI

/// Restrained sidebar: profile header on top, compact account rows in the middle
/// (clicking only selects an account to open its details), and a fixed
/// "+ Add new account" footer at the bottom.
struct ManagerSidebar: View {
    @ObservedObject var store: AccountStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SidebarProfileHeader()

            accountSection

            Spacer(minLength: 4)

            addAccountFooter
        }
        .padding(12)
        .frame(width: 300)
        .background(.regularMaterial)
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(Color(nsColor: .separatorColor).opacity(0.45))
                .frame(width: 1)
        }
    }

    @ViewBuilder
    private var accountSection: some View {
        if savedRows.isEmpty {
            emptyState
        } else {
            ScrollView {
                LazyVStack(spacing: 5) {
                    ForEach(savedRows) { row in
                        SidebarAccountRow(
                            row: row,
                            snapshot: store.usageSnapshot(for: row.id),
                            isSelected: store.selectedID == row.id,
                            onSelect: {
                                store.selectedID = row.id
                                store.loadSelected()
                            }
                        )
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private var savedRows: [ProfileRow] {
        store.rows.filter { !$0.isCurrentAuth }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "person.crop.circle.badge.plus")
                .font(.system(size: 26))
                .foregroundStyle(.secondary)
            Text("No saved accounts")
                .font(.system(size: 13, weight: .semibold))
            Text("Add your first account below to start switching.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
        .padding(.horizontal, 12)
    }

    private var addAccountFooter: some View {
        Button {
            store.addAccountWithCodexLogin()
        } label: {
            Label("Add new account", systemImage: "plus.circle.fill")
                .font(.system(size: 13, weight: .semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color.accentColor)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Color.accentColor.opacity(0.07))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .stroke(Color.accentColor.opacity(0.3), lineWidth: 1)
        )
        .disabled(store.isWorking)
        .help("Add another Codex account")
    }
}
