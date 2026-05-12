import SwiftUI

struct DashedDivider: View {
    var color: Color = Theme.primary.opacity(0.35)
    var dash: [CGFloat] = [5, 4]

    var body: some View {
        GeometryReader { geo in
            Path { path in
                path.move(to: CGPoint(x: 0, y: 0))
                path.addLine(to: CGPoint(x: geo.size.width, y: 0))
            }
            .stroke(color, style: StrokeStyle(lineWidth: 1, dash: dash))
        }
        .frame(height: 1)
    }
}
