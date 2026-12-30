import SwiftUI

struct SettingsRootContent: View {
    let routes: [SettingsRoute]

    var body: some View {
        settingsSection("账号", routes: [.platformAccounts])
        settingsSection(
            "浏览与阅读",
            routes: [.home, .explore, .search, .comicList, .comicDetail, .reader]
        )
        settingsSection(
            "内容与数据",
            routes: [.followUpdates, .downloadedComics, .downloads, .history, .readingDurationList, .readingDuration, .storage, .backup]
        )
        #if os(iOS)
        settingsSection(
            "网络与应用",
            routes: [.appDisplay, .appBehavior, .about]
        )
        #elseif os(macOS)
        settingsSection(
            "网络与应用",
            routes: [.macOS, .appDisplay, .appBehavior, .about]
        )
        #else
        settingsSection(
            "网络与应用",
            routes: [.appDisplay, .appBehavior, .about]
        )
        #endif
    }

    @ViewBuilder
    private func settingsSection(_ title: String, routes sectionRoutes: [SettingsRoute]) -> some View {
        let visibleRoutes = sectionRoutes.filter(routes.contains)

        if !visibleRoutes.isEmpty {
            Section(title) {
                ForEach(visibleRoutes) { route in
                    SettingsRouteLink(route: route)
                }
            }
        }
    }
}

struct SettingsRouteLink: View {
    let route: SettingsRoute

    var body: some View {
        NavigationLink {
            SettingsDestinationView(route: route)
        } label: {
            Label(route.title, systemImage: route.systemImage)
        }
    }
}
