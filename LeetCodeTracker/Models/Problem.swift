import SwiftUI

// MARK: - Difficulty

enum Difficulty: String, Codable, CaseIterable, Identifiable {
    case easy   = "Easy"
    case medium = "Medium"
    case hard   = "Hard"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .easy:   return .green
        case .medium: return .orange
        case .hard:   return .red
        }
    }
}

// MARK: - Outcome

enum Outcome: String, Codable, CaseIterable, Identifiable {
    case good   = "Good"
    case fair   = "Fair"
    case failed = "Failed"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .good:   return .green
        case .fair:   return .orange
        case .failed: return .red
        }
    }

    var icon: String {
        switch self {
        case .good:   return "checkmark.circle.fill"
        case .fair:   return "minus.circle.fill"
        case .failed: return "xmark.circle.fill"
        }
    }
}

// MARK: - Source

enum ProblemSource: String, Codable, CaseIterable, Identifiable {
    case review         = "Review"
    case studyPlan      = "Study Plan"
    case dailyChallenge = "Daily Challenge"
    case random         = "Random"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .review:         return "clock.arrow.circlepath"
        case .studyPlan:      return "list.bullet.clipboard"
        case .dailyChallenge: return "calendar"
        case .random:         return "shuffle"
        }
    }

    var shortName: String {
        switch self {
        case .review:         return "Review"
        case .studyPlan:      return "Study Plan"
        case .dailyChallenge: return "Challenge"
        case .random:         return "Random"
        }
    }
}

// MARK: - Mastery grade

enum MasteryGrade: String {
    case a = "A"
    case b = "B"
    case c = "C"
    case d = "D"
    case f = "F"

    init(mastery: Double) {
        switch mastery {
        case 0.90...: self = .a
        case 0.75..<0.90: self = .b
        case 0.60..<0.75: self = .c
        case 0.40..<0.60: self = .d
        default: self = .f
        }
    }

    var color: Color {
        switch self {
        case .a: return Color(red: 0.05, green: 0.65, blue: 0.25) // vivid emerald
        case .b: return Color(red: 0.05, green: 0.55, blue: 0.75) // strong teal-blue
        case .c: return Color(red: 0.95, green: 0.70, blue: 0.05) // rich amber
        case .d: return Color(red: 0.95, green: 0.40, blue: 0.05) // burnt orange
        case .f: return Color(red: 0.85, green: 0.10, blue: 0.10) // deep crimson
        }
    }
}

// MARK: - Problem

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
    var outcome: Outcome?
    var source: ProblemSource?
}
