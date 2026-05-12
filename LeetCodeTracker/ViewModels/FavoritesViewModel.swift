import Foundation

@MainActor
class FavoritesViewModel: ObservableObject {
    @Published var problems: [LoggedProblem] = []
    @Published var isLoading = false
    @Published var errorMessage: String? = nil
    @Published var isOffline = false

    let userID = "Lisa"
    private var loadTask: Task<Void, Never>?

    func load() {
        loadTask?.cancel()
        loadTask = Task { await performLoad() }
    }

    func loadAsync() async { await performLoad() }

    func remove(problemID: String) async {
        do {
            try await LeetCodeAPIService.removeFavorite(userID: userID, problemID: problemID)
            problems.removeAll { $0.frontendId == problemID }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func performLoad() async {
        isLoading = true
        defer { isLoading = false }
        errorMessage = nil
        do {
            problems = try await LeetCodeAPIService.fetchFavorites(userID: userID)
            isOffline = false
            CacheService.save(problems, key: CacheService.keyFavorites(userID: userID))
        } catch is CancellationError {
        } catch {
            if let cached = CacheService.load([LoggedProblem].self, key: CacheService.keyFavorites(userID: userID)), !cached.isEmpty {
                problems = cached
                isOffline = true
                errorMessage = nil
            } else {
                errorMessage = error.localizedDescription
            }
        }
    }
}
