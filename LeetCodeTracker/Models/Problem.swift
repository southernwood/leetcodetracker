import SwiftUI

enum Difficulty: String, Codable, CaseIterable, Identifiable {
    case easy = "Easy"
    case medium = "Medium"
    case hard = "Hard"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .easy:   return .green
        case .medium: return .orange
        case .hard:   return .red
        }
    }
}

struct Problem: Identifiable, Codable {
    var id: UUID = UUID()
    var number: String = ""
    var title: String = ""
    var difficulty: Difficulty = .medium
    var tags: [String] = []
    var isSolved: Bool = false
    var solvedDate: Date?
    var comment: String = ""
    var lastReviewedDate: Date?
}
