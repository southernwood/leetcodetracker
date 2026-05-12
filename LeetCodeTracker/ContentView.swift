import SwiftUI

extension Notification.Name {
    static let problemAdded = Notification.Name("problemAdded")
}

struct ContentView: View {
    let network = NetworkMonitor.shared
    @State private var selectedTab = 0
    @State private var showingAddProblem = false

    var body: some View {
        ZStack {
            Image("bg-pattern")
                .resizable(resizingMode: .tile)
                .ignoresSafeArea()

            TabView(selection: $selectedTab) {
                ListView()
                    .tabItem { Label("List", image: selectedTab == 0 ? "list-active-icon" : "list-icon") }
                    .tag(0)
                ReviewView()
                    .tabItem { Label("Review", image: selectedTab == 1 ? "review-active-icon" : "review-icon") }
                    .tag(1)
                // Center dummy tab — tapping shows sheet, never actually navigates
                Color.clear
                    .tabItem { Image("main-plus-icon") }
                    .tag(2)
                FavoritesView()
                    .tabItem { Label("Favorites", image: selectedTab == 3 ? "favorite-active-icon" : "favorite-icon") }
                    .tag(3)
                SummaryView()
                    .tabItem { Label("Summary", image: selectedTab == 4 ? "summary-active-icon" : "summary-icon") }
                    .tag(4)
            }
            .tint(Theme.accent)
            .onChange(of: selectedTab) { newTab in
                if newTab == 2 {
                    showingAddProblem = true
                    selectedTab = 0   // snap back to List
                }
            }
        }
        .sheet(isPresented: $showingAddProblem) {
            AddEditProblemView(mode: .add)
                .onDisappear {
                    // Post notification so ListView can reload after adding
                    NotificationCenter.default.post(name: .problemAdded, object: nil)
                }
        }
    }
}
