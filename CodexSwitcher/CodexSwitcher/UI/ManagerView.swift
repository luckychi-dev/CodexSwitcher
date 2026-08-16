import Combine
import SwiftUI

struct ManagerView: View {
    @ObservedObject var store: AccountStore
    @State var hoveredProfileID: String?

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Rectangle()
                .fill(Color.white.opacity(0.12))
                .frame(width: 1)
            detail
        }
        .background(LiquidGlassBackground())
        .frame(minWidth: 980, minHeight: 660)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                Image(systemName: "person.2.badge.key.fill")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 38, height: 38)
                    .liquidGlass(cornerRadius: 8, tint: Color.accentColor, isProminent: true)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Codex Manager")
                        .font(.system(size: 20, weight: .semibold))
                    Text("\(profileCount) saved profiles")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.bottom, 2)

            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(store.rows) { row in
                        ProfileCardButton(
                            row: row,
                            isSelected: store.selectedID == row.id,
                            privacyMode: store.privacyMode,
                            snapshot: store.usageSnapshot(for: row.id)
                        ) {
                            store.selectedID = row.id
                        } onHover: { isHovering in
                            hoveredProfileID = isHovering ? row.id : nil
                        }
                    }
                }
                .padding(.vertical, 2)
            }
            .onReceive(store.$selectedID.dropFirst()) { _ in
                store.revealToken = false
                store.loadSelected()
            }

            utilityButtons
        }
        .padding(18)
        .frame(width: 320)
        .background(.ultraThinMaterial)
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(Color.white.opacity(0.12))
                .frame(width: 1)
        }
    }

    private var statusPanel: some View {
        HStack(alignment: .center, spacing: 10) {
            Label("Activity", systemImage: messageIcon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(messageColor)
                .frame(width: 92, alignment: .leading)

            Text(statusDisplayText)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .truncationMode(.tail)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .liquidGlass(cornerRadius: 8, tint: messageColor)
        .help(store.message)
    }

    private var utilityButtons: some View {
        VStack(spacing: 8) {
            Button {
                store.openCodex()
            } label: {
                Label("Open Codex", systemImage: "arrow.up.forward.app")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Button {
                store.openProfilesFolder()
            } label: {
                Label("Profiles Folder", systemImage: "folder")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Button {
                store.togglePrivacyMode()
            } label: {
                Label(store.privacyMode ? "Show Details" : "Hide Details", systemImage: store.privacyMode ? "eye.slash" : "eye")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .buttonStyle(.bordered)
        .padding(10)
        .liquidGlass(cornerRadius: 8, tint: Color.accentColor)
    }

    private var detail: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                dashboardPanel
                headerPanel
                actionPanel
                usagePanel
                tokenStatusPanel
                metadataPanel
                tokenVault
                statusPanel
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
    }
}
