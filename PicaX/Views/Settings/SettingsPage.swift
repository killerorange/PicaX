import SwiftUI

struct SettingsPage: View {
    @ObservedObject private var simplifiedSettings = ZestSimplifiedSettings.shared
    // Hidden entries (code kept for possible restore): network/proxy,
    // keyword blocking, Watch connectivity.
    private static var hiddenRoutes: Set<SettingsRoute> {
        var routes: Set<SettingsRoute> = [.network, .blockingKeywords, .home, .followUpdates, .downloads, .readingDuration]
        #if os(iOS)
        routes.insert(.watchConnectivity)
        #endif
        return routes
    }

    @State private var searchText = ""

    private var normalizedSearchText: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var matchingRoutes: [SettingsRoute] {
        SettingsRoute.allCases.filter { !Self.hiddenRoutes.contains($0) && $0.matches(normalizedSearchText) }
    }

    private let hidesTabBar: Bool

    init(searchText: String = "", hidesTabBar: Bool = true) {
        _searchText = State(initialValue: searchText)
        self.hidesTabBar = hidesTabBar
    }

    var body: some View {
        List {
            if matchingRoutes.isEmpty {
                Section {
                    ContentUnavailableView(
                        "没有找到设置",
                        systemImage: "magnifyingglass",
                        description: Text("换个关键词再试。")
                    )
                    .listRowBackground(Color.clear)
                }
            } else {
                SettingsRootContent(routes: matchingRoutes)
            }
        }
        .picaxInsetGroupedListStyle()
        .background(AppColor.groupedBackground)
        .navigationTitle("设置")
        .searchable(
            text: $searchText,
            placement: .picaxNavigationSearch,
            prompt: "搜索设置"
        )
        .picaxHidesTabBar(hidesTabBar)
    }
}

struct SettingsPage_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            PicaxNavigationContainer {
                SettingsPage()
            }
            .previewDisplayName("概览")

            PicaxNavigationContainer {
                SettingsPage(searchText: "阅读")
            }
            .previewDisplayName("搜索结果")
        }
        .environmentObject(PlatformAccountService())
    }
}
