import AIUsageKit
import AppKit

enum BatteryStatusRenderer {
    static func render(
        codex: AccountUsage?,
        claude: AccountUsage?,
        ink: NSColor = .black,
        isTemplate: Bool = true
    ) -> NSImage {
        let items = [
            (ServiceKind.codex.shortLabel, codex?.weeklyRemaining),
            (ServiceKind.claude.shortLabel, claude?.weeklyRemaining),
        ]
        let size = NSSize(width: 126, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            ink.setFill()
            var x: CGFloat = 1
            for (index, item) in items.enumerated() {
                drawLabel(item.0, at: NSPoint(x: x, y: 3), size: 11, ink: ink)
                x += 12
                drawBattery(remaining: item.1, at: NSPoint(x: x, y: 3))
                x += 30
                let value = item.1.map { "\(Int($0.rounded()))" } ?? "--"
                drawLabel(value, at: NSPoint(x: x, y: 3), size: 10, ink: ink)
                x += value == "--" ? 17 : 20
                if index == 0 { x += 4 }
            }
            return rect.width > 0
        }
        image.isTemplate = isTemplate
        return image
    }

    private static func drawBattery(remaining: Double?, at origin: NSPoint) {
        let body = NSRect(x: origin.x, y: origin.y + 1, width: 23, height: 11)
        let path = NSBezierPath(roundedRect: body, xRadius: 2.5, yRadius: 2.5)
        path.lineWidth = 1.2
        path.stroke()
        NSBezierPath(roundedRect: NSRect(x: body.maxX + 1, y: body.midY - 2, width: 2, height: 4), xRadius: 1, yRadius: 1).fill()

        guard let remaining else { return }
        let ratio = min(1, max(0, remaining / 100))
        let inner = body.insetBy(dx: 2, dy: 2)
        let fill = NSRect(x: inner.minX, y: inner.minY, width: inner.width * ratio, height: inner.height)
        if fill.width > 0.5 {
            NSBezierPath(roundedRect: fill, xRadius: 1.2, yRadius: 1.2).fill()
        }
    }

    private static func drawLabel(_ string: String, at point: NSPoint, size: CGFloat, ink: NSColor) {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: size, weight: .semibold),
            .foregroundColor: ink,
        ]
        string.draw(at: point, withAttributes: attributes)
    }
}
