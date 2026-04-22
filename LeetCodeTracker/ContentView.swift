import SwiftUI

struct ContentView: View {
    @StateObject private var store = ProblemStore()

    var body: some View {
        TabView {
            ProblemsView()
                .tabItem { Label("Problems", systemImage: "list.bullet") }
            ReviewView()
                .tabItem { Label("Review", systemImage: "clock.arrow.circlepath") }
        }
        .environmentObject(store)
    }
}
