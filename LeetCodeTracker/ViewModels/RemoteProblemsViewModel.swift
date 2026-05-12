import Foundation

@MainActor
class RemoteProblemsViewModel: ObservableObject {
    @Published var problems: [LoggedProblem] = []
    @Published var isLoading = false
    @Published var errorMessage: String? = nil
    @Published var isOffline = false

    let userID = "Lisa"

    private var loadTask: Task<Void, Never>?

    // Fire-and-forget — safe to call from onAppear / button taps
    func load() {
        loadTask?.cancel()
        loadTask = Task {
            await performLoad()
        }
    }

    // Awaitable version for .refreshable
    func loadAsync() async {
        await performLoad()
    }

    private func performLoad() async {
        isLoading = true
        defer { isLoading = false }  // always resets, even on early return
        errorMessage = nil
        do {
            let result = try await LeetCodeAPIService.fetchUserProblems(userID: userID)
            guard !Task.isCancelled else { return }
            problems = result
            isOffline = false
            CacheService.save(result, key: CacheService.keyProblems(userID: userID))
        } catch is CancellationError {
            // ignore
        } catch {
            if let cached = CacheService.load([LoggedProblem].self, key: CacheService.keyProblems(userID: userID)), !cached.isEmpty {
                problems = cached
                isOffline = true
                errorMessage = nil
            } else {
                errorMessage = error.localizedDescription
            }
        }
    }

    deinit {
        loadTask?.cancel()
    }
}
