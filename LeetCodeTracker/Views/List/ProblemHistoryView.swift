import SwiftUI

struct ProblemHistoryView: View {
    let problemId: String
    let title: String
    let difficulty: String?
    let tags: [String]

    @State private var logs: [ProblemLog] = []
    @State private var isLoading = false
    @State private var errorMessage: String? = nil
    @State private var editingLog: ProblemLog? = nil
    @State private var showingAddLog = false
    @State private var isFavorite = false

    private let userID = "Lisa"
    private var difficultyEnum: Difficulty? { difficulty.flatMap { Difficulty(rawValue: $0) } }

    private var computedMastery: Double {
        guard !logs.isEmpty else { return 0.0 }
        let halfLife = 30.0
        let ln2 = Darwin.log(2.0)
        let scores: [String: Double] = ["Good": 1.0, "Fair": 0.5, "Failed": 0.0]
        let now = Date()
        var weightedSum = 0.0
        var totalWeight = 0.0
        for entry in logs {
            guard let date = entry.loggedAtDate else { continue }
            let daysAgo = now.timeIntervalSince(date) / 86400
            let weight = exp(-daysAgo * ln2 / halfLife)
            weightedSum += (scores[entry.outcome] ?? 0.0) * weight
            totalWeight += weight
        }
        return totalWeight > 0 ? min(1.0, weightedSum / totalWeight) : 0.0
    }

    var body: some View {
        Group {
            if isLoading {
                ProgressView("Loading history...")
            } else if let error = errorMessage {
                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 40))
                        .foregroundColor(.orange)
                    Text(error).font(.caption).foregroundColor(.secondary)
                    Button("Retry") { Task { await load() } }
                        .buttonStyle(.borderedProminent)
                }
                .padding()
            } else {
                list
            }
        }
        .navigationTitle("#\(problemId) \(title)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 4) {
                    Button {
                        Task { await toggleFavorite() }
                    } label: {
                        Image(systemName: isFavorite ? "heart.fill" : "heart")
                            .foregroundColor(isFavorite ? .red : .secondary)
                    }
                    Button {
                        showingAddLog = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
        }
        .onAppear { Task { await load(); await loadFavoriteStatus() } }
        .sheet(item: $editingLog) { log in
            EditLogView(log: log) { updated in
                if let idx = logs.firstIndex(where: { $0.id == updated.id }) {
                    logs[idx] = updated
                }
            }
        }
        .sheet(isPresented: $showingAddLog) {
            AddLogView(problemId: problemId) { newLog in
                logs.insert(newLog, at: 0)
            }
        }
    }

    // MARK: - List

    private var list: some View {
        List {
            Section {
                HStack {
                    if let diff = difficultyEnum {
                        DifficultyBadge(difficulty: diff)
                    }
                    Spacer()
                    Text("\(logs.count) attempt\(logs.count == 1 ? "" : "s")")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                if !tags.isEmpty {
                    TagsScrollView(tags: tags).padding(.vertical, 2)
                }
                if !logs.isEmpty {
                    HStack(spacing: 10) {
                        GradeBadge(mastery: computedMastery)
                        MasteryBar(mastery: computedMastery)
                    }
                    .padding(.vertical, 2)
                }
            }

            Section("History") {
                if logs.isEmpty {
                    Text("No attempts recorded.").foregroundColor(.secondary)
                } else {
                    ForEach(logs) { log in
                        LogEntryRow(log: log)
                            .contentShape(Rectangle())
                            .onTapGesture { editingLog = log }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    Task { await deleteLog(log) }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    // MARK: - Actions

    private func load() async {
        isLoading = true
        errorMessage = nil
        do {
            logs = try await LeetCodeAPIService.fetchProblemHistory(
                userID: userID,
                problemID: problemId
            )
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func loadFavoriteStatus() async {
        do {
            isFavorite = try await LeetCodeAPIService.fetchIsFavorite(userID: userID, problemID: problemId)
        } catch { }
    }

    private func toggleFavorite() async {
        let newValue = !isFavorite
        isFavorite = newValue   // optimistic update
        do {
            if newValue {
                try await LeetCodeAPIService.addFavorite(userID: userID, problemID: problemId)
            } else {
                try await LeetCodeAPIService.removeFavorite(userID: userID, problemID: problemId)
            }
        } catch {
            isFavorite = !newValue  // revert on failure
        }
    }

    private func deleteLog(_ log: ProblemLog) async {
        do {
            try await LeetCodeAPIService.deleteLog(id: log.id)
            logs.removeAll { $0.id == log.id }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Log entry row

struct LogEntryRow: View {
    let log: ProblemLog

    private var dateText: String {
        guard let date = log.loggedAtDate else { return log.loggedAt }
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .full
        return f.localizedString(for: date, relativeTo: Date())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                if let outcome = log.outcomeEnum {
                    Label(outcome.rawValue, systemImage: outcome.icon)
                        .font(.subheadline).fontWeight(.semibold)
                        .foregroundColor(outcome.color)
                }
                Spacer()
                HStack(spacing: 4) {
                    Text(dateText)
                    Image(systemName: "chevron.right")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }

            if let source = log.sourceEnum {
                Label(source.rawValue, systemImage: source.icon)
                    .font(.caption).foregroundColor(.secondary)
            }

            if !log.tags.isEmpty {
                TagsScrollView(tags: log.tags)
            }

            if let comment = log.comment, !comment.isEmpty {
                Text(comment)
                    .font(.caption).foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 4)
    }
}
