import Foundation

struct FavoriteProblem: Identifiable, Decodable {
    let problemId: String
    let title: String
    let difficulty: String?
    let topicTags: [TopicTag]?

    struct TopicTag: Decodable { let name: String }

    enum CodingKeys: String, CodingKey {
        case problemId   = "problem_id"
        case title, difficulty
        case topicTags   = "topic_tags"
    }

    var id: String { problemId }
    var tags: [String]              { topicTags?.map(\.name) ?? [] }
    var difficultyEnum: Difficulty? { difficulty.flatMap { Difficulty(rawValue: $0) } }
}
