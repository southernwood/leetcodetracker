import SwiftUI

struct ReviewView: View {
    @StateObject private var vm = ReviewViewModel()

    var body: some View {
        NavigationStack {
            Group {
                if vm.isLoading {
                    ProgressView("Computing review queue...")
                } else if let error = vm.errorMessage {
                    errorState(message: error)
                } else if vm.problems.isEmpty {
                    allCaughtUp
                } else {
                    list
                }
            }
            .navigationTitle("Review")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    if !vm.problems.isEmpty {
                        Text("\(vm.problems.count) due")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .onAppear { vm.load() }
            .refreshable { await vm.loadAsync() }
        }
    }

    private var list: some View {
        List(vm.problems) { problem in
            NavigationLink {
                ProblemHistoryView(
                    problemId: problem.problemId,
                    title: problem.title,
                    difficulty: problem.difficulty,
                    tags: problem.tags
                )
            } label: {
                ReviewRowView(problem: problem, vm: vm)
            }
        }
        .listStyle(.insetGrouped)
    }

    private var allCaughtUp: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 60))
                .foregroundColor(.green)
            Text("All Caught Up!")
                .font(.title2).fontWeight(.semibold)
            Text("No problems due for review right now.\nCheck back later.")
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
            Text("Could not load review queue")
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
