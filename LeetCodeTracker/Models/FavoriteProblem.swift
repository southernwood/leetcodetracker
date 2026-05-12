import Foundation

struct FavoriteProblem: Identifiable, Codable {
    let frontendId: String
    let title: String
    let difficulty: String?
    let topicTags: [TopicTag]?
    let lastOutcome: String
    let lastSource: String?
    let lastAttempt: String
    let attemptCount: Int
    let mastery: Double

    struct TopicTag: Codable { let name: String }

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

    var id: String { frontendId }
    var tags: [String]               { topicTags?.map(\.name) ?? [] }
    var difficultyEnum: Difficulty?  { difficulty.flatMap { Difficulty(rawValue: $0) } }

    /// Convert to LoggedProblem so ProblemRowView can be reused directly
    var asLoggedProblem: LoggedProblem {
        LoggedProblem(
            frontendId:   frontendId,
            title:        title,
            difficulty:   difficulty,
            topicTags:    topicTags.map { $0.map { LoggedProblem.TopicTag(name: $0.name) } },
            lastOutcome:  lastOutcome,
            lastSource:   lastSource,
            lastAttempt:  lastAttempt,
            attemptCount: attemptCount,
            mastery:      mastery
        )
    }
}
