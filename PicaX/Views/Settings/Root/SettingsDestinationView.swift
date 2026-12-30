import SwiftUI

struct SettingsDestinationView: View {
    let route: SettingsRoute

    @ViewBuilder
    var body: some View {
        switch route {
        case .platformAccounts:
            PlatformAccountsSettingsView()
        case .home:
            HomeSettingsView()
        case .explore:
            ExploreSettingsView()
        case .search:
            SearchSettingsView()
        case .comicList:
            ComicListSettingsView()
        case .comicDetail:
            ComicDetailSettingsView()
        case .reader:
            ReaderSettingsView()
        case .downloads:
            DownloadSettingsView()
        case .history:
            ReadingHistoryListPage(service: ComicContentService())
        case .readingDuration:
            ReadingDurationSettingsView()
        case .followUpdates:
            FollowUpdatesPage(service: ComicContentService())
        case .downloadedComics:
            DownloadListPage(service: ComicContentService())
        case .readingDurationList:
            ReadingDurationListPage(service: ComicContentService())
        case .blockingKeywords:
            BlockingKeywordSettingsView()
        case .storage:
            StorageManagementView()
        case .backup:
            BackupSettingsView()
        case .appDisplay:
            AppDisplaySettingsView()
        case .appBehavior:
            AppBehaviorSettingsView()
        #if os(iOS)
        case .watchConnectivity:
            WatchConnectivitySettingsView()
        #endif
        #if os(macOS)
        case .macOS:
            MacOSPreferencesSettingsView()
        #endif
        case .network:
            NetworkSettingsView()
        case .about:
            AboutSettingsView()
        }
    }
}
