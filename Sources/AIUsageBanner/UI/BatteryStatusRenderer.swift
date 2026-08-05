import AIUsageKit
import AppKit

enum BatteryStatusRenderer {
    static func render(
        accounts: [MenuBarAccount],
        ink: NSColor = .black,
        isTemplate: Bool = true
    ) -> NSImage {
        let labels = MenuBarAccountLabeler.labels(for: accounts)
        let items = zip(labels, accounts).map { label, account in
            Item(label: label, remaining: account.remainingPercent, ink: ink)
        }
        let contentWidth = items.reduce(CGFloat.zero) { $0 + $1.width }
            + CGFloat(max(0, items.count - 1)) * itemSpacing
        let size = NSSize(width: max(18, horizontalPadding * 2 + contentWidth), height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            ink.setFill()
            var x = horizontalPadding
            for (index, item) in items.enumerated() {
                drawLabel(item.label, at: NSPoint(x: x, y: 3), size: 11, ink: ink)
                x += item.labelWidth + labelSpacing
                drawBattery(remaining: item.remaining, at: NSPoint(x: x, y: 3))
                x += batteryWidth + valueSpacing
                drawLabel(item.value, at: NSPoint(x: x, y: 3), size: 10, ink: ink)
                x += item.valueWidth
                if index < items.count - 1 { x += itemSpacing }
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
        string.draw(at: point, withAttributes: attributes(size: size, ink: ink))
    }

    private static func attributes(size: CGFloat, ink: NSColor) -> [NSAttributedString.Key: Any] {
        [
            .font: NSFont.monospacedDigitSystemFont(ofSize: size, weight: .semibold),
            .foregroundColor: ink,
        ]
    }

    private static let horizontalPadding: CGFloat = 1
    private static let labelSpacing: CGFloat = 4
    private static let batteryWidth: CGFloat = 26
    private static let valueSpacing: CGFloat = 4
    private static let itemSpacing: CGFloat = 7

    private struct Item {
        let label: String
        let remaining: Double?
        let value: String
        let labelWidth: CGFloat
        let valueWidth: CGFloat

        init(label: String, remaining: Double?, ink: NSColor) {
            self.label = label
            self.remaining = remaining
            value = remaining.map { "\(Int($0.rounded()))" } ?? "--"
            labelWidth = ceil(label.size(withAttributes: attributes(size: 11, ink: ink)).width)
            valueWidth = ceil(value.size(withAttributes: attributes(size: 10, ink: ink)).width)
        }

        var width: CGFloat {
            labelWidth + labelSpacing + batteryWidth + valueSpacing + valueWidth
        }
    }
}
