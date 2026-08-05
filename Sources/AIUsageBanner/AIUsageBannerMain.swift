import AIUsageKit
import AppKit
import Foundation

@main
enum AIUsageBannerMain {
    @MainActor
    static func main() async {
        let arguments = CommandLine.arguments

        if let index = arguments.firstIndex(of: "--render-preview"),
           arguments.indices.contains(index + 1) {
            do {
                _ = NSApplication.shared
                let url = URL(fileURLWithPath: arguments[index + 1])
                try PreviewRenderer.render(to: url)
                print(url.path)
            } catch {
                fputs("preview failed: \(error)\n", stderr)
                Foundation.exit(1)
            }
            return
        }

        if let index = arguments.firstIndex(of: "--render-status"),
           arguments.indices.contains(index + 1) {
            do {
                _ = NSApplication.shared
                let url = URL(fileURLWithPath: arguments[index + 1])
                try PreviewRenderer.renderStatus(to: url)
                print(url.path)
            } catch {
                fputs("status preview failed: \(error)\n", stderr)
                Foundation.exit(1)
            }
            return
        }

        if let index = arguments.firstIndex(of: "--render-compact-status"),
           arguments.indices.contains(index + 1) {
            do {
                _ = NSApplication.shared
                let url = URL(fileURLWithPath: arguments[index + 1])
                try PreviewRenderer.renderCompactStatus(to: url)
                print(url.path)
            } catch {
                fputs("compact status preview failed: \(error)\n", stderr)
                Foundation.exit(1)
            }
            return
        }

        if arguments.contains("--dump") {
            do {
                let configuration = try ConfigurationFile.load()
                let values = await UsageCollector().collect(configuration.accounts)
                let encoder = JSONEncoder()
                encoder.dateEncodingStrategy = .iso8601
                encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                let data = try encoder.encode(values)
                print(String(decoding: data, as: UTF8.self))
            } catch {
                fputs("usage dump failed: \(error)\n", stderr)
                Foundation.exit(1)
            }
            return
        }

        let application = NSApplication.shared
        let delegate = AppDelegate(demo: arguments.contains("--demo"))
        application.delegate = delegate
        application.run()
        _ = delegate
    }
}
