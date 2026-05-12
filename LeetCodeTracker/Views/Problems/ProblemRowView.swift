import SwiftUI

struct ProblemRowView: View {
    let problem: LoggedProblem

    private var lastAttemptText: String {
        guard let date = problem.lastAttemptDate else { return "" }
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .short
        return f.localizedString(for: date, relativeTo: Date())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Title row
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text("#\(problem.frontendId)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        GradeBadge(mastery: problem.mastery)
                    }
                    Text(problem.title)
                        .font(.headline)
                        .lineLimit(2)
                }
                Spacer()
                if let diff = problem.difficultyEnum {
                    DifficultyBadge(difficulty: diff)
                }
            }

            DashedDivider()

            // Outcome (left) · source · count · time (right)
            HStack(alignment: .bottom, spacing: 8) {
                if let outcome = problem.outcomeEnum {
                    Image(outcome.icon)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 34, height: 34)
                }
                Spacer()
                if let source = problem.lastSourceEnum {
                    Image(source.icon)
                        .resizable().scaledToFit()
                        .frame(width: 28, height: 28)
                }
                Text("\(problem.attemptCount)×")
                    .font(.caption).foregroundColor(.secondary)
                    .monospacedDigit()
                HStack(spacing: 3) {
                    Image(systemName: "clock").font(.caption2)
                    Text(lastAttemptText).font(.caption)
                }
                .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
