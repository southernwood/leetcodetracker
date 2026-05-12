import SwiftUI

struct ProblemDetailView: View {
    @EnvironmentObject var store: ProblemStore
    let problemID: UUID
    @State private var showingEdit = false

    private var problem: Problem? {
        store.problems.first { $0.id == problemID }
    }

    var body: some View {
        Group {
            if let problem {
                content(for: problem)
            } else {
                ContentUnavailableView("Problem Not Found", systemImage: "questionmark.circle")
            }
        }
        .sheet(isPresented: $showingEdit) {
            if let problem {
                AddEditProblemView(mode: .edit(problem))
            }
        }
    }

    @ViewBuilder
    private func content(for problem: Problem) -> some View {
        List {
            Section {
                HStack {
                    if !problem.number.isEmpty {
                        Text("Problem #\(problem.number)")
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    DifficultyBadge(difficulty: problem.difficulty)
                }

                Toggle("Solved", isOn: solvedBinding(for: problem))

                if let date = problem.solvedDate {
                    HStack {
                        Text("Solved on")
                        Spacer()
                        Text(date, style: .date)
                            .foregroundColor(.secondary)
                    }
                }

                if let date = problem.lastReviewedDate {
                    HStack {
                        Text("Last reviewed")
                        Spacer()
                        Text(date, style: .date)
                            .foregroundColor(.secondary)
                    }
                }
            }

            if let outcome = problem.outcome {
                Section("Outcome") {
                    Label {
                        Text(outcome.rawValue)
                            .foregroundColor(outcome.color)
                            .fontWeight(.medium)
                    } icon: {
                        Image(outcome.icon)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 18, height: 18)
                    }
                }
            }

            if let source = problem.source {
                Section("Source") {
                    Label {
                        Text(source.rawValue).foregroundColor(.secondary)
                    } icon: {
                        Image(source.icon)
                            .resizable().scaledToFit()
                            .frame(width: 32, height: 32)
                    }
                }
            }

            if !problem.tags.isEmpty {
                Section("Tags") {
                    TagsScrollView(tags: problem.tags)
                        .padding(.vertical, 4)
                }
            }

            if !problem.comment.isEmpty {
                Section("Comments") {
                    Text(problem.comment)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(problem.title)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Edit") { showingEdit = true }
            }
        }
    }

    private func solvedBinding(for problem: Problem) -> Binding<Bool> {
        Binding(
            get: { problem.isSolved },
            set: { newValue in
                var updated = problem
                updated.isSolved = newValue
                if newValue, updated.solvedDate == nil {
                    updated.solvedDate = Date()
                }
                store.update(updated)
            }
        )
    }
}
