import Foundation

struct LoggedProblem: Identifiable, Decodable {
    let frontendId: String
    let title: String
    let difficulty: String?
    let topicTags: [TopicTag]?
    let lastOutcome: String
    let lastSource: String?
    let lastAttempt: String
    let attemptCount: Int
    let mastery: Double

    struct TopicTag: Decodable {
        let name: String
    }

    enum CodingKeys: String, CodingKey {
        case frontendId   = "frontend_id"
        case title, difficulty
        case topicTags    = "topic_tags"
        case lastOutcome  = "last_outcome"
        case lastSource   = "last_source"
        case lastAttempt  = "last_attempt"
        case attemptCount = "attempt_count"
        case mastery
    }

    // Identifiable
    var id: String { frontendId }

    // Convenience
    var tags: [String]               { topicTags?.map(\.name) ?? [] }
    var outcomeEnum: Outcome?        { Outcome(rawValue: lastOutcome) }
    var lastSourceEnum: ProblemSource? { lastSource.flatMap { ProblemSource(rawValue: $0) } }
    var difficultyEnum: Difficulty?  { difficulty.flatMap { Difficulty(rawValue: $0) } }

    var lastAttemptDate: Date? {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return f.date(from: String(lastAttempt.prefix(19)))
    }
}
