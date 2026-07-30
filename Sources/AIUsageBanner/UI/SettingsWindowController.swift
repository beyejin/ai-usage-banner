import AIUsageKit
import AppKit
import ServiceManagement
import SwiftUI

@MainActor
final class SettingsWindowController: NSWindowController, NSWindowDelegate {
    init(state: AppState, loginBinding: Binding<Bool>) {
        let root = SettingsView(
            state: state,
            startsAtLogin: loginBinding,
            onLogin: { profile in
                do {
                    try LoginCommandLauncher.open(for: profile)
                } catch {
                    let alert = NSAlert(error: error)
                    alert.runModal()
                }
            })
        let hosting = NSHostingController(rootView: root)
        let window = NSWindow(contentViewController: hosting)
        window.title = "AI Usage Banner"
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.setContentSize(NSSize(width: 520, height: 650))
        window.isReleasedWhenClosed = false
        window.center()
        super.init(window: window)
        window.delegate = self
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show() {
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
