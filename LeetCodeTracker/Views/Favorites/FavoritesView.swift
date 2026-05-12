import SwiftUI

struct FavoritesView: View {
    @StateObject private var vm = FavoritesViewModel()
    let network = NetworkMonitor.shared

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
            .navigationBarTitleDisplayMode(.inline)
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
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    Button(role: .destructive) {
                        Task { await vm.remove(problemID: problem.frontendId) }
                    } label: {
                        Label { Text("Unfavorite") } icon: {
                            Image("heart-slash-icon")
                                .resizable().scaledToFit()
                                .frame(width: 24, height: 24)
                        }
                    }
                    .disabled(vm.isOffline || !network.isConnected)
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
