import SwiftUI

struct ProblemRowView: View {
    let problem: Problem

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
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
                Image(systemName: problem.isSolved ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(problem.isSolved ? .green : .gray)
                    .font(.caption)
                Text(problem.isSolved ? "Solved" : "Not Solved")
                    .font(.caption)
                    .foregroundColor(problem.isSolved ? .green : .secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
