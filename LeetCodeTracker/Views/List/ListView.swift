import SwiftUI

struct ListView: View {
    @StateObject private var vm = RemoteProblemsViewModel()
    @State private var showingAddProblem = false
    @State private var searchText = ""
    @State private var filterDifficulty: Difficulty? = nil
    @State private var filterSource: ProblemSource? = nil

    private var isFiltered: Bool { filterDifficulty != nil || filterSource != nil }

    var filteredProblems: [LoggedProblem] {
        vm.problems.filter { p in
            let matchesSearch = searchText.isEmpty
                || p.title.localizedCaseInsensitiveContains(searchText)
                || p.frontendId.contains(searchText)
                || p.tags.joined(separator: " ").localizedCaseInsensitiveContains(searchText)
            let matchesDifficulty = filterDifficulty == nil || p.difficultyEnum == filterDifficulty
            let matchesSource     = filterSource == nil || p.lastSourceEnum == filterSource
            return matchesSearch && matchesDifficulty && matchesSource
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
            .navigationTitle(listTitle)
            .searchable(text: $searchText, prompt: "Search by title, number, or tag")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { filterMenu }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showingAddProblem = true } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddProblem) {
                AddEditProblemView(mode: .add)
                    .onDisappear { Task { await vm.load() } }
            }
            .onAppear { vm.load() }
            .refreshable { await vm.loadAsync() }
        }
    }

    // MARK: - Title

    private var listTitle: String {
        let count = filteredProblems.count
        if let source = filterSource {
            return "\(source.rawValue) (\(count))"
        }
        return "List (\(count))"
    }

    // MARK: - List

    private var list: some View {
        List(filteredProblems) { problem in
            NavigationLink {
                ProblemHistoryView(
                    problemId: problem.frontendId,
                    title: problem.title,
                    difficulty: problem.difficulty,
                    tags: problem.tags
                )
            } label: {
                ProblemRowView(problem: problem)
            }
        }
        .listStyle(.insetGrouped)
    }

    // MARK: - Filter menu

    private var filterMenu: some View {
        Menu {
            // Difficulty
            Section("Difficulty") {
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
            }

            // Source
            Section("Source") {
                Button { filterSource = nil } label: {
                    if filterSource == nil { Label("All", systemImage: "checkmark") }
                    else { Text("All") }
                }
                ForEach(ProblemSource.allCases) { source in
                    Button { filterSource = source } label: {
                        if filterSource == source { Label(source.rawValue, systemImage: "checkmark") }
                        else { Label(source.rawValue, systemImage: source.icon) }
                    }
                }
            }
        } label: {
            Image(systemName: isFiltered
                  ? "line.3.horizontal.decrease.circle.fill"
                  : "line.3.horizontal.decrease.circle")
        }
    }

    // MARK: - Empty / Error states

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
