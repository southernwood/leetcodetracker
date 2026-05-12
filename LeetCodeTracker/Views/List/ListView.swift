import SwiftUI

struct ListView: View {
    @StateObject private var vm = RemoteProblemsViewModel()
    let network = NetworkMonitor.shared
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
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Search by title, number, or tag")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { filterMenu }
            }
            .onAppear { vm.load() }
            .refreshable { await vm.loadAsync() }
            .onReceive(NotificationCenter.default.publisher(for: .problemAdded)) { _ in
                vm.load()
            }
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
        List {
            if vm.isOffline {
                HStack { Spacer(); OfflineBanner(); Spacer() }
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            ForEach(filteredProblems) { problem in
                ZStack {
                    NavigationLink {
                        ProblemHistoryView(
                            problemId: problem.frontendId,
                            title: problem.title,
                            difficulty: problem.difficulty,
                            tags: problem.tags
                        )
                    } label: { EmptyView() }
                        .opacity(0)

                    ProblemRowView(problem: problem)
                        .padding(12)
                        .background(Theme.muted, in: RoundedRectangle(cornerRadius: 14))
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Image("bg-pattern").resizable(resizingMode: .tile).ignoresSafeArea())
    }

    // MARK: - Filter menu

    private var filterMenu: some View {
        Menu {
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
            Section("Source") {
                Button { filterSource = nil } label: {
                    if filterSource == nil { Label("All", systemImage: "checkmark") }
                    else { Text("All") }
                }
                ForEach(ProblemSource.allCases) { source in
                    Button { filterSource = source } label: {
                        if filterSource == source {
                            Label(source.rawValue, systemImage: "checkmark")
                        } else {
                            Label {
                                Text(source.rawValue)
                            } icon: {
                                Image(source.icon)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 20, height: 20)
                            }
                        }
                    }
                }
            }
        } label: {
            Image("filter-icon")
                .resizable().scaledToFit()
                .frame(width: 48, height: 48)
                .opacity(isFiltered ? 1.0 : 0.6)
                .shadow(color: .black.opacity(0.25), radius: 3, x: 0, y: 2)
        }
    }

    // MARK: - Empty / Error states

    private var emptyState: some View {
        ZStack {
            Image("bg-pattern")
                .resizable(resizingMode: .tile)
                .ignoresSafeArea()
            Image("empty-state")
                .resizable()
                .scaledToFit()
                .padding(32)
        }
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
