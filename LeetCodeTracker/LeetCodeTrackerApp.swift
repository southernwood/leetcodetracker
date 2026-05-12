import SwiftUI

@main
struct LeetCodeTrackerApp: App {
    init() {
        applyAppearance()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }

    private func applyAppearance() {
        let pink = UIColor(Color(hex: "#FFD6E4"))
        let titleAttrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: UIColor(Color(hex: "#C0395F")),
            .font: UIFont.systemFont(ofSize: 17, weight: .semibold)
        ]

        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithOpaqueBackground()
        navAppearance.backgroundColor = .white   // white base so Menu blur samples white

        if let img = UIImage(named: "nav-bg") {
            let laceCapPt: CGFloat = 87
            let resizable = img.resizableImage(
                withCapInsets: UIEdgeInsets(top: 0, left: 0, bottom: laceCapPt, right: 0),
                resizingMode: .stretch
            )
            navAppearance.backgroundImage = resizable
        }

        navAppearance.titleTextAttributes = titleAttrs
        navAppearance.shadowColor = .clear

        UINavigationBar.appearance().standardAppearance   = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
        UINavigationBar.appearance().compactAppearance    = navAppearance
        UINavigationBar.appearance().tintColor = UIColor(Color(hex: "#E75480"))

        // Tab bar
        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithTransparentBackground()
        if let tabBg = UIImage(named: "tabbar-bg") {
            tabAppearance.backgroundImage = tabBg
        }
        tabAppearance.backgroundColor = .clear
        tabAppearance.shadowColor = .clear
        let itemAppearance = UITabBarItemAppearance()
        itemAppearance.normal.iconColor    = UIColor(Color(hex: "#E75480").opacity(0.5))
        itemAppearance.normal.titleTextAttributes   = [.foregroundColor: UIColor(Color(hex: "#E75480").opacity(0.5))]
        itemAppearance.selected.iconColor  = UIColor(Color(hex: "#C0395F"))
        itemAppearance.selected.titleTextAttributes = [.foregroundColor: UIColor(Color(hex: "#C0395F"))]
        tabAppearance.stackedLayoutAppearance = itemAppearance
        UITabBar.appearance().standardAppearance   = tabAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabAppearance

    }
}
