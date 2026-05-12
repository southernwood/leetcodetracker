import Foundation

// MARK: - Errors

enum LeetCodeAPIError: LocalizedError {
    case notFound(String)
    case serverError(Int)
    case networkError(String)   // exposes the real underlying error

    var errorDescription: String? {
        switch self {
        case .notFound(let id):      return "Problem #\(id) not found in local DB"
        case .serverError(let c):    return "Server returned \(c)"
        case .networkError(let msg): return msg
        }
    }
}

// MARK: - Response model

struct LeetCodeAPIProblem: Decodable {
    let frontendId: String?
    let slug: String
    let title: String
    let difficulty: String?
    let topicTags: [TopicTag]?

    struct TopicTag: Decodable {
        let name: String
    }

    enum CodingKeys: String, CodingKey {
        case frontendId  = "frontend_id"
        case slug, title, difficulty
        case topicTags   = "topic_tags"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        frontendId  = try c.decodeIfPresent(String.self, forKey: .frontendId)
        slug        = try c.decode(String.self, forKey: .slug)
        title       = try c.decode(String.self, forKey: .title)
        difficulty  = try c.decodeIfPresent(String.self, forKey: .difficulty)
        topicTags   = try? c.decodeIfPresent([TopicTag].self, forKey: .topicTags)
    }
}

// MARK: - Service

struct LeetCodeAPIService {
    #if targetEnvironment(simulator)
    static let baseURL = "http://127.0.0.1:8000"
    #else
    static let baseURL = "http://192.168.0.165:8000"
    #endif

    private static let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.urlCache = nil
        config.timeoutIntervalForRequest = 10
        return URLSession(configuration: config)
    }()

    // MARK: - Helpers

    private static func get(url: URL) async throws -> Data {
        let networkTask = Task.detached(priority: .userInitiated) {
            try await session.data(from: url)
        }

        do {
            let (data, response) = try await networkTask.value
            guard let http = response as? HTTPURLResponse else {
                throw LeetCodeAPIError.networkError("Invalid response from \(url)")
            }
            switch http.statusCode {
            case 200: return data
            case 404: throw LeetCodeAPIError.notFound(url.lastPathComponent)
            default:  throw LeetCodeAPIError.serverError(http.statusCode)
            }
        } catch let error as LeetCodeAPIError {
            throw error
        } catch is CancellationError {
            print("[API] CancellationError while awaiting networkTask.value")
            throw CancellationError()
        } catch {
            print("[API] ❌ \(url.absoluteString) → \(error)")
            throw LeetCodeAPIError.networkError(error.localizedDescription)
        }
    }

    private static func post(url: URL, body: [String: Any?]) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body.compactMapValues { $0 })

        let networkTask = Task.detached(priority: .userInitiated) {
            try await session.data(for: request)
        }
        do {
            let (data, response) = try await networkTask.value
            guard let http = response as? HTTPURLResponse else {
                throw LeetCodeAPIError.networkError("Invalid response")
            }
            guard (200...201).contains(http.statusCode) else {
                throw LeetCodeAPIError.serverError(http.statusCode)
            }
            return data
        } catch let e as LeetCodeAPIError { throw e
        } catch is CancellationError { throw CancellationError()
        } catch {
            print("[API] ❌ POST \(url) → \(error)")
            throw LeetCodeAPIError.networkError(error.localizedDescription)
        }
    }

    private static func put(url: URL, body: [String: Any?]) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body.compactMapValues { $0 })

        let networkTask = Task.detached(priority: .userInitiated) {
            try await session.data(for: request)
        }
        do {
            let (data, response) = try await networkTask.value
            guard let http = response as? HTTPURLResponse else {
                throw LeetCodeAPIError.networkError("Invalid response")
            }
            guard http.statusCode == 200 else {
                throw LeetCodeAPIError.serverError(http.statusCode)
            }
            return data
        } catch let e as LeetCodeAPIError { throw e
        } catch is CancellationError { throw CancellationError()
        } catch {
            print("[API] ❌ PUT \(url) → \(error)")
            throw LeetCodeAPIError.networkError(error.localizedDescription)
        }
    }

    private static func delete(url: URL) async throws {
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"

        let networkTask = Task.detached(priority: .userInitiated) {
            try await session.data(for: request)
        }
        do {
            let (_, response) = try await networkTask.value
            guard let http = response as? HTTPURLResponse else {
                throw LeetCodeAPIError.networkError("Invalid response")
            }
            guard http.statusCode == 204 else {
                throw LeetCodeAPIError.serverError(http.statusCode)
            }
        } catch let e as LeetCodeAPIError { throw e
        } catch is CancellationError { throw CancellationError()
        } catch {
            print("[API] ❌ DELETE \(url) → \(error)")
            throw LeetCodeAPIError.networkError(error.localizedDescription)
        }
    }

    private static func url(_ path: String) throws -> URL {
        guard let url = URL(string: "\(baseURL)\(path)") else {
            throw LeetCodeAPIError.networkError("Bad URL: \(path)")
        }
        return url
    }

    // MARK: - Endpoints

    static func fetchUserProblems(userID: String) async throws -> [LoggedProblem] {
        let data = try await get(url: try url("/logs/\(userID)/problems"))
        return try JSONDecoder().decode([LoggedProblem].self, from: data)
    }

    static func fetchProblemHistory(userID: String, problemID: String) async throws -> [ProblemLog] {
        let data = try await get(url: try url("/logs/\(userID)/problems/\(problemID)"))
        return try JSONDecoder().decode([ProblemLog].self, from: data)
    }

    static func fetchLogs(userID: String) async throws -> [ProblemLog] {
        let data = try await get(url: try url("/logs/\(userID)"))
        return try JSONDecoder().decode([ProblemLog].self, from: data)
    }

    static func updateLog(id: Int, outcome: String, source: String?, comment: String?, tags: [String]) async throws -> ProblemLog {
        guard let url = URL(string: "\(baseURL)/logs/\(id)") else {
            throw LeetCodeAPIError.networkError("Bad URL")
        }
        let body: [String: Any?] = ["outcome": outcome, "source": source, "comment": comment, "tags": tags]
        let data = try await put(url: url, body: body)
        return try JSONDecoder().decode(ProblemLog.self, from: data)
    }

    static func deleteLog(id: Int) async throws {
        guard let url = URL(string: "\(baseURL)/logs/\(id)") else {
            throw LeetCodeAPIError.networkError("Bad URL")
        }
        try await delete(url: url)
    }

    static func fetchReviewProblems(userID: String) async throws -> [ReviewProblem] {
        let data = try await get(url: try url("/review/\(userID)"))
        return try JSONDecoder().decode([ReviewProblem].self, from: data)
    }

    static func skipProblem(userID: String, problemID: String, duration: SkipDuration) async throws {
        let endpoint = try url("/review/\(userID)/\(problemID)/skip")
        _ = try await put(url: endpoint, body: ["duration": duration.rawValue])
    }

    static func unskipProblem(userID: String, problemID: String) async throws {
        try await delete(url: try url("/review/\(userID)/\(problemID)/skip"))
    }

    static func addLog(userID: String, problemID: String, outcome: String,
                       source: String?, comment: String?, tags: [String]) async throws -> ProblemLog {
        let body: [String: Any?] = [
            "problem_id": problemID,
            "user_id":    userID,
            "outcome":    outcome,
            "source":     source,
            "comment":    comment,
            "tags":       tags
        ]
        let data = try await post(url: try url("/logs"), body: body)
        return try JSONDecoder().decode(ProblemLog.self, from: data)
    }

    static func fetchFavorites(userID: String) async throws -> [LoggedProblem] {
        let data = try await get(url: try url("/favorites/\(userID)"))
        return try JSONDecoder().decode([LoggedProblem].self, from: data)
    }

    static func fetchIsFavorite(userID: String, problemID: String) async throws -> Bool {
        let data = try await get(url: try url("/favorites/\(userID)/\(problemID)"))
        let obj = try JSONDecoder().decode([String: Bool].self, from: data)
        return obj["is_favorite"] ?? false
    }

    static func addFavorite(userID: String, problemID: String) async throws {
        _ = try await put(url: try url("/favorites/\(userID)/\(problemID)"), body: [:])
    }

    static func removeFavorite(userID: String, problemID: String) async throws {
        try await delete(url: try url("/favorites/\(userID)/\(problemID)"))
    }

    static func fetchProblem(frontendId: String) async throws -> LeetCodeAPIProblem {
        let data = try await get(url: try url("/problems/by-frontend-id/\(frontendId)"))
        return try JSONDecoder().decode(LeetCodeAPIProblem.self, from: data)
    }
}
