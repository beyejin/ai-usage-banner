import AIUsageKit
import AppKit
import ServiceManagement
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let state: AppState
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let popover = NSPopover()
    private var timer: Timer?
    private var settingsController: SettingsWindowController?
    private var floatingController: FloatingStripController?

    init(demo: Bool = false) {
        state = AppState(demo: demo)
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        configureStatusItem()
        configurePopover()
        floatingController = FloatingStripController(state: state)

        state.onSnapshotChanged = { [weak self] in self?.renderStatus() }
        state.onConfigurationChanged = { [weak self] in
            self?.renderStatus()
            self?.scheduleRefreshTimer()
        }

        renderStatus()
        scheduleRefreshTimer()
        state.refresh()

        if CommandLine.arguments.contains("--show-popover") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
                self?.showPopover()
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        timer?.invalidate()
    }

    private func configureStatusItem() {
        guard let button = statusItem.button else { return }
        button.target = self
        button.action = #selector(togglePopover)
        button.imagePosition = .imageOnly
        button.toolTip = "AI Usage Banner"
    }

    private func configurePopover() {
        popover.behavior = .transient
        popover.animates = true
        popover.contentSize = NSSize(width: 430, height: 610)
        popover.contentViewController = NSHostingController(rootView: DashboardView(
            state: state,
            onSettings: { [weak self] in self?.showSettings() },
            onQuit: { NSApp.terminate(nil) }))
    }

    private func scheduleRefreshTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(
            withTimeInterval: state.configuration.refreshIntervalSeconds,
            repeats: true) { [weak self] _ in
                Task { @MainActor in self?.state.refresh() }
            }
    }

    private func renderStatus() {
        let codex = state.selectedUsage(for: .codex)
        let claude = state.selectedUsage(for: .claude)
        let theme = BannerThemeRegistry.theme(for: state.configuration.theme)
        let presentation = theme.presentation(codex: codex, claude: claude)
        guard let button = statusItem.button else { return }
        button.title = presentation.title
        button.image = presentation.image
        button.imagePosition = presentation.image == nil ? .noImage : .imageOnly
        button.font = .monospacedDigitSystemFont(ofSize: 11.5, weight: .semibold)
        button.toolTip = tooltip(codex: codex, claude: claude)
        floatingController?.setVisible(presentation.showsFloatingStrip)
    }

    private func tooltip(codex: AccountUsage?, claude: AccountUsage?) -> String {
        let codexText = codex?.weeklyRemaining.map { "\(Int($0.rounded()))%" } ?? "—"
        let claudeText = claude?.weeklyRemaining.map { "\(Int($0.rounded()))%" } ?? "—"
        return "Codex \(codexText) · Claude \(claudeText)"
    }

    @objc private func togglePopover() {
        if popover.isShown {
            popover.performClose(nil)
        } else {
            showPopover()
        }
    }

    private func showPopover() {
        guard let button = statusItem.button else { return }
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
        state.refresh()
    }

    private func showSettings() {
        popover.performClose(nil)
        if settingsController == nil {
            let binding = Binding<Bool>(
                get: { [weak self] in self?.startsAtLogin ?? false },
                set: { [weak self] value in self?.setStartsAtLogin(value) })
            settingsController = SettingsWindowController(state: state, loginBinding: binding)
        }
        settingsController?.show()
    }

    private var startsAtLogin: Bool {
        SMAppService.mainApp.status == .enabled
    }

    private func setStartsAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            let alert = NSAlert(error: error)
            alert.runModal()
        }
    }
}
