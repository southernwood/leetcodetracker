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
                    Text("#\(problem.frontendId)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(problem.title)
                        .font(.headline)
                        .lineLimit(2)
                }
                Spacer()
                HStack(spacing: 5) {
                    if let outcome = problem.outcomeEnum {
                        Image(systemName: outcome.icon)
                            .font(.caption).fontWeight(.medium)
                            .foregroundColor(outcome.color)
                    }
                    if let diff = problem.difficultyEnum {
                        DifficultyBadge(difficulty: diff)
                    }
                }
            }

            // Grade · source · count · last date
            HStack(spacing: 8) {
                GradeBadge(mastery: problem.mastery)

                Spacer()

                if let source = problem.lastSourceEnum {
                    HStack(spacing: 3) {
                        Image(systemName: source.icon)
                        Text(source.shortName)
                    }
                    .font(.caption).foregroundColor(.secondary)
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
