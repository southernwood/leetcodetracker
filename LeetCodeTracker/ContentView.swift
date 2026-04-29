import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            ListView()
                .tabItem { Label("List", systemImage: "list.bullet") }
            ReviewView()
                .tabItem { Label("Review", systemImage: "clock.arrow.circlepath") }
            FavoritesView()
                .tabItem { Label("Favorites", systemImage: "heart.fill") }
        }
    }
}
