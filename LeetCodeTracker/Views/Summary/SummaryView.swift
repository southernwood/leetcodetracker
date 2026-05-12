import SwiftUI
import Charts

struct SummaryView: View {
    @StateObject private var vm = RemoteProblemsViewModel()
    @State private var logs: [ProblemLog] = []
    @State private var activityError: String? = nil

    private var problems: [LoggedProblem] { vm.problems }
    private let userID = "Lisa"

    // MARK: - Computed stats

    private var totalProblems: Int { problems.count }
    private var totalAttempts: Int { problems.map(\.attemptCount).reduce(0, +) }
    private var avgMastery: Double {
        guard !problems.isEmpty else { return 0 }
        return problems.map(\.mastery).reduce(0, +) / Double(problems.count)
    }

    private var outcomeCounts: [(label: String, count: Int, color: Color)] {
        let good   = problems.filter { $0.outcomeEnum == .good }.count
        let fair   = problems.filter { $0.outcomeEnum == .fair }.count
        let failed = problems.filter { $0.outcomeEnum == .failed }.count
        return [
            ("Good",   good,   Color(hex: "#4CAF50")),
            ("Fair",   fair,   Color(hex: "#FF9800")),
            ("Failed", failed, Color(hex: "#E53935")),
        ]
    }

    private var difficultyCounts: [(label: String, count: Int, color: Color)] {
        let easy   = problems.filter { $0.difficultyEnum == .easy }.count
        let medium = problems.filter { $0.difficultyEnum == .medium }.count
        let hard   = problems.filter { $0.difficultyEnum == .hard }.count
        return [
            ("Easy",   easy,   Color(hex: "#4CAF50")),
            ("Medium", medium, Color(hex: "#FF9800")),
            ("Hard",   hard,   Color(hex: "#E53935")),
        ]
    }

    private var sourceCounts: [(label: String, count: Int)] {
        ProblemSource.allCases.map { source in
            (source.shortName, problems.filter { $0.lastSourceEnum == source }.count)
        }.filter { $0.count > 0 }
    }

    private var gradeDistribution: [(grade: String, count: Int, color: Color)] {
        let grades: [(String, ClosedRange<Double>, Color)] = [
            ("A", 0.8...1.0, Color(hex: "#C0395F")),
            ("B", 0.6...0.8, Color(hex: "#D4608A")),
            ("C", 0.4...0.6, Color(hex: "#E8956D")),
            ("D", 0.2...0.4, Color(hex: "#D4845A")),
            ("F", 0.0...0.2, Color(hex: "#B03060")),
        ]
        return grades.map { grade, range, color in
            (grade, problems.filter { range.contains($0.mastery) }.count, color)
        }
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Group {
                if vm.isLoading {
                    ProgressView("Loading...")
                } else if problems.isEmpty {
                    ZStack {
                        Image("bg-pattern").resizable(resizingMode: .tile).ignoresSafeArea()
                        Image("empty-state").resizable().scaledToFit().padding(32)
                    }
                } else {
                    scrollContent
                }
            }
            .navigationTitle("Summary")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { vm.load() }
            .refreshable {
                await vm.loadAsync()
                await loadActivity()
            }
        }
    }

    private var scrollContent: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Profile card
                profileCard

                // Outcome distribution
                chartCard(title: "Last Outcome") {
                    Chart(outcomeCounts, id: \.label) { item in
                        BarMark(x: .value("Outcome", item.label),
                                y: .value("Count", item.count))
                        .foregroundStyle(item.color)
                        .cornerRadius(6)
                    }
                    .frame(height: 160)
                }

                // Difficulty breakdown
                chartCard(title: "Difficulty") {
                    Chart(difficultyCounts, id: \.label) { item in
                        BarMark(x: .value("Difficulty", item.label),
                                y: .value("Count", item.count))
                        .foregroundStyle(item.color)
                        .cornerRadius(6)
                    }
                    .frame(height: 160)
                }

                // Mastery grade distribution
                chartCard(title: "Mastery Grade") {
                    Chart(gradeDistribution, id: \.grade) { item in
                        BarMark(x: .value("Grade", item.grade),
                                y: .value("Count", item.count))
                        .foregroundStyle(item.color)
                        .cornerRadius(6)
                    }
                    .frame(height: 160)
                }

                chartCard(title: "Daily Activity") {
                    if logs.isEmpty {
                        Text(activityError ?? "No attempts recorded yet.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        ActivityCalendarView(logs: logs)
                    }
                }

                // Source breakdown
                if !sourceCounts.isEmpty {
                    chartCard(title: "Source") {
                        Chart(sourceCounts, id: \.label) { item in
                            BarMark(x: .value("Source", item.label),
                                    y: .value("Count", item.count))
                            .foregroundStyle(Theme.primary)
                            .cornerRadius(6)
                        }
                        .frame(height: 160)
                    }
                }
            }
            .padding(16)
        }
        .scrollContentBackground(.hidden)
        .background(Image("bg-pattern").resizable(resizingMode: .tile).ignoresSafeArea())
        .task { await loadActivity() }
    }

    // MARK: - Profile card

    private var profileCard: some View {
        VStack(spacing: 16) {
            // Avatar + name
            HStack(spacing: 16) {
                Image("avatar")
                    .resizable().scaledToFit()
                    .frame(width: 80, height: 80)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Theme.soft, lineWidth: 3))

                VStack(alignment: .leading, spacing: 4) {
                    Text("Lisa")
                        .font(.title2).fontWeight(.bold)
                    Text("LeetCode Tracker")
                        .font(.caption).foregroundColor(.secondary)
                }
                Spacer()
            }

            // Stats row
            HStack(spacing: 0) {
                statItem(value: "\(totalProblems)", label: "Problems")
                Divider().frame(height: 36)
                statItem(value: "\(totalAttempts)", label: "Attempts")
                Divider().frame(height: 36)
                statItem(value: "\(Int(avgMastery * 100))%", label: "Avg Mastery")
            }
        }
        .padding(16)
        .background(Theme.muted, in: RoundedRectangle(cornerRadius: 14))
    }

    private func statItem(value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3).fontWeight(.bold)
                .foregroundColor(Theme.accent)
            Text(label)
                .font(.caption2).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Chart card

    private func chartCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.subheadline).fontWeight(.semibold)
                .foregroundColor(.secondary)
            content()
        }
        .padding(16)
        .background(Theme.muted, in: RoundedRectangle(cornerRadius: 14))
    }

    private func loadActivity() async {
        activityError = nil
        do {
            logs = try await LeetCodeAPIService.fetchLogs(userID: userID)
            CacheService.save(logs, key: CacheService.keyLogs(userID: userID))
        } catch {
            if let cached = CacheService.load([ProblemLog].self, key: CacheService.keyLogs(userID: userID)) {
                logs = cached
            } else {
                activityError = error.localizedDescription
            }
        }
    }
}

private struct DailyActivity: Identifiable {
    let date: Date
    let logs: [ProblemLog]

    var id: Date { date }
    var count: Int { logs.count }
    var good: Int { logs.filter { $0.outcomeEnum == .good }.count }
    var fair: Int { logs.filter { $0.outcomeEnum == .fair }.count }
    var failed: Int { logs.filter { $0.outcomeEnum == .failed }.count }
}

private struct ActivityCalendarView: View {
    let logs: [ProblemLog]

    @State private var selectedDate: Date? = nil

    private let calendar = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 12)
    private let weekdays = ["M", "T", "W", "T", "F", "S", "S"]

    private var days: [DailyActivity] {
        let today = calendar.startOfDay(for: Date())
        let weekday = calendar.component(.weekday, from: today)
        let daysSinceMonday = (weekday + 5) % 7
        let endDate = calendar.date(byAdding: .day, value: 6 - daysSinceMonday, to: today) ?? today
        let startDate = calendar.date(byAdding: .day, value: -83, to: endDate) ?? today

        let grouped = Dictionary(grouping: logs.compactMap { log -> (Date, ProblemLog)? in
            guard let date = log.loggedAtDate else { return nil }
            return (calendar.startOfDay(for: date), log)
        }, by: { $0.0 }).mapValues { $0.map(\.1) }

        return (0..<84).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: startDate) else { return nil }
            return DailyActivity(date: date, logs: grouped[date] ?? [])
        }
    }

    private var displayDays: [DailyActivity] {
        (0..<7).flatMap { weekday in
            (0..<12).compactMap { week in
                days[safe: week * 7 + weekday]
            }
        }
    }

    private var selectedActivity: DailyActivity? {
        guard let selectedDate else {
            return days.last(where: { $0.count > 0 })
        }
        return days.first { calendar.isDate($0.date, inSameDayAs: selectedDate) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 6) {
                VStack(spacing: 4) {
                    ForEach(Array(weekdays.enumerated()), id: \.offset) { _, day in
                        Text(day)
                            .font(.system(size: 9, weight: .medium))
                            .foregroundColor(.secondary)
                            .frame(height: 18)
                    }
                }

                LazyVGrid(columns: columns, spacing: 4) {
                    ForEach(displayDays) { day in
                        ActivityDayCell(
                            activity: day,
                            isSelected: selectedDate.map { calendar.isDate($0, inSameDayAs: day.date) } ?? false
                        )
                        .onTapGesture {
                            selectedDate = day.date
                        }
                    }
                }
            }

            if let activity = selectedActivity {
                ActivityDaySummary(activity: activity)
            }

            HStack(spacing: 12) {
                activityLegend("Good", color: Outcome.good.color)
                activityLegend("Fair", color: Outcome.fair.color)
                activityLegend("Failed", color: Outcome.failed.color)
            }
        }
    }

    private func activityLegend(_ label: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }
}

private extension Array {
    subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

private struct ActivityDayCell: View {
    let activity: DailyActivity
    let isSelected: Bool

    private var background: Color {
        switch activity.count {
        case 0: return Color.secondary.opacity(0.10)
        case 1: return Theme.soft
        case 2: return Theme.primary.opacity(0.55)
        case 3: return Theme.primary.opacity(0.78)
        default: return Theme.accent.opacity(0.90)
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 4)
                .fill(background)
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .strokeBorder(isSelected ? Theme.accent : Color.clear, lineWidth: 2)
                )

            if activity.count > 0 {
                HStack(spacing: 1) {
                    outcomeStrip(count: activity.good, color: Outcome.good.color)
                    outcomeStrip(count: activity.fair, color: Outcome.fair.color)
                    outcomeStrip(count: activity.failed, color: Outcome.failed.color)
                }
                .padding(2)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityLabel(accessibilityText)
    }

    @ViewBuilder
    private func outcomeStrip(count: Int, color: Color) -> some View {
        if count > 0 {
            Capsule()
                .fill(color)
                .frame(maxWidth: .infinity)
        }
    }

    private var accessibilityText: String {
        "\(activity.count) attempts, \(activity.good) good, \(activity.fair) fair, \(activity.failed) failed"
    }
}

private struct ActivityDaySummary: View {
    let activity: DailyActivity

    private var dateText: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: activity.date)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Divider()

            HStack {
                Text(dateText)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Text("\(activity.count) attempt\(activity.count == 1 ? "" : "s")")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(Theme.accent)
            }

            HStack(spacing: 8) {
                outcomePill("Good", count: activity.good, color: Outcome.good.color)
                outcomePill("Fair", count: activity.fair, color: Outcome.fair.color)
                outcomePill("Failed", count: activity.failed, color: Outcome.failed.color)
            }
        }
        .padding(.top, 2)
    }

    private func outcomePill(_ label: String, count: Int, color: Color) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
            Text("\(label) \(count)")
                .font(.caption2)
                .foregroundColor(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }
}
