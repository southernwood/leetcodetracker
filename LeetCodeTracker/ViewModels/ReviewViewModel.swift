import Foundation

@MainActor
class ReviewViewModel: ObservableObject {
    @Published var problems: [ReviewProblem] = []
    @Published var isLoading = false
    @Published var errorMessage: String? = nil

    let userID = "Lisa"
    private var loadTask: Task<Void, Never>?

    func load() {
        loadTask?.cancel()
        loadTask = Task { await performLoad() }
    }

    func loadAsync() async { await performLoad() }

    func log(problemID: String, outcome: Outcome) async {
        do {
            try await LeetCodeAPIService.addLog(
                userID: userID,
                problemID: problemID,
                outcome: outcome.rawValue,
                source: ProblemSource.review.rawValue,
                comment: nil,
                tags: []
            )
            problems.removeAll { $0.problemId == problemID }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func skip(problemID: String, duration: SkipDuration) async {
        do {
            try await LeetCodeAPIService.skipProblem(userID: userID, problemID: problemID, duration: duration)
            problems.removeAll { $0.problemId == problemID }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func unskip(problemID: String) async {
        do {
            try await LeetCodeAPIService.unskipProblem(userID: userID, problemID: problemID)
            await performLoad()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func performLoad() async {
        isLoading = true
        defer { isLoading = false }
        errorMessage = nil
        do {
            problems = try await LeetCodeAPIService.fetchReviewProblems(userID: userID)
        } catch is CancellationError {
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
