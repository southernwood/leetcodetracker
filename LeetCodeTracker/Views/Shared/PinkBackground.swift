import SwiftUI

/// Wraps any view with a tiled pink checker background and a lace border at the top.
struct PinkBackgroundModifier: ViewModifier {
    func body(content: Content) -> some View {
        ZStack {
            // Tiled checker pattern
            Image("pink-checker")
                .resizable(resizingMode: .tile)
                .ignoresSafeArea()
                .opacity(0.35)

            content
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            Image("lace-border")
                .resizable()
                .frame(maxWidth: .infinity)
                .frame(height: 28)
        }
    }
}

extension View {
    func pinkBackground() -> some View {
        modifier(PinkBackgroundModifier())
    }
}
