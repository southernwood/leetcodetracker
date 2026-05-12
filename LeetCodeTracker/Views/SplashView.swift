import SwiftUI

struct SplashView: View {
    @Binding var isFinished: Bool

    var body: some View {
        Image("launch-screen")
            .resizable()
            .scaledToFill()
            .ignoresSafeArea()
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    isFinished = true
                }
            }
    }
}
