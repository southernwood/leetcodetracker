import SwiftUI

enum ProblemFormMode {
    case add
    case edit(Problem)
}

struct AddEditProblemView: View {
    @EnvironmentObject var store: ProblemStore
    @Environment(\.dismiss) private var dismiss

    let mode: ProblemFormMode

    @State private var number = ""
    @State private var title = ""
    @State private var difficulty: Difficulty = .medium
    @State private var tagsInput = ""
    @State private var isSolved = false
    @State private var comment = ""

    private var isEditing: Bool {
        if case .edit = mode { return true }
        return false
    }

    private var isFormValid: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private var parsedTags: [String] {
        tagsInput
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    init(mode: ProblemFormMode) {
        self.mode = mode
        if case .edit(let problem) = mode {
            _number = State(initialValue: problem.number)
            _title = State(initialValue: problem.title)
            _difficulty = State(initialValue: problem.difficulty)
            _tagsInput = State(initialValue: problem.tags.joined(separator: ", "))
            _isSolved = State(initialValue: problem.isSolved)
            _comment = State(initialValue: problem.comment)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Problem Info") {
                    HStack {
                        Text("#").foregroundColor(.secondary)
                        TextField("Number (optional)", text: $number)
                            .keyboardType(.numberPad)
                    }
                    TextField("Title", text: $title)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Difficulty").font(.subheadline).foregroundColor(.secondary)
                        Picker("Difficulty", selection: $difficulty) {
                            ForEach(Difficulty.allCases) { diff in
                                Text(diff.rawValue).tag(diff)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                }

                Section {
                    TextField("e.g. Array, Hash Table, DP", text: $tagsInput)
                    if !parsedTags.isEmpty {
                        TagsScrollView(tags: parsedTags).padding(.vertical, 2)
                    }
                } header: {
                    Text("Tags")
                } footer: {
                    Text("Separate tags with commas")
                }

                Section("Status") {
                    Toggle("Mark as Solved", isOn: $isSolved)
                }

                Section("Notes") {
                    TextEditor(text: $comment)
                        .frame(minHeight: 100)
                }
            }
            .navigationTitle(isEditing ? "Edit Problem" : "Add Problem")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(isEditing ? "Save" : "Add") { save() }
                        .fontWeight(.semibold)
                        .disabled(!isFormValid)
                }
            }
        }
    }

    private func save() {
        switch mode {
        case .add:
            var problem = Problem()
            problem.number = number.trimmingCharacters(in: .whitespaces)
            problem.title = title.trimmingCharacters(in: .whitespaces)
            problem.difficulty = difficulty
            problem.tags = parsedTags
            problem.isSolved = isSolved
            problem.solvedDate = isSolved ? Date() : nil
            problem.comment = comment
            store.add(problem)

        case .edit(let original):
            var updated = original
            updated.number = number.trimmingCharacters(in: .whitespaces)
            updated.title = title.trimmingCharacters(in: .whitespaces)
            updated.difficulty = difficulty
            updated.tags = parsedTags
            updated.isSolved = isSolved
            if isSolved, original.solvedDate == nil {
                updated.solvedDate = Date()
            }
            updated.comment = comment
            store.update(updated)
        }
        dismiss()
    }
}
