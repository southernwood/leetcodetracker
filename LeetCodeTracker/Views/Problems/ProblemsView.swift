import SwiftUI

struct ProblemsView: View {
    @EnvironmentObject var store: ProblemStore
    @State private var showingAddProblem = false
    @State private var searchText = ""
    @State private var filterDifficulty: Difficulty? = nil

    var filteredProblems: [Problem] {
        store.problems.filter { problem in
            let matchesSearch = searchText.isEmpty
                || problem.title.localizedCaseInsensitiveContains(searchText)
                || problem.number.contains(searchText)
                || problem.tags.joined(separator: " ").localizedCaseInsensitiveContains(searchText)
            let matchesDifficulty = filterDifficulty == nil || problem.difficulty == filterDifficulty
            return matchesSearch && matchesDifficulty
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if store.problems.isEmpty {
                    emptyState
                } else {
                    List {
                        ForEach(filteredProblems) { problem in
                            NavigationLink {
                                ProblemDetailView(problemID: problem.id)
                            } label: {
                                ProblemRowView(problem: problem)
                            }
                        }
                        .onDelete { offsets in
                            let ids = Set(offsets.map { filteredProblems[$0].id })
                            store.delete(ids: ids)
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .searchable(text: $searchText, prompt: "Search by title, number, or tag")
            .navigationTitle("Problems (\(store.problems.count))")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Menu {
                        Button { filterDifficulty = nil } label: {
                            if filterDifficulty == nil {
                                Label("All", systemImage: "checkmark")
                            } else {
                                Text("All")
                            }
                        }
                        ForEach(Difficulty.allCases) { diff in
                            Button { filterDifficulty = diff } label: {
                                if filterDifficulty == diff {
                                    Label(diff.rawValue, systemImage: "checkmark")
                                } else {
                                    Text(diff.rawValue)
                                }
                            }
                        }
                    } label: {
                        Image(systemName: filterDifficulty == nil
                              ? "line.3.horizontal.decrease.circle"
                              : "line.3.horizontal.decrease.circle.fill")
                    }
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
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            Text("No Problems Yet")
                .font(.title2).fontWeight(.semibold)
            Text("Tap + to add your first LeetCode problem.")
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Button("Add Problem") { showingAddProblem = true }
                .buttonStyle(.borderedProminent)
        }
        .padding()
    }
}
