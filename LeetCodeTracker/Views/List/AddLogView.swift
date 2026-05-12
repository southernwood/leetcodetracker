import SwiftUI

struct AddLogView: View {
    @Environment(\.dismiss) private var dismiss

    let problemId: String
    var onSave: (ProblemLog) -> Void

    @State private var outcome: Outcome = .good
    @State private var source: ProblemSource? = .review
    @State private var tags: [String] = []
    @State private var newTagInput = ""
    @State private var comment = ""
    @State private var isSaving = false
    @State private var errorMessage: String? = nil

    private let userID = "Lisa"

    var body: some View {
        NavigationStack {
            Form {
                // Outcome
                Section("Outcome") {
                    HStack(spacing: 10) {
                        ForEach(Outcome.allCases) { o in
                            OutcomeButton(
                                outcome: o,
                                isSelected: outcome == o,
                                action: { outcome = o }
                            )
                        }
                    }
                    .padding(.vertical, 4)
                }

                // Source
                Section("Source") {
                    Picker("Source", selection: $source) {
                        Text("None").tag(Optional<ProblemSource>.none)
                        ForEach(ProblemSource.allCases) { s in
                            Label(s.rawValue, systemImage: s.icon).tag(Optional(s))
                        }
                    }
                    .pickerStyle(.menu)
                }

                // Tags
                Section("Tags") {
                    if !tags.isEmpty {
                        EditableTagsView(tags: $tags).padding(.vertical, 4)
                    }
                    HStack {
                        TextField("Add a tag", text: $newTagInput)
                            .onSubmit { commitTag() }
                        if !newTagInput.trimmingCharacters(in: .whitespaces).isEmpty {
                            Button("Add") { commitTag() }.font(.subheadline)
                        }
                    }
                }

                // Comment
                Section("Comments") {
                    TextEditor(text: $comment)
                        .frame(minHeight: 80)
                }

                if let error = errorMessage {
                    Section {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Add Attempt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color(hex: "#FFD6E4"), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    if isSaving {
                        ProgressView().scaleEffect(0.8)
                    } else {
                        Button("Save") { Task { await save() } }
                            .fontWeight(.semibold)
                    }
                }
            }
        }
    }

    private func commitTag() {
        let tag = newTagInput.trimmingCharacters(in: .whitespaces)
        guard !tag.isEmpty, !tags.contains(tag) else { newTagInput = ""; return }
        tags.append(tag)
        newTagInput = ""
    }

    private func save() async {
        isSaving = true
        errorMessage = nil
        do {
            let log = try await LeetCodeAPIService.addLog(
                userID: userID,
                problemID: problemId,
                outcome: outcome.rawValue,
                source: source?.rawValue,
                comment: comment.isEmpty ? nil : comment,
                tags: tags
            )
            onSave(log)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
        isSaving = false
    }
}
