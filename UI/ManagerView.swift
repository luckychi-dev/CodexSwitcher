import Combine
import SwiftUI

struct ManagerView: View {
    @ObservedObject var store: AccountStore
    @State var hoveredProfileID: String?

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Rectangle()
                .fill(Color.white.opacity(store.themeMode == .dark ? 0.08 : 0.18))
                .frame(width: 1)
            detail
        }
        .background(LiquidGlassBackground(themeMode: store.themeMode))
        .preferredColorScheme(store.themeMode.colorScheme)
        .tint(store.themeMode.accent)
        .frame(minWidth: 980, minHeight: 660)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                Image(systemName: "person.2.badge.key.fill")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(store.themeMode.accent)
                    .frame(width: 38, height: 38)
                    .liquidGlass(cornerRadius: 8, tint: store.themeMode.accent, isProminent: true)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Codex Manager")
                        .font(.system(size: 20, weight: .semibold))
                    Text("\(profileCount) saved profiles")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.bottom, 2)

            themeControl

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
                .fill(Color.white.opacity(store.themeMode == .dark ? 0.07 : 0.22))
                .frame(width: 1)
        }
    }

    private var themeControl: some View {
        HStack(spacing: 6) {
            ForEach(AppThemeMode.allCases) { mode in
                Button {
                    store.setThemeMode(mode)
                } label: {
                    Label(mode.title, systemImage: mode.systemImage)
                        .font(.system(size: 12, weight: .semibold))
                        .labelStyle(.titleAndIcon)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
                .foregroundStyle(store.themeMode == mode ? store.themeMode.accent : .secondary)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(store.themeMode == mode ? store.themeMode.accent.opacity(0.16) : Color.clear)
                )
            }
        }
        .padding(4)
        .liquidGlass(cornerRadius: 8, tint: store.themeMode.accent)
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
        .liquidGlass(cornerRadius: 8, tint: store.themeMode.accent)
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
