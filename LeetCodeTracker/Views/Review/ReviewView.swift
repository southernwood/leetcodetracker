import SwiftUI

struct ReviewView: View {
    @StateObject private var vm = ReviewViewModel()
    let network = NetworkMonitor.shared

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
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
            }
            .onAppear { vm.load() }
            .refreshable { await vm.loadAsync() }
        }
    }

    private var list: some View {
        List {
            if vm.isOffline {
                HStack { Spacer(); OfflineBanner(); Spacer() }
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            ForEach(vm.problems) { problem in
            ZStack {
                NavigationLink {
                    ProblemHistoryView(
                        problemId: problem.problemId,
                        title: problem.title,
                        difficulty: problem.difficulty,
                        tags: problem.tags
                    )
                } label: { EmptyView() }
                    .opacity(0)

                ReviewRowView(problem: problem, vm: vm, isOffline: vm.isOffline || !network.isConnected)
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
