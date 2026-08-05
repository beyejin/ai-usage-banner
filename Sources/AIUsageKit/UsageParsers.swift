import Foundation

public enum UsageParsingError: Error, Equatable {
    case invalidJSON
    case missingUsage
}

public enum CodexUsageResponseParser {
    public static func parse(_ data: Data) throws -> ParsedUsage {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw UsageParsingError.invalidJSON
        }
        let rateLimit = root["rate_limit"] as? [String: Any]
        let candidates = [rateLimit?["primary_window"], rateLimit?["secondary_window"]]
            .compactMap { $0 as? [String: Any] }

        var windows: [UsageWindow] = []
        for candidate in candidates {
            guard let used = number(candidate["used_percent"]) else { continue }
            let duration = number(candidate["limit_window_seconds"]) ?? 0
            let kind: UsageWindowKind = duration > 0 && duration <= 6 * 60 * 60
                ? .fiveHour
                : .sevenDay
            windows.removeAll { $0.kind == kind }
            windows.append(UsageWindow(
                kind: kind,
                usedPercent: used,
                resetsAt: date(candidate["reset_at"])))
        }
        guard !windows.isEmpty else { throw UsageParsingError.missingUsage }
        return ParsedUsage(plan: root["plan_type"] as? String, windows: windows)
    }
}

public enum ClaudeUsageResponseParser {
    public static func parse(_ data: Data) throws -> ParsedUsage {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw UsageParsingError.invalidJSON
        }
        let fields: [(String, UsageWindowKind)] = [
            ("five_hour", .fiveHour),
            ("seven_day", .sevenDay),
        ]
        let windows = fields.compactMap { key, kind -> UsageWindow? in
            guard let value = root[key] as? [String: Any],
                  let used = number(value["utilization"]) else {
                return nil
            }
            return UsageWindow(
                kind: kind,
                usedPercent: used,
                resetsAt: date(value["resets_at"]))
        }
        guard !windows.isEmpty else { throw UsageParsingError.missingUsage }
        return ParsedUsage(plan: "pro", windows: windows)
    }
}

struct ClaudePlanUsageSample: Equatable, Sendable {
    let usage: ParsedUsage
    let observedAt: Date
}

enum ClaudePlanUsageHistoryParser {
    static func parse(_ data: Data, organizationID: String) -> ClaudePlanUsageSample? {
        guard !organizationID.isEmpty,
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let samples = root["samples"] as? [[String: Any]],
              let sample = samples.reversed().first(where: {
                  $0["org"] as? String == organizationID
              }),
              let values = sample["u"] as? [String: Any],
              let timestamp = number(sample["t"]) else {
            return nil
        }

        let fields: [(String, UsageWindowKind)] = [
            ("fh", .fiveHour),
            ("sd", .sevenDay),
        ]
        let windows = fields.compactMap { key, kind -> UsageWindow? in
            guard let used = number(values[key]) else { return nil }
            return UsageWindow(kind: kind, usedPercent: used, resetsAt: nil)
        }
        guard !windows.isEmpty else { return nil }

        return ClaudePlanUsageSample(
            usage: ParsedUsage(plan: nil, windows: windows),
            observedAt: Date(timeIntervalSince1970: timestamp / 1_000))
    }
}

enum CodexSessionLogParser {
    static func parseLatest(in text: String) -> ParsedUsage? {
        for line in text.split(separator: "\n").reversed() where line.contains("rate_limits") {
            guard let data = String(line).data(using: .utf8),
                  let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let payload = root["payload"] as? [String: Any],
                  let limits = payload["rate_limits"] as? [String: Any] else {
                continue
            }
            let candidates = ["primary", "secondary", "individual_limit"]
                .compactMap { limits[$0] as? [String: Any] }
            var windows: [UsageWindow] = []
            for candidate in candidates {
                guard let used = number(candidate["used_percent"]),
                      let minutes = number(candidate["window_minutes"]) else {
                    continue
                }
                let kind: UsageWindowKind = minutes <= 6 * 60 ? .fiveHour : .sevenDay
                if windows.contains(where: { $0.kind == kind }) { continue }
                windows.append(UsageWindow(
                    kind: kind,
                    usedPercent: used,
                    resetsAt: date(candidate["resets_at"])))
            }
            if !windows.isEmpty {
                return ParsedUsage(plan: limits["plan_type"] as? String, windows: windows)
            }
        }
        return nil
    }
}

func number(_ value: Any?) -> Double? {
    switch value {
    case let number as NSNumber: number.doubleValue
    case let string as String: Double(string)
    default: nil
    }
}

func date(_ value: Any?) -> Date? {
    if let seconds = number(value) {
        return Date(timeIntervalSince1970: seconds)
    }
    guard let value = value as? String else { return nil }
    let fractional = ISO8601DateFormatter()
    fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    return fractional.date(from: value) ?? ISO8601DateFormatter().date(from: value)
}
