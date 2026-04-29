import SwiftUI

struct GradeBadge: View {
    let mastery: Double

    private var grade: MasteryGrade { MasteryGrade(mastery: mastery) }

    var body: some View {
        Text(grade.rawValue)
            .font(.custom("FrederickatheGreat-Regular", size: 26))
            .foregroundColor(grade.color)
            .shadow(color: grade.color.opacity(0.5), radius: 1, x: 0.5, y: 0.5)
            .frame(width: 34, height: 34)
            .background(grade.color.opacity(0.08))
            .clipShape(Circle())
    }
}
