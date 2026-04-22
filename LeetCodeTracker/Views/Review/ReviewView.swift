import SwiftUI

struct ReviewView: View {
    @EnvironmentObject var store: ProblemStore

    var body: some View {
        NavigationStack {
            Group {
                if store.reviewDueProblems.isEmpty {
                    allCaughtUp
                } else {
                    List(store.reviewDueProblems) { problem in
                        ReviewRowView(problem: problem)
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Review")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    VStack(alignment: .trailing, spacing: 0) {
                        Text("\(store.reviewDueProblems.count)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("due")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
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
}
