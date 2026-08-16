import SwiftUI

/// App shell: the compact account sidebar on the left, and a main pane that shows
/// account details for the selected row, the switch loading/success/error state
/// while switching, or a simple placeholder.
struct ManagerDashboardView: View {
    @ObservedObject var store: AccountStore

    var body: some View {
        HStack(spacing: 0) {
            ManagerSidebar(store: store)
            mainPane
        }
        .background(LiquidGlassBackground())
        .frame(minWidth: 900, minHeight: 560)
    }

    @ViewBuilder
    private var mainPane: some View {
        if store.switchingProfileID != nil || store.switchSucceeded || store.switchErrorProfileID != nil {
            SwitchStateView(store: store)
        } else if let row = selectedSavedRow {
            AccountDetailsView(
                store: store,
                row: row,
                snapshot: store.usageSnapshot(for: row.id)
            )
        } else {
            placeholder
        }
    }

    private var selectedSavedRow: ProfileRow? {
        store.rows.first { $0.id == store.selectedID && !$0.isCurrentAuth }
    }

    private var placeholder: some View {
        VStack(spacing: 12) {
            Image(systemName: "person.2.fill")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(.secondary)
            Text("Codex Accounts")
                .font(.system(size: 22, weight: .semibold))
            Text("Select an account in the sidebar to view its details.")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(32)
    }
}
