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
    @State private var isOffline = false
    let network = NetworkMonitor.shared
    @Environment(\.dismiss) private var dismiss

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
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button { dismiss() } label: {
                    Image("back-arrow-icon")
                        .resizable().scaledToFit()
                        .frame(width: 32, height: 32)
                        .shadow(color: .white, radius: 6, x: 0, y: 0)
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 0) {
                    Button {
                        Task { await toggleFavorite() }
                    } label: {
                        Image(isFavorite ? "heart-fill-icon" : "heart-icon")
                            .resizable().scaledToFit()
                            .frame(width: 40, height: 40)
                    }
                    .disabled(isOffline || !network.isConnected)
                    Button {
                        showingAddLog = true
                    } label: {
                        Image("plus-icon")
                            .resizable().scaledToFit()
                            .frame(width: 48, height: 48)
                    }
                    .disabled(isOffline || !network.isConnected)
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
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .center) {
                        if !logs.isEmpty {
                            HStack(spacing: 6) {
                                GradeBadge(mastery: computedMastery)
                                Text("\(Int(computedMastery * 100))%")
                                    .font(.subheadline).fontWeight(.semibold)
                                    .foregroundColor(Theme.accent)
                            }
                        }
                        Spacer()
                        if let diff = difficultyEnum {
                            DifficultyBadge(difficulty: diff)
                        }
                        Text("\(logs.count) attempt\(logs.count == 1 ? "" : "s")")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    if !tags.isEmpty {
                        DashedDivider()
                        TagsScrollView(tags: tags)
                    }
                }
                .padding(.vertical, 8)
                .listRowBackground(Theme.muted)
                .listRowSeparator(.hidden)
            }

            if isOffline {
                HStack { Spacer(); OfflineBanner(); Spacer() }
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }

            Section("History") {
                if logs.isEmpty {
                    Text("No attempts recorded.").foregroundColor(.secondary)
                        .listRowBackground(Theme.muted)
                } else {
                    ForEach(logs) { log in
                        LogEntryRow(log: log)
                            .padding(12)
                            .background(Theme.muted, in: RoundedRectangle(cornerRadius: 14))
                            .contentShape(RoundedRectangle(cornerRadius: 14))
                            .onTapGesture { editingLog = log }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    Task { await deleteLog(log) }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                .disabled(isOffline || !network.isConnected)
                            }
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Image("bg-pattern").resizable(resizingMode: .tile).ignoresSafeArea())
    }

    // MARK: - Actions

    private func load() async {
        isLoading = true
        errorMessage = nil
        do {
            let result = try await LeetCodeAPIService.fetchProblemHistory(
                userID: userID,
                problemID: problemId
            )
            logs = result
            isOffline = false
            CacheService.save(result, key: CacheService.keyHistory(userID: userID, problemID: problemId))
        } catch {
            if let cached = CacheService.load([ProblemLog].self, key: CacheService.keyHistory(userID: userID, problemID: problemId)) {
                logs = cached
                isOffline = true
                errorMessage = nil
            } else {
                errorMessage = error.localizedDescription
            }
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
            HStack(alignment: .center) {
                if let outcome = log.outcomeEnum {
                    Label {
                        Text(outcome.rawValue)
                            .font(.title3).fontWeight(.semibold)
                            .foregroundColor(outcome.color)
                    } icon: {
                        Image(outcome.icon)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 32, height: 32)
                    }
                }
                Spacer()
                HStack(spacing: 6) {
                    if let source = log.sourceEnum {
                        Image(source.icon)
                            .resizable().scaledToFit()
                            .frame(width: 24, height: 24)
                    }
                    Text(dateText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            if !log.tags.isEmpty {
                DashedDivider()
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
