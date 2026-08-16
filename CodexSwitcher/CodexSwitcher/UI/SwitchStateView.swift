import SwiftUI

/// Replaces the account details while a switch is in flight, on success, or after
/// failure. Loading shows the target account and an animated indicator; success
/// confirms the activation; failure surfaces the real error with a Try again action.
struct SwitchStateView: View {
    @ObservedObject var store: AccountStore

    var body: some View {
        Group {
            if let profileID = store.switchingProfileID {
                loading(profileID: profileID)
            } else if store.switchSucceeded {
                success
            } else if let profileID = store.switchErrorProfileID {
                error(profileID: profileID)
            } else {
                EmptyView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .transition(.opacity)
    }

    private func row(for profileID: String) -> ProfileRow? {
        store.rows.first { $0.id == profileID }
    }

    private func displayName(for profileID: String) -> String {
        row(for: profileID)?.displayName ?? profileID
    }

    private func email(for profileID: String) -> String? {
        let subtitle = row(for: profileID)?.subtitle ?? ""
        return subtitle.contains("@") ? subtitle : nil
    }

    private func loading(profileID: String) -> some View {
        VStack(spacing: 18) {
            ZStack {
                AccountAvatarView(name: displayName(for: profileID), size: 52)
                Circle()
                    .stroke(Color.accentColor.opacity(0.35), lineWidth: 2)
                    .frame(width: 60, height: 60)
            }

            VStack(spacing: 4) {
                Text("Switching to \(displayName(for: profileID))")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                if let email = email(for: profileID) {
                    Text(email)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                Text("Preparing Codex session…")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            ProgressView()
                .controlSize(.small)
        }
        .padding(32)
    }

    private var success: some View {
        let profileID = store.activeProfile.isEmpty ? (store.switchErrorProfileID ?? "") : store.activeProfile
        return VStack(spacing: 14) {
            ZStack(alignment: .bottomTrailing) {
                AccountAvatarView(name: displayName(for: profileID), size: 52)
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
                    .background(Circle().fill(Color.green).frame(width: 22, height: 22))
                    .offset(x: 2, y: 2)
            }

            Text("Account activated")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.green)
        }
        .padding(32)
    }

    private func error(profileID: String) -> some View {
        VStack(spacing: 12) {
            AccountAvatarView(name: displayName(for: profileID), size: 52)
                .opacity(0.55)

            Text("Switch failed")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.red)

            Text(store.switchError ?? "Unknown error")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(4)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                store.retrySwitch()
            } label: {
                Label("Try again", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
        }
        .padding(32)
    }
}
