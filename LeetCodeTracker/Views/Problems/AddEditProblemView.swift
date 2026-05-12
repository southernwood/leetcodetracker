import SwiftUI

enum ProblemFormMode {
    case add
    case edit(Problem)
}

struct AddEditProblemView: View {
    @Environment(\.dismiss) private var dismiss

    let mode: ProblemFormMode

    // Problem fields
    @State private var number = ""
    @State private var title = ""
    @State private var difficulty: Difficulty = .medium
    @State private var tags: [String] = []
    @State private var newTagInput = ""
    @State private var comment = ""
    @State private var outcome: Outcome? = nil
    @State private var source: ProblemSource? = nil

    // Fetch state (add mode only)
    @State private var isFetching = false
    @State private var fetchError: String? = nil
    @State private var fetchedSuccessfully = false

    // Save state
    @State private var isSaving = false
    @State private var saveError: String? = nil

    private let userID = "Lisa"

    private var isEditing: Bool {
        if case .edit = mode { return true }
        return false
    }

    private var isFormValid: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty && outcome != nil
    }

    init(mode: ProblemFormMode) {
        self.mode = mode
        if case .edit(let p) = mode {
            _number     = State(initialValue: p.number)
            _title      = State(initialValue: p.title)
            _difficulty = State(initialValue: p.difficulty)
            _tags       = State(initialValue: p.tags)
            _comment    = State(initialValue: p.comment)
            _outcome    = State(initialValue: p.outcome)
            _source     = State(initialValue: p.source)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                problemInfoSection
                tagsSection
                outcomeSection
                sourceSection
                commentsSection
                if let error = saveError {
                    Section {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Problem" : "Add Problem")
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
                        Button(isEditing ? "Save" : "Add") { Task { await save() } }
                            .fontWeight(.semibold)
                            .disabled(!isFormValid)
                    }
                }
            }
        }
    }

    // MARK: - Sections

    private var problemInfoSection: some View {
        Section {
            // Number + fetch
            HStack(spacing: 6) {
                Text("#").foregroundColor(.secondary)
                TextField("Number", text: $number)
                    .keyboardType(.numberPad)
                    .onChange(of: number) {
                        fetchError = nil
                        fetchedSuccessfully = false
                    }
                if !isEditing {
                    Spacer()
                    fetchButton
                }
            }

            if let error = fetchError {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundColor(.red)
            }

            // Title
            HStack {
                TextField("Title", text: $title)
                if fetchedSuccessfully {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.caption)
                }
            }

            // Difficulty
            VStack(alignment: .leading, spacing: 6) {
                Text("Difficulty")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Picker("Difficulty", selection: $difficulty) {
                    ForEach(Difficulty.allCases) { diff in
                        Text(diff.rawValue).tag(diff)
                    }
                }
                .pickerStyle(.segmented)
            }
        } header: {
            Text("Problem Info")
        } footer: {
            if !isEditing {
                Text("Enter a problem number and tap Fetch to auto-fill.")
            }
        }
    }

    private var tagsSection: some View {
        Section("Tags") {
            // Existing tag chips
            if !tags.isEmpty {
                EditableTagsView(tags: $tags)
                    .padding(.vertical, 4)
            }

            // Add tag input
            HStack {
                TextField("Add a tag", text: $newTagInput)
                    .onSubmit { commitNewTag() }
                if !newTagInput.trimmingCharacters(in: .whitespaces).isEmpty {
                    Button("Add") { commitNewTag() }
                        .font(.subheadline)
                }
            }
        }
    }

    private var outcomeSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    ForEach(Outcome.allCases) { o in
                        OutcomeButton(
                            outcome: o,
                            isSelected: outcome == o,
                            action: { outcome = (outcome == o) ? nil : o }
                        )
                    }
                }
            }
            .padding(.vertical, 4)
        } header: {
            HStack {
                Text("Outcome")
                Text("Required")
                    .font(.caption2)
                    .foregroundColor(.white)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(Color.red.opacity(0.75))
                    .clipShape(Capsule())
            }
        } footer: {
            if outcome == nil {
                Text("Please select an outcome to save.")
                    .foregroundColor(.red)
            }
        }
    }

    private var sourceSection: some View {
        Section("Source") {
            Picker("Source", selection: $source) {
                Text("None").tag(Optional<ProblemSource>.none)
                ForEach(ProblemSource.allCases) { s in
                    Label(s.rawValue, systemImage: s.icon).tag(Optional(s))
                }
            }
            .pickerStyle(.menu)
        }
    }

    private var commentsSection: some View {
        Section("Comments") {
            TextEditor(text: $comment)
                .frame(minHeight: 80)
        }
    }

    // MARK: - Fetch button

    @ViewBuilder
    private var fetchButton: some View {
        if isFetching {
            ProgressView().scaleEffect(0.8)
        } else {
            Button {
                Task { await fetchProblem() }
            } label: {
                Text("Fetch").font(.subheadline).fontWeight(.medium)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            .disabled(number.trimmingCharacters(in: .whitespaces).isEmpty)
        }
    }

    // MARK: - Helpers

    private func commitNewTag() {
        let tag = newTagInput.trimmingCharacters(in: .whitespaces)
        guard !tag.isEmpty, !tags.contains(tag) else {
            newTagInput = ""
            return
        }
        tags.append(tag)
        newTagInput = ""
    }

    // MARK: - Fetch

    private func fetchProblem() async {
        let id = number.trimmingCharacters(in: .whitespaces)
        guard !id.isEmpty else { return }

        isFetching = true
        fetchError = nil
        fetchedSuccessfully = false

        do {
            let result = try await LeetCodeAPIService.fetchProblem(frontendId: id)
            title = result.title
            print("Fetched difficulty raw: \(result.difficulty ?? "nil")")
            if let raw = result.difficulty?
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .capitalized,
                let diff = Difficulty(rawValue: raw) {
                    difficulty = diff
            }
            if let fetched = result.topicTags, !fetched.isEmpty {
                tags = fetched.map(\.name)
            }
            fetchedSuccessfully = true
        } catch {
            fetchError = error.localizedDescription
        }

        isFetching = false
    }

    // MARK: - Save

    private func save() async {
        guard let outcome else { return }
        isSaving = true
        saveError = nil
        do {
            try await LeetCodeAPIService.addLog(
                userID: userID,
                problemID: number.trimmingCharacters(in: .whitespaces),
                outcome: outcome.rawValue,
                source: source?.rawValue,
                comment: comment.isEmpty ? nil : comment,
                tags: tags
            )
            dismiss()
        } catch {
            saveError = error.localizedDescription
        }
        isSaving = false
    }
}

// MARK: - Editable tag chips

struct EditableTagsView: View {
    @Binding var tags: [String]

    var body: some View {
        // Wrapping layout (iOS 16+)
        FlowLayout(spacing: 6) {
            ForEach(tags, id: \.self) { tag in
                HStack(spacing: 3) {
                    Text(tag)
                        .font(.caption)
                    Button {
                        tags.removeAll { $0 == tag }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.caption2)
                            .fontWeight(.bold)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.blue.opacity(0.1))
                .foregroundColor(.blue)
                .clipShape(Capsule())
            }
        }
    }
}

// MARK: - Flow layout (wraps chips to next line)

struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        let height = rows.map { $0.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0 }
                         .reduce(0) { $0 + $1 + spacing } - spacing
        return CGSize(width: proposal.width ?? 0, height: max(height, 0))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = computeRows(proposal: ProposedViewSize(bounds.size), subviews: subviews)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX
            let rowHeight = row.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0
            for subview in row {
                let size = subview.sizeThatFits(.unspecified)
                subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += rowHeight + spacing
        }
    }

    private func computeRows(proposal: ProposedViewSize, subviews: Subviews) -> [[LayoutSubview]] {
        var rows: [[LayoutSubview]] = [[]]
        var rowWidth: CGFloat = 0
        let maxWidth = proposal.width ?? .infinity

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if rowWidth + size.width > maxWidth, !rows[rows.count - 1].isEmpty {
                rows.append([])
                rowWidth = 0
            }
            rows[rows.count - 1].append(subview)
            rowWidth += size.width + spacing
        }
        return rows
    }
}

// MARK: - Outcome button

struct OutcomeButton: View {
    let outcome: Outcome
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(outcome.icon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 18, height: 18)
                Text(outcome.rawValue)
                    .fontWeight(.medium)
            }
            .font(.subheadline)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background(isSelected ? outcome.color : outcome.color.opacity(0.08))
            .foregroundColor(isSelected ? .white : outcome.color)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(outcome.color.opacity(isSelected ? 0 : 0.3), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
