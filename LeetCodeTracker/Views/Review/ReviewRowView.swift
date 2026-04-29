import SwiftUI

struct ReviewRowView: View {
    let problem: ReviewProblem
    @ObservedObject var vm: ReviewViewModel
    @State private var showSkipSheet = false
    @State private var showLogSheet = false

    private var lastAttemptText: String {
        guard let date = problem.lastAttemptDate else { return "" }
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .full
        return f.localizedString(for: date, relativeTo: Date())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {

            // Title + difficulty
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("#\(problem.problemId)")
                        .font(.caption).foregroundColor(.secondary)
                    Text(problem.title)
                        .font(.headline).lineLimit(2)
                }
                Spacer()
                if let diff = problem.difficultyEnum {
                    DifficultyBadge(difficulty: diff)
                }
            }

            // Mastery bar
            MasteryBar(mastery: problem.mastery)

            // Last attempt info
            HStack {
                if let outcome = problem.outcomeEnum {
                    Label(outcome.rawValue, systemImage: outcome.icon)
                        .font(.caption).fontWeight(.medium)
                        .foregroundColor(outcome.color)
                }
                Spacer()
                Text(lastAttemptText)
                    .font(.caption).foregroundColor(.secondary)
            }

            // Log + Skip buttons
            HStack(spacing: 10) {
                Button {
                    showLogSheet = true
                } label: {
                    Label("Log", systemImage: "checkmark.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(.blue)
                .controlSize(.small)

                Button {
                    showSkipSheet = true
                } label: {
                    Label("Skip", systemImage: "forward.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(.secondary)
                .controlSize(.small)
            }
        }
        .padding(.vertical, 6)
        .confirmationDialog("How did it go?", isPresented: $showLogSheet, titleVisibility: .visible) {
            ForEach(Outcome.allCases) { outcome in
                Button(outcome.rawValue) {
                    Task { await vm.log(problemID: problem.problemId, outcome: outcome) }
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Skip this problem?", isPresented: $showSkipSheet, titleVisibility: .visible) {
            ForEach(SkipDuration.allCases) { duration in
                Button(duration.label) {
                    Task { await vm.skip(problemID: problem.problemId, duration: duration) }
                }
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}

// MARK: - Mastery bar

struct MasteryBar: View {
    let mastery: Double

    private var color: Color {
        switch mastery {
        case 0..<0.35: return .red
        case 0.35..<0.6: return .orange
        default: return .yellow
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text("Mastery")
                    .font(.caption2).foregroundColor(.secondary)
                Spacer()
                Text("\(Int(mastery * 100))%")
                    .font(.caption2).foregroundColor(.secondary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.secondary.opacity(0.15))
                    RoundedRectangle(cornerRadius: 3)
                        .fill(color)
                        .frame(width: geo.size.width * mastery)
                }
            }
            .frame(height: 5)
        }
    }
}
