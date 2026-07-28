import CodexMonitorCore
import Foundation
import Testing

@Test func pricingSeparatesCachedInput() {
    let usage = TokenUsage(input: 2_000_000, cachedInput: 1_000_000, output: 500_000)
    let pricing = Pricing(inputPerMillion: 2, cachedInputPerMillion: 0.5, outputPerMillion: 10)
    #expect(pricing.estimate(usage) == 7.5)
}

@Test func tokenDeltaHandlesCounterReset() {
    let previous = TokenUsage(input: 100, cachedInput: 20, output: 40)
    let current = TokenUsage(input: 25, cachedInput: 5, output: 10)
    #expect(current.delta(from: previous) == current)
}

@Test func readerParsesUsageRateAndModel() throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let sessions = root.appendingPathComponent("sessions/2026/07/20")
    try FileManager.default.createDirectory(at: sessions, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }

    let lines = [
        #"{"timestamp":"2026-07-20T01:00:00.123Z","type":"turn_context","payload":{"type":"turn_context","model":"gpt-test"}}"#,
        #"{"timestamp":"2026-07-20T01:01:00.456Z","type":"event_msg","payload":{"type":"token_count","info":{"total_token_usage":{"input_tokens":100,"cached_input_tokens":20,"output_tokens":10,"reasoning_output_tokens":2}},"rate_limits":{"primary":{"used_percent":40,"window_minutes":10080,"resets_at":1784600000},"plan_type":"plus","credits":{"has_credits":false,"balance":"0"}}}}"#,
        #"{"timestamp":"2026-07-20T01:02:00Z","type":"event_msg","payload":{"type":"token_count","info":{"total_token_usage":{"input_tokens":160,"cached_input_tokens":30,"output_tokens":20,"reasoning_output_tokens":3}},"rate_limits":{"primary":{"used_percent":41,"window_minutes":10080,"resets_at":1784600000},"plan_type":"plus","credits":{"has_credits":false,"balance":"0"}}}}"#
    ]
    try (lines.joined(separator: "\n") + "\n").write(
        to: sessions.appendingPathComponent("fixture.jsonl"),
        atomically: true,
        encoding: .utf8
    )

    let now = try #require(ISO8601DateFormatter().date(from: "2026-07-20T10:00:00Z"))
    let snapshot = CodexLogReader.loadSnapshot(codexHome: root, now: now)

    #expect(snapshot.today == TokenUsage(input: 160, cachedInput: 30, output: 20, reasoningOutput: 3))
    #expect(snapshot.primaryRate?.usedPercent == 41)
    #expect(snapshot.planType == "plus")
    #expect(snapshot.mostUsedModel == "gpt-test")
}
