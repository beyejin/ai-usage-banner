@testable import AIUsageKit
import Foundation
import Testing

@Suite("Usage response parsers")
struct UsageParserTests {
    @Test func codexResponseMapsWindowsByDuration() throws {
        let data = Data(#"""
        {
          "plan_type": "pro",
          "rate_limit": {
            "primary_window": {
              "used_percent": 28,
              "limit_window_seconds": 18000,
              "reset_at": 1785500000
            },
            "secondary_window": {
              "used_percent": 61,
              "limit_window_seconds": 604800,
              "reset_at": 1785900000
            }
          }
        }
        """#.utf8)

        let parsed = try CodexUsageResponseParser.parse(data)

        #expect(parsed.plan == "pro")
        #expect(parsed.windows.first { $0.kind == .fiveHour }?.remainingPercent == 72)
        #expect(parsed.windows.first { $0.kind == .sevenDay }?.remainingPercent == 39)
    }

    @Test func claudeResponseMapsUsageAndISOReset() throws {
        let data = Data(#"""
        {
          "five_hour": {
            "utilization": 12.5,
            "resets_at": "2026-07-31T03:00:00.000Z"
          },
          "seven_day": {
            "utilization": 43,
            "resets_at": "2026-08-05T04:09:00Z"
          }
        }
        """#.utf8)

        let parsed = try ClaudeUsageResponseParser.parse(data)

        #expect(parsed.plan == "pro")
        #expect(parsed.windows.first { $0.kind == .fiveHour }?.remainingPercent == 87.5)
        #expect(parsed.windows.first { $0.kind == .sevenDay }?.remainingPercent == 57)
        #expect(parsed.windows.first { $0.kind == .sevenDay }?.resetsAt != nil)
    }

    @Test func codexSessionFallbackUsesLatestRateLimitLine() {
        let text = #"""
        {"payload":{"rate_limits":{"plan_type":"plus","primary":{"used_percent":5,"window_minutes":300}}}}
        {"payload":{"rate_limits":{"plan_type":"plus","primary":{"used_percent":20,"window_minutes":300},"secondary":{"used_percent":33,"window_minutes":10080}}}}
        """#

        let parsed = CodexSessionLogParser.parseLatest(in: text)

        #expect(parsed?.plan == "plus")
        #expect(parsed?.windows.first { $0.kind == .fiveHour }?.remainingPercent == 80)
        #expect(parsed?.windows.first { $0.kind == .sevenDay }?.remainingPercent == 67)
    }

    @Test func missingUsageIsRejected() {
        do {
            _ = try ClaudeUsageResponseParser.parse(Data("{}".utf8))
            Issue.record("Expected missingUsage")
        } catch {
            #expect(error as? UsageParsingError == .missingUsage)
        }
    }

    @Test func claudePlanHistoryUsesLatestMatchingOrganization() throws {
        let data = Data(#"""
        {
          "samples": [
            {"org":"org-one","t":1000,"u":{"fh":12,"sd":34}},
            {"org":"org-two","t":2000,"u":{"fh":99,"sd":99}},
            {"org":"org-one","t":3000,"u":{"fh":56,"sd":78}}
          ]
        }
        """#.utf8)

        let sample = try #require(ClaudePlanUsageHistoryParser.parse(
            data,
            organizationID: "org-one"))

        #expect(sample.usage.windows.first { $0.kind == .fiveHour }?.usedPercent == 56)
        #expect(sample.usage.windows.first { $0.kind == .sevenDay }?.usedPercent == 78)
        #expect(sample.observedAt == Date(timeIntervalSince1970: 3))
    }

    @Test func claudePlanHistoryRejectsUnknownOrganization() {
        let data = Data(#"{"samples":[{"org":"org-one","t":1000,"u":{"fh":12}}]}"#.utf8)

        let sample = ClaudePlanUsageHistoryParser.parse(data, organizationID: "org-missing")

        #expect(sample == nil)
    }
}
