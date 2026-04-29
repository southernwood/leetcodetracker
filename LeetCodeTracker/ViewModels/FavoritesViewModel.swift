import Foundation

@MainActor
class FavoritesViewModel: ObservableObject {
    @Published var problems: [FavoriteProblem] = []
    @Published var isLoading = false
    @Published var errorMessage: String? = nil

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
            problems.removeAll { $0.problemId == problemID }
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
        } catch is CancellationError {
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
