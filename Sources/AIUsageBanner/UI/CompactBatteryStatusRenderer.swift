import AIUsageKit
import AppKit

enum CompactBatteryStatusRenderer {
    static func render(
        accounts: [MenuBarAccount],
        scale: CGFloat = 1,
        ink: NSColor = .labelColor
    ) -> NSImage {
        let metrics = Metrics(scale: min(2, max(1.05, scale)))
        let groups = grouped(accounts)
        let width = max(18 * metrics.scale, groups.enumerated().reduce(CGFloat.zero) { total, entry in
            let (index, group) = entry
            let batteries = CGFloat(group.accounts.count) * metrics.batteryWidth
            let gaps = CGFloat(max(0, group.accounts.count - 1)) * metrics.itemSpacing
            return total
                + (index == 0 ? 0 : metrics.groupSpacing)
                + metrics.groupLabelWidth
                + batteries
                + gaps
        })

        let image = NSImage(
            size: NSSize(width: width, height: metrics.height),
            flipped: false
        ) { _ in
            var x: CGFloat = 0
            for (groupIndex, group) in groups.enumerated() {
                if groupIndex > 0 { x += metrics.groupSpacing }
                drawGroupLabel(group.service.shortLabel, at: x, ink: ink, metrics: metrics)
                x += metrics.groupLabelWidth

                for (index, account) in group.accounts.enumerated() {
                    drawBattery(
                        remaining: account.remainingPercent,
                        at: x,
                        ink: ink,
                        metrics: metrics)
                    x += metrics.batteryWidth
                    if index < group.accounts.count - 1 { x += metrics.itemSpacing }
                }
            }
            return true
        }
        image.isTemplate = false
        return image
    }

    private static func grouped(_ accounts: [MenuBarAccount]) -> [Group] {
        var groups: [Group] = []
        for account in accounts {
            if groups.last?.service == account.profile.service {
                groups[groups.count - 1].accounts.append(account)
            } else {
                groups.append(Group(service: account.profile.service, accounts: [account]))
            }
        }
        return groups
    }

    private static func drawGroupLabel(
        _ label: String,
        at x: CGFloat,
        ink: NSColor,
        metrics: Metrics
    ) {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 8 * metrics.scale, weight: .medium),
            .foregroundColor: ink.withAlphaComponent(0.58),
        ]
        let measured = label.size(withAttributes: attributes)
        label.draw(
            at: NSPoint(
                x: x,
                y: (metrics.height - measured.height) / 2 + 0.5),
            withAttributes: attributes)
    }

    private static func drawBattery(
        remaining: Double?,
        at x: CGFloat,
        ink: NSColor,
        metrics: Metrics
    ) {
        let scale = metrics.scale
        let body = NSRect(
            x: x,
            y: (metrics.height - metrics.bodyHeight) / 2,
            width: 19 * scale,
            height: metrics.bodyHeight)
        let outline = NSBezierPath(
            roundedRect: body,
            xRadius: 1.8 * scale,
            yRadius: 1.8 * scale)
        ink.withAlphaComponent(0.14).setFill()
        outline.fill()
        ink.withAlphaComponent(0.48).setStroke()
        outline.lineWidth = 0.8 * scale
        outline.stroke()

        let terminal = NSBezierPath(roundedRect: NSRect(
            x: body.maxX + 0.8 * scale,
            y: body.midY - 2 * scale,
            width: 1.8 * scale,
            height: 4 * scale), xRadius: 0.8 * scale, yRadius: 0.8 * scale)
        ink.withAlphaComponent(0.48).setFill()
        terminal.fill()

        if let remaining {
            let ratio = min(1, max(0, remaining / 100))
            let inner = body.insetBy(dx: 1.3 * scale, dy: 1.3 * scale)
            let fill = NSRect(
                x: inner.minX,
                y: inner.minY,
                width: inner.width * ratio,
                height: inner.height)
            if fill.width > 0.4 * scale {
                tone(for: remaining).withAlphaComponent(0.28).setFill()
                NSBezierPath(
                    roundedRect: fill,
                    xRadius: 0.9 * scale,
                    yRadius: 0.9 * scale).fill()
            }
        }

        let value = remaining.map { "\(Int($0.rounded()))" } ?? "--"
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 7.2 * scale, weight: .bold),
            .foregroundColor: remaining.map(tone(for:)) ?? ink.withAlphaComponent(0.48),
        ]
        let measured = value.size(withAttributes: attributes)
        value.draw(
            at: NSPoint(
                x: body.midX - measured.width / 2,
                y: body.midY - measured.height / 2 + 0.4 * scale),
            withAttributes: attributes)
    }

    private static func tone(for remaining: Double) -> NSColor {
        switch remaining {
        case 50...: .systemGreen
        case 20...: .systemOrange
        default: .systemRed
        }
    }

    private struct Group {
        let service: ServiceKind
        var accounts: [MenuBarAccount]
    }

    private struct Metrics {
        let scale: CGFloat

        var height: CGFloat { min(22, 18 * scale) }
        var bodyHeight: CGFloat { 10 * scale }
        var groupLabelWidth: CGFloat { 10 * scale }
        var batteryWidth: CGFloat { 22 * scale }
        var itemSpacing: CGFloat { 4 * scale }
        var groupSpacing: CGFloat { 12 * scale }
    }
}
