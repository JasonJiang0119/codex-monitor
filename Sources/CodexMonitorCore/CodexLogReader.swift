import Foundation

public enum CodexLogReader {
    private struct Event: Decodable {
        let timestamp: String?
        let payload: Payload?
    }

    private struct Payload: Decodable {
        let type: String?
        let model: String?
        let info: TokenInfo?
        let rateLimits: RateLimits?

        enum CodingKeys: String, CodingKey {
            case type, model, info
            case rateLimits = "rate_limits"
        }
    }

    private struct TokenInfo: Decodable {
        let total: UsageDTO?

        enum CodingKeys: String, CodingKey {
            case total = "total_token_usage"
        }
    }

    private struct UsageDTO: Decodable {
        let input: Int64?
        let cachedInput: Int64?
        let output: Int64?
        let reasoningOutput: Int64?

        enum CodingKeys: String, CodingKey {
            case input = "input_tokens"
            case cachedInput = "cached_input_tokens"
            case output = "output_tokens"
            case reasoningOutput = "reasoning_output_tokens"
        }

        var usage: TokenUsage {
            .init(
                input: input ?? 0,
                cachedInput: cachedInput ?? 0,
                output: output ?? 0,
                reasoningOutput: reasoningOutput ?? 0
            )
        }
    }

    private struct RateLimits: Decodable {
        let primary: WindowDTO?
        let secondary: WindowDTO?
        let credits: CreditsDTO?
        let planType: String?

        enum CodingKeys: String, CodingKey {
            case primary, secondary, credits
            case planType = "plan_type"
        }
    }

    private struct WindowDTO: Decodable {
        let usedPercent: Double?
        let windowMinutes: Int?
        let resetsAt: TimeInterval?

        enum CodingKeys: String, CodingKey {
            case usedPercent = "used_percent"
            case windowMinutes = "window_minutes"
            case resetsAt = "resets_at"
        }

        var window: RateWindow? {
            guard let usedPercent, let windowMinutes else { return nil }
            return .init(
                usedPercent: usedPercent,
                windowMinutes: windowMinutes,
                resetsAt: resetsAt.map(Date.init(timeIntervalSince1970:))
            )
        }
    }

    private struct CreditsDTO: Decodable {
        let hasCredits: Bool?
        let balance: String?

        enum CodingKeys: String, CodingKey {
            case hasCredits = "has_credits"
            case balance
        }
    }

    public static func loadSnapshot(codexHome: URL, now: Date = .now) -> MonitorSnapshot {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        let oldestDay = calendar.date(byAdding: .day, value: -29, to: today) ?? today
        let fileThreshold = calendar.date(byAdding: .day, value: -31, to: today) ?? oldestDay
        let decoder = JSONDecoder()
        let isoWithFractions = ISO8601DateFormatter()
        isoWithFractions.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let iso = ISO8601DateFormatter()

        var byDay: [Date: TokenUsage] = [:]
        var byModel: [String: TokenUsage] = [:]
        var latestRateTimestamp = Date.distantPast
        var latestRates: RateLimits?
        var scanned = 0

        for file in sessionFiles(codexHome: codexHome, modifiedAfter: fileThreshold) {
            scanned += 1
            var previous = TokenUsage()
            var currentModel = "unknown"

            forEachLine(in: file) { line in
                guard line.range(of: Data("\"token_count\"".utf8)) != nil
                        || line.range(of: Data("\"turn_context\"".utf8)) != nil else { return }
                guard let event = try? decoder.decode(Event.self, from: line), let payload = event.payload else { return }

                if let model = payload.model, !model.isEmpty {
                    currentModel = model
                }

                guard payload.type == "token_count", let total = payload.info?.total?.usage else { return }
                let delta = total.delta(from: previous)
                previous = total

                let eventDate = event.timestamp.flatMap {
                    isoWithFractions.date(from: $0) ?? iso.date(from: $0)
                } ?? fileModificationDate(file) ?? now
                let day = calendar.startOfDay(for: eventDate)
                if day >= oldestDay && day <= today {
                    byDay[day] = (byDay[day] ?? .init()) + delta
                    byModel[currentModel] = (byModel[currentModel] ?? .init()) + delta
                }

                if let rates = payload.rateLimits, eventDate >= latestRateTimestamp {
                    latestRateTimestamp = eventDate
                    latestRates = rates
                }
            }
        }

        let account = readAccount(codexHome: codexHome)
        let recent = (0..<7).compactMap { offset -> DailyUsage? in
            guard let date = calendar.date(byAdding: .day, value: offset - 6, to: today) else { return nil }
            return .init(date: date, usage: byDay[date] ?? .init())
        }
        let total30 = byDay.values.reduce(TokenUsage(), +)
        let mostUsed = byModel.max { $0.value.total < $1.value.total }?.key

        return MonitorSnapshot(
            email: account.email,
            planType: latestRates?.planType ?? account.plan,
            primaryRate: latestRates?.primary?.window,
            secondaryRate: latestRates?.secondary?.window,
            creditBalance: latestRates?.credits?.balance,
            hasCredits: latestRates?.credits?.hasCredits ?? false,
            today: byDay[today] ?? .init(),
            last30Days: total30,
            recentDays: recent,
            mostUsedModel: mostUsed == "unknown" ? nil : mostUsed,
            modelUsage: byModel,
            scannedFiles: scanned,
            refreshedAt: now
        )
    }

    private static func sessionFiles(codexHome: URL, modifiedAfter threshold: Date) -> [URL] {
        let fm = FileManager.default
        let roots = [codexHome.appendingPathComponent("sessions"), codexHome.appendingPathComponent("archived_sessions")]
        var files: [URL] = []
        let keys: [URLResourceKey] = [.isRegularFileKey, .contentModificationDateKey]

        for root in roots where fm.fileExists(atPath: root.path) {
            guard let enumerator = fm.enumerator(at: root, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles]) else { continue }
            for case let file as URL in enumerator where file.pathExtension == "jsonl" {
                let values = try? file.resourceValues(forKeys: Set(keys))
                guard values?.isRegularFile == true else { continue }
                if (values?.contentModificationDate ?? .distantPast) >= threshold {
                    files.append(file)
                }
            }
        }
        return files
    }

    private static func fileModificationDate(_ url: URL) -> Date? {
        try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
    }

    private static func forEachLine(in url: URL, _ body: (Data) -> Void) {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return }
        defer { try? handle.close() }

        let newline = UInt8(ascii: "\n")
        var buffer = Data()
        while true {
            let chunk = try? handle.read(upToCount: 256 * 1024)
            guard let chunk, !chunk.isEmpty else { break }
            buffer.append(chunk)

            while let index = buffer.firstIndex(of: newline) {
                let line = Data(buffer[..<index])
                body(line)
                buffer.removeSubrange(...index)
            }
        }
        if !buffer.isEmpty { body(buffer) }
    }

    private static func readAccount(codexHome: URL) -> (email: String?, plan: String?) {
        let authURL = codexHome.appendingPathComponent("auth.json")
        guard let data = try? Data(contentsOf: authURL),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let tokens = root["tokens"] as? [String: Any],
              let token = tokens["id_token"] as? String else { return (nil, nil) }

        let parts = token.split(separator: ".")
        guard parts.count > 1 else { return (nil, nil) }
        var payload = String(parts[1]).replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        payload += String(repeating: "=", count: (4 - payload.count % 4) % 4)
        guard let payloadData = Data(base64Encoded: payload),
              let claims = try? JSONSerialization.jsonObject(with: payloadData) as? [String: Any] else { return (nil, nil) }

        let auth = claims["https://api.openai.com/auth"] as? [String: Any]
        return (claims["email"] as? String, auth?["chatgpt_plan_type"] as? String)
    }
}
