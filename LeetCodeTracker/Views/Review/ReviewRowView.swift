import SwiftUI

struct ReviewRowView: View {
    @EnvironmentObject var store: ProblemStore
    let problem: Problem

    private var lastDateText: String {
        let date = problem.lastReviewedDate ?? problem.solvedDate
        guard let date else { return "Unknown" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: Date())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    if !problem.number.isEmpty {
                        Text("#\(problem.number)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Text(problem.title)
                        .font(.headline)
                        .lineLimit(2)
                }
                Spacer()
                DifficultyBadge(difficulty: problem.difficulty)
            }

            if !problem.tags.isEmpty {
                TagsScrollView(tags: problem.tags)
            }

            HStack(spacing: 4) {
                Image(systemName: "clock")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text("Last reviewed \(lastDateText)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Button {
                store.markReviewed(id: problem.id)
            } label: {
                Label("Mark Reviewed", systemImage: "checkmark.circle")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(.blue)
        }
        .padding(.vertical, 6)
    }
}
