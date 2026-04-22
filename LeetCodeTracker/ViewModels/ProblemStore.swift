import Foundation

class ProblemStore: ObservableObject {
    @Published var problems: [Problem] = []

    private let storageKey = "leetcode_problems"

    init() {
        load()
        if problems.isEmpty { seedSampleData() }
    }

    // MARK: - CRUD

    func add(_ problem: Problem) {
        problems.append(problem)
        save()
    }

    func update(_ problem: Problem) {
        guard let index = problems.firstIndex(where: { $0.id == problem.id }) else { return }
        problems[index] = problem
        save()
    }

    func delete(at offsets: IndexSet) {
        problems.remove(atOffsets: offsets)
        save()
    }

    func delete(ids: Set<UUID>) {
        problems.removeAll { ids.contains($0.id) }
        save()
    }

    // MARK: - Review

    var reviewDueProblems: [Problem] {
        let now = Date()
        return problems.filter { problem in
            guard problem.isSolved else { return false }
            let lastDate = problem.lastReviewedDate ?? problem.solvedDate ?? now
            let daysThreshold = problem.difficulty == .hard ? 1 : 3
            guard let cutoff = Calendar.current.date(byAdding: .day, value: -daysThreshold, to: now) else { return false }
            return lastDate < cutoff
        }
    }

    func markReviewed(id: UUID) {
        guard let index = problems.firstIndex(where: { $0.id == id }) else { return }
        problems[index].lastReviewedDate = Date()
        problems[index].solvedDate = Date()
        save()
    }

    // MARK: - Persistence

    private func save() {
        guard let encoded = try? JSONEncoder().encode(problems) else { return }
        UserDefaults.standard.set(encoded, forKey: storageKey)
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([Problem].self, from: data) else { return }
        problems = decoded
    }

    private func seedSampleData() {
        let daysAgo: (Int) -> Date? = { Calendar.current.date(byAdding: .day, value: -$0, to: Date()) }
        problems = [
            Problem(number: "1", title: "Two Sum", difficulty: .easy,
                    tags: ["Array", "Hash Table"], isSolved: true,
                    solvedDate: daysAgo(5),
                    comment: "Classic HashMap approach. O(n) time, O(n) space."),
            Problem(number: "3", title: "Longest Substring Without Repeating Characters",
                    difficulty: .medium, tags: ["Sliding Window", "String"],
                    isSolved: true, solvedDate: daysAgo(2),
                    comment: "Sliding window with a HashSet."),
            Problem(number: "42", title: "Trapping Rain Water", difficulty: .hard,
                    tags: ["Array", "Two Pointers", "Stack"],
                    isSolved: false, comment: ""),
            Problem(number: "206", title: "Reverse Linked List", difficulty: .easy,
                    tags: ["Linked List", "Recursion"],
                    isSolved: false, comment: ""),
        ]
        save()
    }
}
