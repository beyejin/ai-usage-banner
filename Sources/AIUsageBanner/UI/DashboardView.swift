import AIUsageKit
import SwiftUI
import UniformTypeIdentifiers

struct DashboardView: View {
    @ObservedObject var state: AppState
    @Binding var startsAtLogin: Bool
    let onQuit: () -> Void

    @State private var alertMessage: String?
    @State private var showsSettings = false
    @State private var draggedAccountID: String?
    @State private var dropTargetAccountID: String?

    var body: some View {
        Group {
            if showsSettings {
                SettingsView(
                    state: state,
                    startsAtLogin: $startsAtLogin,
                    onLogin: openLogin,
                    onBack: { showsSettings = false })
            } else {
                dashboard
            }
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

    private var dashboard: some View {
        VStack(spacing: 0) {
            header
            Divider().opacity(0.45)
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(state.configuration.accounts.filter(\.isEnabled)) { profile in
                        AccountUsageCard(
                            profile: profile,
                            usage: state.usage(id: profile.id),
                            isMenuBarVisible: state.configuration.menuBarAccountIDs.contains(profile.id),
                            canHideFromMenuBar: state.configuration.menuBarAccountIDs.count > 1,
                            canDeleteAccount: state.configuration.accounts.filter(\.isEnabled).count > 1,
                            isDropTarget: dropTargetAccountID == profile.id,
                            onDragStarted: {
                                draggedAccountID = profile.id
                                return NSItemProvider(object: profile.id as NSString)
                            },
                            onMenuBarVisibilityChanged: {
                                state.setMenuBarVisibility(id: profile.id, visible: $0)
                            },
                            onRename: { state.renameAccount(id: profile.id, to: $0) },
                            onDelete: { state.removeAccount(id: profile.id) },
                            onLogin: { openLogin(profile) })
                            .onDrop(
                                of: [UTType.text],
                                delegate: AccountCardDropDelegate(
                                    targetID: profile.id,
                                    draggedID: $draggedAccountID,
                                    dropTargetID: $dropTargetAccountID,
                                    onMove: state.moveAccount))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }
            Divider().opacity(0.45)
            footer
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

            Menu {
                Button {
                    state.addAccount(service: .codex)
                } label: {
                    Label(L10n.text("Codex 계정", "Codex account"), systemImage: "plus")
                }
                Button {
                    state.addAccount(service: .claude)
                } label: {
                    Label(L10n.text("Claude 계정", "Claude account"), systemImage: "plus")
                }
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 15))
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help(L10n.text("계정 추가", "Add account"))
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

            Button {
                showsSettings = true
            } label: {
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
    let isMenuBarVisible: Bool
    let canHideFromMenuBar: Bool
    let canDeleteAccount: Bool
    let isDropTarget: Bool
    let onDragStarted: () -> NSItemProvider
    let onMenuBarVisibilityChanged: (Bool) -> Void
    let onRename: (String) -> Void
    let onDelete: () -> Void
    let onLogin: () -> Void

    @State private var isRenaming = false
    @State private var nameDraft = ""
    @State private var isConfirmingDelete = false

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 8) {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.tertiary)
                    .frame(width: 12, height: 22)
                    .contentShape(Rectangle())
                    .onDrag(onDragStarted)
                    .help(L10n.text("드래그하여 순서 변경", "Drag to reorder"))
                ServiceBadge(service: profile.service)
                Text(profile.displayName)
                    .font(.system(size: 13, weight: .semibold))
                Spacer()
                menuBarControl
                if let plan = usage?.plan ?? nonEmpty(profile.expectedPlan) {
                    Text(plan.uppercased())
                        .font(.system(size: 9, weight: .medium, design: .rounded))
                        .foregroundStyle(.tertiary)
                }
                Menu {
                    Button {
                        nameDraft = profile.displayName
                        isRenaming = true
                    } label: {
                        Label(L10n.text("이름 변경", "Rename"), systemImage: "pencil")
                    }
                    Divider()
                    Button(role: .destructive) {
                        isConfirmingDelete = true
                    } label: {
                        Label(L10n.text("계정 제거", "Remove account"), systemImage: "trash")
                    }
                    .disabled(!canDeleteAccount)
                } label: {
                    Image(systemName: "ellipsis")
                        .frame(width: 16, height: 16)
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .help(L10n.text("계정 관리", "Manage account"))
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
                .strokeBorder(
                    isDropTarget ? Color.accentColor : Color.primary.opacity(isMenuBarVisible ? 0.16 : 0.07),
                    lineWidth: isDropTarget ? 2 : 1)
        }
        .scaleEffect(isDropTarget ? 1.01 : 1)
        .animation(.easeOut(duration: 0.12), value: isDropTarget)
        .alert(L10n.text("이름 변경", "Rename account"), isPresented: $isRenaming) {
            TextField(L10n.text("표시 이름", "Display name"), text: $nameDraft)
            Button(L10n.text("취소", "Cancel"), role: .cancel) {}
            Button(L10n.text("저장", "Save")) {
                onRename(nameDraft)
            }
            .disabled(nameDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        } message: {
            Text(L10n.text("이 화면과 메뉴바에 표시할 이름을 입력하세요.", "Enter the name shown here and in the menu bar."))
        }
        .confirmationDialog(
            L10n.text("\(profile.displayName) 계정을 제거할까요?", "Remove \(profile.displayName)?"),
            isPresented: $isConfirmingDelete,
            titleVisibility: .visible) {
            Button(L10n.text("계정 제거", "Remove account"), role: .destructive, action: onDelete)
            Button(L10n.text("취소", "Cancel"), role: .cancel) {}
        } message: {
            Text(L10n.text("앱 목록에서만 제거하며 로그인 파일은 삭제하지 않습니다.", "This only removes the profile from the app. Login files are kept."))
        }
    }

    @ViewBuilder
    private var menuBarControl: some View {
        Toggle(
            L10n.text("메뉴바", "Menu bar"),
            isOn: Binding(
                get: { isMenuBarVisible },
                set: onMenuBarVisibilityChanged))
            .toggleStyle(MenuBarToggleStyle())
            .font(.system(size: 9, weight: .medium))
            .disabled(isMenuBarVisible && !canHideFromMenuBar)
            .help(L10n.text("메뉴바 표시 여부", "Show in menu bar"))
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

private struct AccountCardDropDelegate: DropDelegate {
    let targetID: String
    @Binding var draggedID: String?
    @Binding var dropTargetID: String?
    let onMove: (String, String) -> Void

    func validateDrop(info: DropInfo) -> Bool {
        draggedID != nil
    }

    func dropEntered(info: DropInfo) {
        guard let draggedID, draggedID != targetID else { return }
        dropTargetID = targetID
        onMove(draggedID, targetID)
    }

    func dropExited(info: DropInfo) {
        if dropTargetID == targetID {
            dropTargetID = nil
        }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }

    func performDrop(info: DropInfo) -> Bool {
        draggedID = nil
        dropTargetID = nil
        return true
    }
}

private struct MenuBarToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(spacing: 5) {
                configuration.label
                ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                    Capsule()
                        .fill(configuration.isOn ? Color.orange : Color.primary.opacity(0.12))
                    Circle()
                        .fill(.white)
                        .padding(2)
                        .shadow(color: .black.opacity(0.16), radius: 1, y: 0.5)
                }
                .frame(width: 28, height: 16)
            }
        }
        .buttonStyle(.plain)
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
