import SwiftUI

struct FavoritesView: View {
    @StateObject private var vm = FavoritesViewModel()

    var body: some View {
        NavigationStack {
            Group {
                if vm.isLoading {
                    ProgressView("Loading favorites...")
                } else if let error = vm.errorMessage {
                    errorState(message: error)
                } else if vm.problems.isEmpty {
                    emptyState
                } else {
                    list
                }
            }
            .navigationTitle("Favorites")
            .onAppear { vm.load() }
            .refreshable { await vm.loadAsync() }
        }
    }

    private var list: some View {
        List {
            ForEach(vm.problems) { problem in
                NavigationLink {
                    ProblemHistoryView(
                        problemId: problem.problemId,
                        title: problem.title,
                        difficulty: problem.difficulty,
                        tags: problem.tags
                    )
                } label: {
                    FavoriteRowView(problem: problem)
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    Button(role: .destructive) {
                        Task { await vm.remove(problemID: problem.problemId) }
                    } label: {
                        Label("Unfavorite", systemImage: "heart.slash")
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "heart.slash")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            Text("No Favorites Yet")
                .font(.title2).fontWeight(.semibold)
            Text("Tap the heart icon on any problem\nto add it here.")
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }

    private func errorState(message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 50))
                .foregroundColor(.orange)
            Text("Could not load favorites")
                .font(.title3).fontWeight(.semibold)
            Text(message)
                .font(.caption).foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Button("Retry") { vm.load() }
                .buttonStyle(.borderedProminent)
        }
        .padding()
    }
}

// MARK: - Row

struct FavoriteRowView: View {
    let problem: FavoriteProblem

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text("#\(problem.problemId)")
                    .font(.caption).foregroundColor(.secondary)
                Text(problem.title)
                    .font(.headline).lineLimit(2)
            }
            Spacer()
            if let diff = problem.difficultyEnum {
                DifficultyBadge(difficulty: diff)
            }
        }
        .padding(.vertical, 4)
    }
}
