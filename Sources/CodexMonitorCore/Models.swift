import Foundation

public struct TokenUsage: Sendable, Equatable {
    public var input: Int64
    public var cachedInput: Int64
    public var output: Int64
    public var reasoningOutput: Int64

    public init(input: Int64 = 0, cachedInput: Int64 = 0, output: Int64 = 0, reasoningOutput: Int64 = 0) {
        self.input = input
        self.cachedInput = cachedInput
        self.output = output
        self.reasoningOutput = reasoningOutput
    }

    public var total: Int64 { input + output }

    public static func + (lhs: Self, rhs: Self) -> Self {
        .init(
            input: lhs.input + rhs.input,
            cachedInput: lhs.cachedInput + rhs.cachedInput,
            output: lhs.output + rhs.output,
            reasoningOutput: lhs.reasoningOutput + rhs.reasoningOutput
        )
    }

    public func delta(from previous: Self) -> Self {
        func component(_ current: Int64, _ old: Int64) -> Int64 {
            current >= old ? current - old : current
        }
        return .init(
            input: component(input, previous.input),
            cachedInput: component(cachedInput, previous.cachedInput),
            output: component(output, previous.output),
            reasoningOutput: component(reasoningOutput, previous.reasoningOutput)
        )
    }
}

public struct DailyUsage: Identifiable, Sendable, Equatable {
    public var id: Date { date }
    public let date: Date
    public let usage: TokenUsage

    public init(date: Date, usage: TokenUsage) {
        self.date = date
        self.usage = usage
    }
}

public struct RateWindow: Sendable, Equatable {
    public let usedPercent: Double
    public let windowMinutes: Int
    public let resetsAt: Date?

    public init(usedPercent: Double, windowMinutes: Int, resetsAt: Date?) {
        self.usedPercent = usedPercent
        self.windowMinutes = windowMinutes
        self.resetsAt = resetsAt
    }
}

public struct MonitorSnapshot: Sendable, Equatable {
    public var email: String?
    public var planType: String?
    public var primaryRate: RateWindow?
    public var secondaryRate: RateWindow?
    public var creditBalance: String?
    public var hasCredits: Bool
    public var today: TokenUsage
    public var last30Days: TokenUsage
    public var recentDays: [DailyUsage]
    public var mostUsedModel: String?
    public var modelUsage: [String: TokenUsage]
    public var scannedFiles: Int
    public var refreshedAt: Date

    public init(
        email: String? = nil,
        planType: String? = nil,
        primaryRate: RateWindow? = nil,
        secondaryRate: RateWindow? = nil,
        creditBalance: String? = nil,
        hasCredits: Bool = false,
        today: TokenUsage = .init(),
        last30Days: TokenUsage = .init(),
        recentDays: [DailyUsage] = [],
        mostUsedModel: String? = nil,
        modelUsage: [String: TokenUsage] = [:],
        scannedFiles: Int = 0,
        refreshedAt: Date = .now
    ) {
        self.email = email
        self.planType = planType
        self.primaryRate = primaryRate
        self.secondaryRate = secondaryRate
        self.creditBalance = creditBalance
        self.hasCredits = hasCredits
        self.today = today
        self.last30Days = last30Days
        self.recentDays = recentDays
        self.mostUsedModel = mostUsedModel
        self.modelUsage = modelUsage
        self.scannedFiles = scannedFiles
        self.refreshedAt = refreshedAt
    }

    public static let empty = MonitorSnapshot()
}

public struct Pricing: Sendable, Equatable {
    public let inputPerMillion: Double
    public let cachedInputPerMillion: Double
    public let outputPerMillion: Double

    public init(inputPerMillion: Double, cachedInputPerMillion: Double, outputPerMillion: Double) {
        self.inputPerMillion = inputPerMillion
        self.cachedInputPerMillion = cachedInputPerMillion
        self.outputPerMillion = outputPerMillion
    }

    public func estimate(_ usage: TokenUsage) -> Double {
        let cached = min(usage.cachedInput, usage.input)
        let uncached = max(0, usage.input - cached)
        return (Double(uncached) * inputPerMillion
            + Double(cached) * cachedInputPerMillion
            + Double(usage.output) * outputPerMillion) / 1_000_000
    }
}
