import AIUsageKit
import SwiftUI

struct SettingsView: View {
    @ObservedObject var state: AppState
    @Binding var startsAtLogin: Bool
    let onLogin: (AccountProfile) -> Void
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                }
                .buttonStyle(.borderless)
                .help(L10n.text("계정 목록으로", "Back to accounts"))
                Text(L10n.text("설정", "Settings"))
                    .font(.system(size: 18, weight: .semibold))
                Spacer()
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)

            Divider().opacity(0.45)

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {

                    settingsCard {
                        settingLabel(L10n.text("디자인", "Appearance"))
                        ViewThatFits(in: .horizontal) {
                            themePicker.pickerStyle(.segmented).controlSize(.small)
                            themePicker.pickerStyle(.menu)
                        }

                        Toggle(L10n.text("로그인할 때 자동 실행", "Start at login"), isOn: $startsAtLogin)

                        Picker(
                            L10n.text("새로고침 간격", "Refresh interval"),
                            selection: $state.configuration.refreshIntervalSeconds
                        ) {
                            Text(L10n.text("1분", "1 minute")).tag(TimeInterval(60))
                            Text(L10n.text("2분", "2 minutes")).tag(TimeInterval(120))
                            Text(L10n.text("5분", "5 minutes")).tag(TimeInterval(300))
                        }
                    }

                    if state.configuration.theme == .compactBatteries {
                        settingsCard {
                            settingLabel(L10n.text("메뉴바 설정", "Menu bar settings"))
                            HStack(spacing: 12) {
                                Text(L10n.text("배터리 크기", "Battery size"))
                                    .font(.system(size: 11, weight: .medium))
                                Slider(
                                    value: $state.configuration.compactBatteryScale,
                                    in: 1.05...2,
                                    step: 0.05)
                                Text("\(Int((state.configuration.compactBatteryScale * 100).rounded()))%")
                                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                    .frame(width: 38, alignment: .trailing)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        settingLabel(L10n.text("계정 연결 설정", "Account connection settings"))

                        ForEach($state.configuration.accounts) { $profile in
                            ProfileEditor(
                                profile: $profile,
                                onLogin: { onLogin(profile) })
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
                .padding(16)
            }
        }
    }

    private var themePicker: some View {
        Picker(L10n.text("테마", "Theme"), selection: $state.configuration.theme) {
            ForEach(ThemeID.allCases) { theme in
                Text(theme.displayName).tag(theme)
            }
        }
        .labelsHidden()
        .accessibilityLabel(Text(L10n.text("테마", "Theme")))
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

}

private struct ProfileEditor: View {
    @Binding var profile: AccountProfile
    let onLogin: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                ServiceBadge(service: profile.service)
                Text(profile.displayName)
                    .font(.system(size: 12, weight: .semibold))
                Spacer()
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
        .background(
            Color(nsColor: .controlBackgroundColor).opacity(0.7), in: RoundedRectangle(cornerRadius: 12)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.primary.opacity(0.06))
        }
    }
}
