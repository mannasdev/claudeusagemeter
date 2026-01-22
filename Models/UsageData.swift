import Foundation

struct UsageData: Codable {
    let fiveHour: UsagePeriod?
    let sevenDay: UsagePeriod?
    let sevenDayOpus: UsagePeriod?
    let sevenDaySonnet: UsagePeriod?

    enum CodingKeys: String, CodingKey {
        case fiveHour = "five_hour"
        case sevenDay = "seven_day"
        case sevenDayOpus = "seven_day_opus"
        case sevenDaySonnet = "seven_day_sonnet"
    }
}

struct UsagePeriod: Codable {
    let utilization: Double
    let resetsAt: String?

    enum CodingKeys: String, CodingKey {
        case utilization
        case resetsAt = "resets_at"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        // Handle utilization as Int, Double, or String
        if let intValue = try? container.decode(Int.self, forKey: .utilization) {
            utilization = Double(intValue)
        } else if let doubleValue = try? container.decode(Double.self, forKey: .utilization) {
            utilization = doubleValue
        } else if let stringValue = try? container.decode(String.self, forKey: .utilization) {
            utilization = Double(stringValue.replacingOccurrences(of: "%", with: "")) ?? 0.0
        } else {
            utilization = 0.0
        }

        resetsAt = try? container.decode(String.self, forKey: .resetsAt)
    }

    var resetDate: Date? {
        guard let resetsAt = resetsAt else { return nil }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: resetsAt)
    }

    var timeRemaining: String {
        guard let resetDate = resetDate else { return "--" }
        let now = Date()
        let interval = resetDate.timeIntervalSince(now)

        if interval <= 0 {
            return "Resetting..."
        }

        let hours = Int(interval) / 3600
        let minutes = (Int(interval) % 3600) / 60

        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }

    var percentageUsed: Int {
        return Int(utilization.rounded())
    }

    var percentageRemaining: Int {
        return max(0, 100 - percentageUsed)
    }
}

// Wrapper for the full usage response
struct ClaudeUsage {
    let session: UsagePeriod?
    let weekly: UsagePeriod?
    let weeklyOpus: UsagePeriod?
    let weeklySonnet: UsagePeriod?
    let lastUpdated: Date

    init(from data: UsageData) {
        self.session = data.fiveHour
        self.weekly = data.sevenDay
        self.weeklyOpus = data.sevenDayOpus
        self.weeklySonnet = data.sevenDaySonnet
        self.lastUpdated = Date()
    }

    static var empty: ClaudeUsage {
        ClaudeUsage(
            session: nil,
            weekly: nil,
            weeklyOpus: nil,
            weeklySonnet: nil,
            lastUpdated: Date()
        )
    }

    private init(session: UsagePeriod?, weekly: UsagePeriod?, weeklyOpus: UsagePeriod?, weeklySonnet: UsagePeriod?, lastUpdated: Date) {
        self.session = session
        self.weekly = weekly
        self.weeklyOpus = weeklyOpus
        self.weeklySonnet = weeklySonnet
        self.lastUpdated = lastUpdated
    }
}
