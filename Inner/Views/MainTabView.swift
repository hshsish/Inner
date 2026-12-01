import SwiftUI
import UIKit

struct MainTabView: View {
    private let container: AppContainer
    @State private var todayRootID = UUID()

    init(container: AppContainer) {
        self.container = container
        Self.configureTabBarAppearance()
    }

    /// Applies fixed tab item colors in both light and dark appearances.
    private static func configureTabBarAppearance() {
        let indigo = UIColor(
            red: 0.31,
            green: 0.27,
            blue: 0.82,
            alpha: 1
        )
        // Intentionally not dynamic: unselected icons stay blue in both themes.
        let unselectedBlue = UIColor(
            red: 0.38,
            green: 0.52,
            blue: 0.82,
            alpha: 1
        )

        let background = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.08, green: 0.08, blue: 0.12, alpha: 1)
                : UIColor(red: 0.96, green: 0.98, blue: 1.0, alpha: 1)
        }

        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = background
        appearance.backgroundEffect = nil
        appearance.shadowColor = UIColor(
            red: 0.48,
            green: 0.56,
            blue: 0.78,
            alpha: 0.16
        )

        let itemAppearance = UITabBarItemAppearance()
        itemAppearance.normal.iconColor = unselectedBlue
        itemAppearance.normal.titleTextAttributes = [
            .foregroundColor: unselectedBlue
        ]
        itemAppearance.selected.iconColor = indigo
        itemAppearance.selected.titleTextAttributes = [
            .foregroundColor: indigo
        ]

        // Apply the same item appearance to every supported tab layout.
        appearance.stackedLayoutAppearance = itemAppearance
        appearance.inlineLayoutAppearance = itemAppearance
        appearance.compactInlineLayoutAppearance = itemAppearance

        let tabBar = UITabBar.appearance()
        tabBar.tintColor = indigo
        tabBar.unselectedItemTintColor = unselectedBlue
        tabBar.standardAppearance = appearance
        tabBar.scrollEdgeAppearance = appearance

        // Also configure item title colors at the appearance-proxy level.
        let item = UITabBarItem.appearance()
        item.setTitleTextAttributes(
            [.foregroundColor: unselectedBlue],
            for: .normal
        )
        item.setTitleTextAttributes(
            [.foregroundColor: indigo],
            for: .selected
        )
    }

    var body: some View {
        TabView(selection: tabSelection) {
            TodayView(container: container)
                .id(todayRootID)
                .tabItem { Label("Today", systemImage: "house.fill") }
                .tag(AppRoute.today)

            HistoryView(container: container)
                .tabItem { Label("History", systemImage: "chart.xyaxis.line") }
                .tag(AppRoute.history)

            InsightsView(container: container)
                .tabItem { Label("Insights", systemImage: "sparkles") }
                .tag(AppRoute.insights)

            JournalView(container: container)
                .tabItem { Label("Journal", systemImage: "leaf.fill") }
                .tag(AppRoute.journal)

            SettingsView(container: container)
                .tabItem { Label("Settings", systemImage: "slider.horizontal.3") }
                .tag(AppRoute.settings)
        }
        .tint(Color(red: 0.31, green: 0.27, blue: 0.82))
        .toolbarColorScheme(.light, for: .tabBar)
        .toolbarBackground(
            Color(red: 0.96, green: 0.98, blue: 1.0),
            for: .tabBar
        )
        .toolbarBackground(.visible, for: .tabBar)
        .onAppear {
            Self.configureTabBarAppearance()
        }
        .onChange(of: container.router.route) { oldRoute, newRoute in
            // Recreate Today when returning from another tab so its NavigationStack
            // cannot retain a previously pushed detail screen.
            if oldRoute != .today && newRoute == .today {
                todayRootID = UUID()
            }
        }
    }

    private var tabSelection: Binding<AppRoute> {
        Binding(
            get: { container.router.route },
            set: { container.router.show($0) }
        )
    }
}
