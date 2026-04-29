import SwiftUI

struct ProblemsView: View {
    @StateObject private var vm = RemoteProblemsViewModel()
    @State private var showingAddProblem = false
    @State private var searchText = ""
    @State private var filterDifficulty: Difficulty? = nil

    var filteredProblems: [LoggedProblem] {
        vm.problems.filter { problem in
            let matchesSearch = searchText.isEmpty
                || problem.title.localizedCaseInsensitiveContains(searchText)
                || problem.frontendId.contains(searchText)
                || problem.tags.joined(separator: " ").localizedCaseInsensitiveContains(searchText)
            let matchesDifficulty = filterDifficulty == nil || problem.difficultyEnum == filterDifficulty
            return matchesSearch && matchesDifficulty
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if vm.isLoading {
                    ProgressView("Loading...")
                } else if let error = vm.errorMessage {
                    errorState(message: error)
                } else if vm.problems.isEmpty {
                    emptyState
                } else {
                    list
                }
            }
            .navigationTitle("Problems (\(vm.problems.count))")
            .searchable(text: $searchText, prompt: "Search by title, number, or tag")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    filterMenu
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showingAddProblem = true } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddProblem) {
                AddEditProblemView(mode: .add)
            }
            .task { await vm.load() }
            .refreshable { await vm.load() }
        }
    }

    // MARK: - Subviews

    private var list: some View {
        List(filteredProblems) { problem in
            ProblemRowView(problem: problem)
        }
        .listStyle(.insetGrouped)
    }

    private var filterMenu: some View {
        Menu {
            Button { filterDifficulty = nil } label: {
                if filterDifficulty == nil { Label("All", systemImage: "checkmark") }
                else { Text("All") }
            }
            ForEach(Difficulty.allCases) { diff in
                Button { filterDifficulty = diff } label: {
                    if filterDifficulty == diff { Label(diff.rawValue, systemImage: "checkmark") }
                    else { Text(diff.rawValue) }
                }
            }
        } label: {
            Image(systemName: filterDifficulty == nil
                  ? "line.3.horizontal.decrease.circle"
                  : "line.3.horizontal.decrease.circle.fill")
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            Text("No Problems Yet")
                .font(.title2).fontWeight(.semibold)
            Text("Tap + to log your first problem.")
                .foregroundColor(.secondary)
            Button("Add Problem") { showingAddProblem = true }
                .buttonStyle(.borderedProminent)
        }
        .padding()
    }

    private func errorState(message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 50))
                .foregroundColor(.orange)
            Text("Could not load problems")
                .font(.title3).fontWeight(.semibold)
            Text(message)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Button("Retry") { Task { await vm.load() } }
                .buttonStyle(.borderedProminent)
        }
        .padding()
    }
}
