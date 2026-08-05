import AIUsageKit
import AppKit
import SwiftUI

@MainActor
enum PreviewRenderer {
    static func render(to url: URL) throws {
        let state = AppState(demo: true)
        state.configuration.theme = .compactBatteries
        state.configuration.menuBarAccountIDs = state.configuration.accounts.map(\.id)
        let root = DashboardView(
            state: state,
            startsAtLogin: .constant(false),
            onQuit: {})
            .environment(\.colorScheme, .light)
        let hosting = NSHostingView(rootView: root)
        hosting.frame = NSRect(x: 0, y: 0, width: 430, height: 610)

        let window = NSWindow(
            contentRect: hosting.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false)
        window.appearance = NSAppearance(named: .aqua)
        window.backgroundColor = .clear
        window.isOpaque = false
        window.contentView = hosting
        window.setFrameOrigin(NSPoint(x: -2_000, y: -2_000))
        window.orderFront(nil)
        hosting.layoutSubtreeIfNeeded()
        window.display()

        guard let bitmap = hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds) else {
            throw PreviewError.bitmapUnavailable
        }
        hosting.cacheDisplay(in: hosting.bounds, to: bitmap)
        guard let png = bitmap.representation(using: .png, properties: [:]) else {
            throw PreviewError.pngUnavailable
        }
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true)
        try png.write(to: url, options: .atomic)
        window.orderOut(nil)
    }

    static func renderStatus(to url: URL) throws {
        let profiles = AppConfiguration.defaults().accounts
        let accounts = ["codex-pro", "claude-one"].compactMap { id -> MenuBarAccount? in
            guard let profile = profiles.first(where: { $0.id == id }) else { return nil }
            return MenuBarAccount(
                profile: profile,
                usage: AppState.demoUsages.first { $0.id == id })
        }
        let source = BatteryStatusRenderer.render(
            accounts: accounts,
            ink: .white,
            isTemplate: false)
        let scale: CGFloat = 4
        let canvas = NSImage(size: NSSize(width: source.size.width * scale, height: source.size.height * scale))
        canvas.lockFocus()
        NSColor.black.setFill()
        NSBezierPath(rect: NSRect(origin: .zero, size: canvas.size)).fill()
        source.draw(
            in: NSRect(origin: .zero, size: canvas.size),
            from: .zero,
            operation: .sourceOver,
            fraction: 1)
        canvas.unlockFocus()
        guard let tiff = canvas.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let png = bitmap.representation(using: .png, properties: [:]) else {
            throw PreviewError.pngUnavailable
        }
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true)
        try png.write(to: url, options: .atomic)
    }

    static func renderCompactStatus(to url: URL) throws {
        let defaultProfiles = AppConfiguration.defaults().accounts
        let profileOrder = [
            "claude-one", "claude-two", "codex-pro", "codex-plus", "codex-go",
        ]
        let profiles = profileOrder.compactMap { id in
            defaultProfiles.first { $0.id == id }
        }
        let remainingByID: [String: Double] = [
            "claude-one": 81,
            "claude-two": 15,
            "codex-pro": 12,
            "codex-plus": 100,
            "codex-go": 76,
        ]
        let accounts = profiles.map { profile in
            let remaining = remainingByID[profile.id]
            return MenuBarAccount(
                profile: profile,
                usage: AccountUsage(
                    id: profile.id,
                    service: profile.service,
                    displayName: profile.displayName,
                    plan: profile.expectedPlan,
                    windows: remaining.map {
                        [UsageWindow(kind: .sevenDay, usedPercent: 100 - $0, resetsAt: nil)]
                    } ?? [],
                    observedAt: Date(),
                    status: .ready))
        }
        let source = CompactBatteryStatusRenderer.render(
            accounts: accounts,
            scale: 1.75,
            ink: .white)
        let scale: CGFloat = 2
        let padding = NSSize(width: 12, height: 8)
        let canvas = NSImage(size: NSSize(
            width: (source.size.width + padding.width * 2) * scale,
            height: (source.size.height + padding.height * 2) * scale))
        canvas.lockFocus()
        NSColor(calibratedWhite: 0.12, alpha: 1).setFill()
        NSBezierPath(rect: NSRect(origin: .zero, size: canvas.size)).fill()
        source.draw(
            in: NSRect(
                x: padding.width * scale,
                y: padding.height * scale,
                width: source.size.width * scale,
                height: source.size.height * scale),
            from: .zero,
            operation: .sourceOver,
            fraction: 1)
        canvas.unlockFocus()
        guard let tiff = canvas.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let png = bitmap.representation(using: .png, properties: [:]) else {
            throw PreviewError.pngUnavailable
        }
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true)
        try png.write(to: url, options: .atomic)
    }
}

private enum PreviewError: Error {
    case bitmapUnavailable
    case pngUnavailable
}
