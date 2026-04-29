import Foundation

struct ProblemLog: Identifiable, Decodable {
    let id: Int
    let problemId: String
    let userId: String
    let outcome: String
    let source: String?
    let comment: String?
    let tags: [String]
    let loggedAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case problemId = "problem_id"
        case userId    = "user_id"
        case outcome, source, comment, tags
        case loggedAt  = "logged_at"
    }

    var outcomeEnum: Outcome?       { Outcome(rawValue: outcome) }
    var sourceEnum: ProblemSource?  { ProblemSource(rawValue: source ?? "") }

    var loggedAtDate: Date? {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return f.date(from: String(loggedAt.prefix(19)))
    }
}
