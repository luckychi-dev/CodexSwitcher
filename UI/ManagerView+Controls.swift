import SwiftUI

extension ManagerView {
    var aliasHeader: some View {
        HStack(spacing: 6) {
            if store.isEditingAlias {
                TextField("Profile alias", text: $store.aliasDraft)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 250)
                    .onSubmit {
                        store.saveAlias()
                    }
                Button {
                    store.saveAlias()
                } label: {
                    Image(systemName: "checkmark")
                }
                .buttonStyle(.borderless)
                .disabled(store.isWorking)
                Button {
                    store.cancelAliasEdit()
                } label: {
                    Image(systemName: "xmark")
                }
                .buttonStyle(.borderless)
            } else {
                Text(store.selectedMetadata.displayName)
                    .font(.system(size: 28, weight: .semibold))
                    .lineLimit(1)
                if store.selectedID != currentSelection {
                    Button {
                        store.aliasDraft = store.selectedMetadata.alias
                        store.isEditingAlias = true
                    } label: {
                        Image(systemName: "pencil")
                    }
                    .buttonStyle(.borderless)
                    .help("Edit local alias")
                }
            }
        }
    }

    var profileNameControl: some View {
        HStack(spacing: 6) {
            if store.selectedID == currentSelection {
                Label("Live Codex auth", systemImage: "bolt.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if store.isEditingProfileName {
                TextField("Profile name", text: $store.profileNameDraft)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 220)
                    .onSubmit {
                        store.renameSelectedProfile()
                    }
                Button {
                    store.renameSelectedProfile()
                } label: {
                    Image(systemName: "checkmark")
                }
                .buttonStyle(.borderless)
                .disabled(store.isWorking)
                Button {
                    store.cancelProfileRename()
                } label: {
                    Image(systemName: "xmark")
                }
                .buttonStyle(.borderless)
            } else {
                Text("Profile ID: \(store.selectedID)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                Button {
                    store.profileNameDraft = store.selectedID
                    store.isEditingProfileName = true
                } label: {
                    Label("Rename", systemImage: "text.cursor")
                }
                .font(.caption)
                .buttonStyle(.link)
                .disabled(store.isWorking)
            }
        }
    }

    var actionPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Account Actions", systemImage: "person.crop.circle.badge.gearshape")
                    .font(.headline)
                Spacer()
                Button {
                    store.addAccountWithCodexLogin()
                } label: {
                    Label(store.isWorking ? "Adding..." : "Add Account", systemImage: "person.badge.plus")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .disabled(store.isWorking)
            }

            HStack(spacing: 8) {
                TextField("profile name", text: $store.newProfileName)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 260)

                Button {
                    store.captureCurrent()
                } label: {
                    Label("Capture", systemImage: "tray.and.arrow.down.fill")
                }
                .disabled(store.isWorking)

                Button {
                    store.importAuthFile()
                } label: {
                    Label("Import auth.json", systemImage: "square.and.arrow.down")
                }
                .disabled(store.isWorking)
            }
            .controlSize(.small)
            .padding(10)
            .liquidGlass(cornerRadius: 8, tint: store.themeMode.accent)

            HStack(spacing: 10) {
                Button {
                    store.switchSelected()
                } label: {
                    ActionButtonLabel(
                        title: "Switch",
                        systemImage: "arrow.triangle.2.circlepath"
                    )
                }
                .buttonStyle(PrimaryActionButtonStyle())
                .disabled(store.isWorking || store.selectedID == currentSelection || store.selectedID == store.activeProfile)

                Button {
                    store.saveActiveProfile()
                } label: {
                    ActionButtonLabel(
                        title: "Save Active",
                        systemImage: "externaldrive.fill.badge.checkmark"
                    )
                }
                .buttonStyle(SecondaryActionButtonStyle(color: .green))
                .disabled(store.isWorking || store.activeProfile.isEmpty)

                Button {
                    store.saveActiveAuthNow()
                } label: {
                    ActionButtonLabel(
                        title: "Save Token",
                        systemImage: "key.fill"
                    )
                }
                .buttonStyle(SecondaryActionButtonStyle(color: .orange))
                .disabled(store.isWorking || store.activeProfile.isEmpty)

                Button {
                    confirmDelete()
                } label: {
                    ActionButtonLabel(
                        title: "Delete",
                        systemImage: "trash.fill"
                    )
                }
                .buttonStyle(SecondaryActionButtonStyle(color: .red))
                .disabled(store.isWorking || store.selectedID == currentSelection || store.selectedID == store.activeProfile)
            }
        }
        .padding(16)
        .liquidGlass(cornerRadius: 8, tint: store.themeMode.accent)
    }
}
