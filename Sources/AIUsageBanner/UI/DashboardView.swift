import AIUsageKit
import SwiftUI

struct DashboardView: View {
    @ObservedObject var state: AppState
    let onSettings: () -> Void
    let onQuit: () -> Void

    @State private var alertMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider().opacity(0.45)
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(state.configuration.accounts.filter(\.isEnabled)) { profile in
                        AccountUsageCard(
                            profile: profile,
                            usage: state.usage(id: profile.id),
                            isSelected: state.isSelected(profile.id),
                            onLogin: { openLogin(profile) })
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }
            Divider().opacity(0.45)
            footer
        }
        .frame(width: 430, height: 610)
        .background(.ultraThinMaterial)
        .alert(
            L10n.text("계정 연결", "Connect account"),
            isPresented: Binding(
                get: { alertMessage != nil },
                set: { if !$0 { alertMessage = nil } })) {
            Button(L10n.text("확인", "OK"), role: .cancel) {}
        } message: {
            Text(alertMessage ?? "")
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 3) {
                Text(L10n.text("AI 사용량", "AI Usage"))
                    .font(.system(size: 18, weight: .semibold))
                Text(L10n.text("Codex와 Claude 계정", "Codex and Claude accounts"))
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if state.isRefreshing {
                ProgressView().controlSize(.small)
            } else if let updated = state.lastUpdated {
                Text(Self.updatedFormatter.string(from: updated))
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
    }

    private var footer: some View {
        HStack(spacing: 8) {
            Button {
                state.refresh()
            } label: {
                Label(L10n.text("새로고침", "Refresh"), systemImage: "arrow.clockwise")
            }
            .disabled(state.isRefreshing)

            Button(action: onSettings) {
                Label(L10n.text("설정", "Settings"), systemImage: "gearshape")
            }

            Spacer()

            Button(L10n.text("종료", "Quit"), action: onQuit)
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private func openLogin(_ profile: AccountProfile) {
        do {
            try LoginCommandLauncher.open(for: profile)
        } catch {
            alertMessage = error.localizedDescription
        }
    }

    private static let updatedFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.dateFormat = "HH:mm"
        return formatter
    }()
}

private struct AccountUsageCard: View {
    let profile: AccountProfile
    let usage: AccountUsage?
    let isSelected: Bool
    let onLogin: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 8) {
                ServiceBadge(service: profile.service)
                Text(profile.displayName)
                    .font(.system(size: 13, weight: .semibold))
                if isSelected {
                    Text(L10n.text("메뉴바", "MENU BAR"))
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(Color.orange)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Color.orange.opacity(0.12), in: Capsule())
                }
                Spacer()
                if let plan = usage?.plan ?? nonEmpty(profile.expectedPlan) {
                    Text(plan.uppercased())
                        .font(.system(size: 9, weight: .medium, design: .rounded))
                        .foregroundStyle(.tertiary)
                }
            }

            if let usage, !usage.windows.isEmpty {
                LimitRow(kind: .fiveHour, window: usage.window(.fiveHour))
                LimitRow(kind: .sevenDay, window: usage.window(.sevenDay))
                if let message = usage.status.message {
                    Label(localizedStatus(message), systemImage: "clock.arrow.circlepath")
                        .font(.system(size: 9.5))
                        .foregroundStyle(.secondary)
                }
            } else {
                HStack {
                    Label(
                        L10n.text("로그인이 필요합니다", "Login required"),
                        systemImage: "person.crop.circle.badge.exclamationmark")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(L10n.text("연결", "Connect"), action: onLogin)
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor).opacity(0.78)))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.primary.opacity(isSelected ? 0.16 : 0.07), lineWidth: 1)
        }
    }

    private func localizedStatus(_ message: String) -> String {
        guard L10n.isKorean else { return message }
        if message.localizedCaseInsensitiveContains("refresh") { return "캐시된 사용량 · 갱신 실패" }
        if message.localizedCaseInsensitiveContains("login") { return "캐시된 사용량 · 로그인 필요" }
        return "캐시된 사용량"
    }

    private func nonEmpty(_ value: String) -> String? {
        value.isEmpty ? nil : value
    }
}

struct ServiceBadge: View {
    let service: ServiceKind

    var body: some View {
        Text(service.shortLabel)
            .font(.system(size: 10, weight: .heavy, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: 22, height: 22)
            .background(service == .codex ? Color.orange : Color(red: 0.86, green: 0.39, blue: 0.30))
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
}

private struct LimitRow: View {
    let kind: UsageWindowKind
    let window: UsageWindow?

    var body: some View {
        HStack(spacing: 9) {
            Text(label)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(width: 34, alignment: .leading)

            UsageProgressBar(remaining: window?.remainingPercent)

            Text(value)
                .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                .foregroundStyle(window == nil ? .tertiary : .secondary)
                .frame(width: 144, alignment: .trailing)
        }
    }

    private var label: String {
        switch kind {
        case .fiveHour: L10n.text("5시간", "5 hour")
        case .sevenDay: L10n.text("주간", "weekly")
        }
    }

    private var value: String {
        guard let window else { return "—" }
        let remaining = Int(window.remainingPercent.rounded())
        guard let reset = window.resetsAt else { return "\(remaining)%" }
        return "\(remaining)% · \(Self.resetFormatter.string(from: reset))"
    }

    private static let resetFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.dateFormat = "M/d HH:mm"
        return formatter
    }()
}

struct UsageProgressBar: View {
    let remaining: Double?

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.08))
                if let remaining {
                    Capsule()
                        .fill(color(for: remaining))
                        .frame(width: geometry.size.width * min(1, max(0, remaining / 100)))
                }
            }
        }
        .frame(height: 8)
    }

    private func color(for remaining: Double) -> Color {
        if remaining <= 10 { return .red }
        if remaining <= 25 { return Color(red: 1, green: 0.55, blue: 0) }
        return .orange
    }
}
