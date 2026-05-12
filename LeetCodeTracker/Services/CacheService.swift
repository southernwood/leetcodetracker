import Foundation

enum CacheService {
    private static let defaults = UserDefaults.standard

    static func save<T: Encodable>(_ value: T, key: String) {
        if let data = try? JSONEncoder().encode(value) {
            defaults.set(data, forKey: key)
        }
    }

    static func load<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    // MARK: - Cache keys
    static func keyProblems(userID: String)  -> String { "cache_problems_\(userID)" }
    static func keyLogs(userID: String)      -> String { "cache_logs_\(userID)" }
    static func keyReview(userID: String)    -> String { "cache_review_\(userID)" }
    static func keyFavorites(userID: String) -> String { "cache_favorites_\(userID)" }
    static func keyHistory(userID: String, problemID: String) -> String {
        "cache_history_\(userID)_\(problemID)"
    }
}
