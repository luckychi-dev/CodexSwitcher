import SwiftUI

struct ManagerDashboardView: View {
    @ObservedObject var store: AccountStore

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            mainPane
        }
        .background(LiquidGlassBackground(themeMode: store.themeMode))
        .preferredColorScheme(store.themeMode.colorScheme)
        .tint(store.themeMode.accent)
        .frame(minWidth: 1120, minHeight: 640)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 10) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(Color.orange)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Codex")
                            .font(.system(size: 18, weight: .bold))
                        Text("Account manager")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                }

                Text("Bare command = \(activeProfileDisplay == "None" ? "default" : activeProfileDisplay)")
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .liquidGlass(cornerRadius: 8, tint: .orange, isProminent: true)

            Spacer()

            HStack(spacing: 8) {
                Button {
                    store.setThemeMode(store.themeMode == .dark ? .light : .dark)
                } label: {
                    Image(systemName: store.themeMode.systemImage)
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(.borderless)
                .help("Switch theme")

                Button {
                    store.togglePrivacyMode()
                } label: {
                    Image(systemName: store.privacyMode ? "eye.slash" : "eye")
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(.borderless)
                .help(store.privacyMode ? "Show details" : "Hide details")

                Button {
                    store.openProfilesFolder()
                } label: {
                    Image(systemName: "folder")
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(.borderless)
                .help("Profiles folder")
            }
            .padding(8)
            .liquidGlass(cornerRadius: 8, tint: store.themeMode.accent)
        }
        .padding(.horizontal, 18)
        .padding(.top, 54)
        .padding(.bottom, 18)
        .frame(width: 270)
        .background(.ultraThinMaterial)
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(Color.white.opacity(store.themeMode == .dark ? 0.06 : 0.18))
                .frame(width: 1)
        }
    }

    private var mainPane: some View {
        VStack(alignment: .leading, spacing: 22) {
            header

            ScrollView {
                LazyVGrid(columns: gridColumns, alignment: .leading, spacing: 18) {
                    ForEach(store.rows) { row in
                        AccountQuotaCard(
                            row: row,
                            snapshot: store.usageSnapshot(for: row.id),
                            isSelected: store.selectedID == row.id,
                            privacyMode: store.privacyMode,
                            canUse: canUse(row),
                            useAction: {
                                select(row)
                                store.switchSelected()
                            },
                            refreshAction: {
                                select(row)
                                store.refreshUsageSnapshotsAsync()
                            },
                            deleteAction: {
                                select(row)
                                confirmDelete()
                            }
                        )
                    }
                }
                .padding(.bottom, 28)
            }

            HStack(spacing: 8) {
                Image(systemName: messageIcon)
                    .foregroundStyle(messageColor)
                Text(statusDisplayText)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .liquidGlass(cornerRadius: 8, tint: messageColor)
        }
        .padding(.horizontal, 22)
        .padding(.top, 54)
        .padding(.bottom, 18)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            Text("Codex")
                .font(.system(size: 26, weight: .bold))

            StatusChip(text: "Ready", color: .green, systemImage: nil)

            Spacer()

            Button {
                store.addAccountWithCodexLogin()
            } label: {
                Label("Add account", systemImage: "arrow.right.to.line.compact")
            }
            .buttonStyle(GlassToolbarButtonStyle())
            .disabled(store.isWorking)

            Button {
                store.reload()
            } label: {
                Label("Refresh quota", systemImage: "arrow.clockwise")
            }
            .buttonStyle(GlassToolbarButtonStyle())
            .disabled(store.isWorking)
        }
        .padding(.vertical, 22)
        .padding(.horizontal, 22)
        .liquidGlass(cornerRadius: 8, tint: store.themeMode.accent, isProminent: true)
    }
}
