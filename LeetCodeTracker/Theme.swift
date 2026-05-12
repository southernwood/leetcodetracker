import SwiftUI

enum Theme {
    // MARK: - Core palette
    static let accent      = Color(hex: "#E75480")  // deep pink — buttons, links, active tints
    static let primary     = Color(hex: "#F48BAB")  // medium pink — badges, highlights
    static let soft        = Color(hex: "#FFD6E4")  // baby pink — backgrounds, fills
    static let muted       = Color.white             // list card backgrounds

    // MARK: - Semantic
    static let good        = Color(hex: "#D44C7A")  // pink-red
    static let fair        = Color(hex: "#E8956D")  // peachy orange
    static let failed      = Color(hex: "#C0486A")  // darker rose

    // MARK: - Grade
    static let gradeA      = Color(hex: "#C0395F")  // deep rose
    static let gradeB      = Color(hex: "#D4608A")  // medium pink
    static let gradeC      = Color(hex: "#E8956D")  // peachy
    static let gradeD      = Color(hex: "#D4845A")  // warm peach
    static let gradeF      = Color(hex: "#B03060")  // dark magenta
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255
        let g = Double((int >> 8)  & 0xFF) / 255
        let b = Double(int & 0xFF)         / 255
        self.init(red: r, green: g, blue: b)
    }
}
