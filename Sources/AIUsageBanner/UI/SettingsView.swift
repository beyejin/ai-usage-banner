import AIUsageKit
import SwiftUI

struct SettingsView: View {
    @ObservedObject var state: AppState
    @Binding var startsAtLogin: Bool
    let onLogin: (AccountProfile) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(L10n.text("AI Usage Banner 설정", "AI Usage Banner Settings"))
                    .font(.system(size: 20, weight: .semibold))

                settingsCard {
                    settingLabel(L10n.text("디자인", "Appearance"))
                    Picker(L10n.text("테마", "Theme"), selection: $state.configuration.theme) {
                        ForEach(ThemeID.allCases) { theme in
                            Text(theme.displayName).tag(theme)
                        }
                    }
                    .pickerStyle(.segmented)

                    Toggle(L10n.text("로그인할 때 자동 실행", "Start at login"), isOn: $startsAtLogin)

                    Picker(
                        L10n.text("새로고침 간격", "Refresh interval"),
                        selection: $state.configuration.refreshIntervalSeconds) {
                        Text(L10n.text("1분", "1 minute")).tag(TimeInterval(60))
                        Text(L10n.text("2분", "2 minutes")).tag(TimeInterval(120))
                        Text(L10n.text("5분", "5 minutes")).tag(TimeInterval(300))
                    }
                }

                settingsCard {
                    settingLabel(L10n.text("메뉴바에 표시", "Menu bar accounts"))
                    Picker("Codex", selection: $state.configuration.selectedCodexID) {
                        ForEach(enabledAccounts(.codex)) { profile in
                            Text(profile.displayName).tag(profile.id)
                        }
                    }
                    Picker("Claude", selection: $state.configuration.selectedClaudeID) {
                        ForEach(enabledAccounts(.claude)) { profile in
                            Text(profile.displayName).tag(profile.id)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        settingLabel(L10n.text("계정 프로필", "Account profiles"))
                        Spacer()
                        Menu {
                            Button("Codex") { state.addAccount(service: .codex) }
                            Button("Claude") { state.addAccount(service: .claude) }
                        } label: {
                            Label(L10n.text("추가", "Add"), systemImage: "plus")
                        }
                        .menuStyle(.borderlessButton)
                    }

                    ForEach($state.configuration.accounts) { $profile in
                        ProfileEditor(
                            profile: $profile,
                            onLogin: { onLogin(profile) },
                            onDelete: { state.removeAccount(id: profile.id) },
                            onEnabledChanged: { state.normalizeConfiguration() })
                    }
                }

                HStack {
                    Button(L10n.text("config.json 보기", "Show config.json")) {
                        state.openConfigurationFile()
                    }
                    Spacer()
                    Text(L10n.text("토큰과 이메일은 저장하지 않습니다", "Tokens and emails are never stored here"))
                        .font(.system(size: 10))
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(22)
        }
        .frame(width: 520, height: 650)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    @ViewBuilder
    private func settingsCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12, content: content)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12))
    }

    private func settingLabel(_ value: String) -> some View {
        Text(value)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.secondary)
    }

    private func enabledAccounts(_ service: ServiceKind) -> [AccountProfile] {
        state.configuration.accounts.filter { $0.service == service && $0.isEnabled }
    }
}

private struct ProfileEditor: View {
    @Binding var profile: AccountProfile
    let onLogin: () -> Void
    let onDelete: () -> Void
    let onEnabledChanged: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                ServiceBadge(service: profile.service)
                TextField(L10n.text("표시 이름", "Display name"), text: $profile.displayName)
                    .textFieldStyle(.roundedBorder)
                Toggle("", isOn: $profile.isEnabled)
                    .labelsHidden()
                    .onChange(of: profile.isEnabled) { _ in onEnabledChanged() }
                Button(action: onDelete) {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
            }

            HStack {
                Text(L10n.text("플랜", "Plan"))
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .frame(width: 36, alignment: .leading)
                TextField("pro / plus / go", text: $profile.expectedPlan)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 110)
                Spacer()
                Button(L10n.text("로그인", "Login"), action: onLogin)
                    .controlSize(.small)
            }

            HStack(alignment: .firstTextBaseline) {
                Text(L10n.text("경로", "Path"))
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .frame(width: 36, alignment: .leading)
                TextField("Config directory", text: $profile.configDirectory)
                    .font(.system(size: 10, design: .monospaced))
                    .textFieldStyle(.roundedBorder)
            }
        }
        .padding(12)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.7), in: RoundedRectangle(cornerRadius: 12))
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.primary.opacity(0.06))
        }
    }
}
