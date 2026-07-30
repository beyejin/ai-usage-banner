import AIUsageKit
import AppKit
import SwiftUI

@MainActor
final class FloatingStripController {
    private let panel: NSPanel

    init(state: AppState) {
        let view = FloatingStripView(state: state)
        let hosting = NSHostingController(rootView: view)
        panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 330, height: 66),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false)
        panel.contentViewController = hosting
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    }

    func setVisible(_ visible: Bool) {
        if visible {
            positionIfNeeded()
            panel.orderFrontRegardless()
        } else {
            panel.orderOut(nil)
        }
    }

    private func positionIfNeeded() {
        guard !panel.isVisible,
              let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let visible = screen.visibleFrame
        panel.setFrameOrigin(NSPoint(
            x: visible.maxX - panel.frame.width - 18,
            y: visible.maxY - panel.frame.height - 18))
    }
}

private struct FloatingStripView: View {
    @ObservedObject var state: AppState

    var body: some View {
        HStack(spacing: 14) {
            strip(service: .codex)
            Divider().frame(height: 32)
            strip(service: .claude)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.white.opacity(0.2))
        }
    }

    private func strip(service: ServiceKind) -> some View {
        let usage = state.selectedUsage(for: service)
        let remaining = usage?.weeklyRemaining
        return VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                ServiceBadge(service: service)
                    .scaleEffect(0.8)
                    .frame(width: 18, height: 18)
                Text(usage?.displayName ?? service.displayName)
                    .font(.system(size: 10.5, weight: .semibold))
                    .lineLimit(1)
                Spacer(minLength: 3)
                Text(remaining.map { "\(Int($0.rounded()))%" } ?? "—")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
            }
            UsageProgressBar(remaining: remaining)
        }
        .frame(maxWidth: .infinity)
    }
}
