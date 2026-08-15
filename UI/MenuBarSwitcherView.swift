import Combine
import SwiftUI

final class MenuBarState: ObservableObject {
    @Published var selectedProfileID: String = ""
    @Published var hoveredProfileID: String?
}

struct MenuBarSwitcherView: View {
    @ObservedObject var store: AccountStore
    @ObservedObject var state: MenuBarState

    let openManager: () -> Void
    let refresh: () -> Void
    let switchProfile: () -> Void
    let quit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            MenuBarUsageView(snapshot: store.usageSnapshot(for: usageProfileID), profileName: usageProfileName)

            if savedRows.isEmpty {
                emptyState
            } else {
                accountList
                switchButton
            }

            if !store.message.isEmpty {
                messageRow
            }

            Divider()

            HStack(spacing: 8) {
                Button(action: openManager) {
                    Label("Open Manager", systemImage: "macwindow")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Button(action: quit) {
                    Label("Quit", systemImage: "power")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(14)
        .frame(width: 326)
        .background(LiquidGlassBackground(themeMode: store.themeMode))
        .preferredColorScheme(store.themeMode.colorScheme)
        .tint(store.themeMode.accent)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "person.2.badge.key.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(store.themeMode.accent)
                .frame(width: 30, height: 30)
                .liquidGlass(cornerRadius: 7, tint: store.themeMode.accent)

            VStack(alignment: .leading, spacing: 2) {
                Text("Codex Accounts")
                    .font(.system(size: 14, weight: .semibold))
                Text(activeText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer()

            Button {
                store.setThemeMode(store.themeMode == .dark ? .light : .dark)
            } label: {
                Image(systemName: store.themeMode.systemImage)
                    .frame(width: 22, height: 22)
            }
            .buttonStyle(.borderless)
            .help("Switch theme")

            Button(action: refresh) {
                Image(systemName: "arrow.clockwise")
                    .frame(width: 22, height: 22)
            }
            .buttonStyle(.borderless)
            .disabled(store.isWorking)
            .help("Refresh accounts")
        }
    }

    private var accountList: some View {
        ScrollView {
            LazyVStack(spacing: 6) {
                ForEach(savedRows) { row in
                    Button {
                        state.selectedProfileID = row.id
                    } label: {
                        HStack(spacing: 9) {
                            Image(systemName: row.id == state.selectedProfileID ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(row.id == state.selectedProfileID ? Color.accentColor : .secondary)
                                .frame(width: 18)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(row.displayName)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                    .truncationMode(.tail)
                                Text(row.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }

                            Spacer(minLength: 6)

                            if row.isActive {
                                Text("Active")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.green)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 3)
                                    .background(.ultraThinMaterial)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                                            .stroke(Color.green.opacity(0.22), lineWidth: 1)
                                    )
                                    .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                            }
                        }
                        .padding(9)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(.ultraThinMaterial)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(row.id == state.selectedProfileID ? Color.accentColor.opacity(0.18) : Color.white.opacity(0.04))
                                )
                        }
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(row.id == state.selectedProfileID ? Color.accentColor.opacity(0.55) : Color.white.opacity(0.12), lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .onHover { isHovering in
                        state.hoveredProfileID = isHovering ? row.id : nil
                    }
                }
            }
        }
        .frame(maxHeight: 230)
    }

    private var switchButton: some View {
        Button(action: switchProfile) {
            Label(switchTitle, systemImage: "arrow.triangle.2.circlepath")
                .font(.system(size: 13, weight: .semibold))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .disabled(!canSwitch)
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("No saved accounts")
                .font(.system(size: 13, weight: .semibold))
            Text("Open the manager to capture the current Codex account first.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(cornerRadius: 8, tint: store.themeMode.accent)
    }

    private var messageRow: some View {
        HStack(alignment: .top, spacing: 7) {
            Image(systemName: messageColor == .red ? "exclamationmark.triangle.fill" : "info.circle.fill")
                .foregroundStyle(messageColor)
            Text(menuMessageText)
                .font(.caption)
                .foregroundStyle(messageColor)
                .lineLimit(3)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(8)
        .liquidGlass(cornerRadius: 8, tint: messageColor)
    }
}
