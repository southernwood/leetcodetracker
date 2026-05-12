import Foundation

enum SkipDuration: String, CaseIterable, Identifiable {
    case sevenDays   = "7days"
    case oneMonth    = "1month"
    case threeMonths = "3months"
    case sixMonths   = "6months"
    case forever     = "forever"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .sevenDays:   return "Skip 7 Days"
        case .oneMonth:    return "Skip 1 Month"
        case .threeMonths: return "Skip 3 Months"
        case .sixMonths:   return "Skip 6 Months"
        case .forever:     return "Skip Forever"
        }
    }

    var icon: String {
        switch self {
        case .sevenDays:   return "calendar.badge.clock"
        case .oneMonth:    return "calendar"
        case .threeMonths: return "calendar"
        case .sixMonths:   return "calendar"
        case .forever:     return "nosign"
        }
    }
}

struct ReviewProblem: Identifiable, Codable {
    let problemId: String
    let title: String
    let difficulty: String?
    let topicTags: [TopicTag]?
    let mastery: Double
    let lastOutcome: String
    let lastAttempt: String

    struct TopicTag: Codable { let name: String }

    enum CodingKeys: String, CodingKey {
        case problemId   = "problem_id"
        case title, difficulty
        case topicTags   = "topic_tags"
        case mastery
        case lastOutcome = "last_outcome"
        case lastAttempt = "last_attempt"
    }

    var id: String { problemId }
    var tags: [String]              { topicTags?.map(\.name) ?? [] }
    var difficultyEnum: Difficulty? { difficulty.flatMap { Difficulty(rawValue: $0) } }
    var outcomeEnum: Outcome?       { Outcome(rawValue: lastOutcome) }
    var masteryPercent: Int         { Int(mastery * 100) }

    var lastAttemptDate: Date? {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return f.date(from: String(lastAttempt.prefix(19)))
    }
}
