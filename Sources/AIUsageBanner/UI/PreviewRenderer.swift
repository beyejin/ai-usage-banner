import AppKit
import SwiftUI

@MainActor
enum PreviewRenderer {
    static func render(to url: URL) throws {
        let state = AppState(demo: true)
        let root = DashboardView(state: state, onSettings: {}, onQuit: {})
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
        let codex = AppState.demoUsages.first { $0.id == "codex-pro" }
        let claude = AppState.demoUsages.first { $0.id == "claude-one" }
        let source = BatteryStatusRenderer.render(
            codex: codex,
            claude: claude,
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
}

private enum PreviewError: Error {
    case bitmapUnavailable
    case pngUnavailable
}
