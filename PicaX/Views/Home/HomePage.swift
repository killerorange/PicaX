import SwiftUI
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

struct HomePage: View {
    @EnvironmentObject private var platformAccounts: PlatformAccountService
    @EnvironmentObject private var readingHistory: ReadingHistoryService
    @EnvironmentObject private var readLater: ReadLaterService
    @EnvironmentObject private var readingDuration: ReadingDurationService
    @EnvironmentObject private var downloadService: DownloadService
    @EnvironmentObject private var followUpdates: FollowUpdatesService
    @Environment(\.scenePhase) private var scenePhase

    @AppStorage(ReadingHistoryService.Key.homeLimit) private var historyHomeLimit = 10
    @AppStorage(ReadLaterService.Key.homeLimit) private var readLaterHomeLimit = 10
    @AppStorage(ReadingDurationService.Key.homeLimit) private var readingDurationHomeLimit = 6
    @AppStorage(DownloadSettingsKey.homeLimit) private var downloadHomeLimit = 8
    @AppStorage(HomeSettingsKey.showsHistorySection) private var showsHistorySection = true
    @AppStorage(HomeSettingsKey.showsReadLaterSection) private var showsReadLaterSection = true
    @AppStorage(HomeSettingsKey.showsReadingDurationSection) private var showsReadingDurationSection = true
    @AppStorage(HomeSettingsKey.showsDownloadSection) private var showsDownloadSection = true
    @AppStorage(HomeSettingsKey.showsAccountManagementEntry) private var showsAccountManagementEntry = true
    @AppStorage(HomeSettingsKey.sectionOrder) private var homeSectionOrderRaw = HomeSectionKind.defaultRawValue
    @AppStorage(AppBehaviorSettingsKey.checksClipboardForComicLinks) private var checksClipboardForComicLinks = false
    @AppStorage(AppBehaviorSettingsKey.checksClipboardOnlyOnLaunch) private var checksClipboardOnlyOnLaunch = false

    private var visibleLoggedInAccounts: [PlatformAccount] {
        platformAccounts.loggedInAccounts.filter {
            ComicPlatform.visiblePlatforms.contains($0.platform)
        }
    }

    private let contentService = ComicContentService()
    @State private var downloadedReaderRequest: DownloadedComicReaderRequest?
    @State private var downloadedSearchRequest: DownloadedComicSearchRequest?
    @State private var toolDetailRequest: HomeToolDetailRequest?
    @State private var readingDurationDetailRecord: ReadingDurationRecord?
    @State private var toolInputTarget: HomeToolInputTarget?
    @State private var toolInputText = ""
    @State private var toolErrorMessage: String?
    @State private var clipboardCandidate: HomeClipboardCandidate?
    @State private var hasCheckedClipboardOnLaunch = false
    @State private var lastCheckedClipboardValue = ""
    @State private var isFollowUpdatesExpanded = false
    @State private var shelfComics: [ComicListItem] = []
    @State private var shelfPlatform: ComicPlatform?
    @State private var isLoadingShelf = false

    var body: some View {
        Group {
            homeList
        }
        .picaxNavigationDestination(item: $downloadedReaderRequest) { request in
            DownloadedComicReaderPage(request: request, service: contentService)
        }
        .picaxNavigationDestination(item: $downloadedSearchRequest) { request in
            ComicSearchPage(initialQuery: request.tag.query, platform: request.tag.platform, service: contentService)
        }
        .picaxNavigationDestination(item: $toolDetailRequest) { request in
            ComicDetailPage(item: request.item, service: contentService)
                .picaxHidesTabBar()
        }
        .picaxNavigationDestination(item: $readingDurationDetailRecord) { record in
            ReadingDurationDetailPage(record: record, service: contentService)
                .picaxHidesTabBar()
        }
        .alert(toolInputTarget?.title ?? "", isPresented: toolInputDialogBinding) {
            if let target = toolInputTarget {
                TextField(target.placeholder, text: $toolInputText)
                    .picaxKeyboardType(target.keyboard)
                    .picaxDisablesTextAutocapitalization()
                    .autocorrectionDisabled()

                Button("打开") {
                    submitToolInput(target: target)
                }
                .disabled(toolInputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                Button("取消", role: .cancel) {
                    resetToolInput()
                }
            }
        } message: {
            if let target = toolInputTarget {
                Text(target.prompt)
            }
        }
        .alert("打开失败", isPresented: toolErrorBinding) {
            Button("好", role: .cancel) {}
        } message: {
            Text(toolErrorMessage ?? "")
        }
        .confirmationDialog("检测到剪贴板内容", isPresented: clipboardCandidateBinding, titleVisibility: .visible) {
            if let candidate = clipboardCandidate {
                Button("打开 \(candidate.item.platformTitle)") {
                    toolDetailRequest = HomeToolDetailRequest(item: candidate.item)
                    clipboardCandidate = nil
                }
            }
            Button("取消", role: .cancel) {}
        } message: {
            if let candidate = clipboardCandidate {
                Text(candidate.displayText)
            }
        }
        .onAppear {
            checkClipboardOnAppearIfNeeded()
        }
        .onChange(of: scenePhase) { newValue in
            if newValue == .active, !checksClipboardOnlyOnLaunch {
                checkClipboardIfNeeded()
            }
        }
    }

    private var shelfFilteredComics: [ComicListItem] {
        guard let shelfPlatform else { return shelfComics }
        return shelfComics.filter { $0.platform == shelfPlatform }
    }

    private var homeList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                shelfFilterBar
                if isLoadingShelf && shelfComics.isEmpty {
                    ProgressView("加载书架…")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)
                } else if shelfFilteredComics.isEmpty {
                    ContentUnavailableView("书架还是空的", systemImage: "books.vertical", description: Text("收藏的漫画会出现在这里"))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 30)
                } else {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 18) {
                        ForEach(shelfFilteredComics) { item in
                            ComicDetailNavigationLink(item: item, service: contentService) {
                                ShelfComicCell(item: item)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                shelfEntryCard
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .background(AppColor.groupedBackground)
        .picaxSensitiveImageContent(containsVisibleCoverContent)
        .refreshable {
            await loadShelf()
            followUpdates.reload()
        }
        .task {
            await loadShelf()
        }
        .onReceive(NotificationCenter.default.publisher(for: .picaxLocalFavoritesDidChange)) { _ in
            Task { await loadShelf() }
        }
    }

    private var shelfFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                shelfFilterChip(title: "全部", platform: nil)
                ForEach(ComicPlatform.visiblePlatforms) { platform in
                    shelfFilterChip(title: platform.title, platform: platform)
                }
            }
        }
    }

    private func shelfFilterChip(title: String, platform: ComicPlatform?) -> some View {
        Button {
            shelfPlatform = platform
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(shelfPlatform == platform ? Color.accentColor : Color.secondary.opacity(0.12), in: Capsule())
                .foregroundStyle(shelfPlatform == platform ? Color.white : Color.primary)
        }
        .buttonStyle(.plain)
    }

    private var shelfEntryCard: some View {
        HStack(spacing: 0) {
            shelfEntry(title: "追更", systemImage: "sparkles") {
                FollowUpdatesPage(service: contentService)
            }
            shelfEntry(title: "下载", systemImage: "arrow.down.circle") {
                DownloadListPage(service: contentService)
            }
            shelfEntry(title: "漫画源", systemImage: "square.grid.2x2") {
                PlatformAccountsSettingsView()
            }
            shelfEntry(title: "阅读时长", systemImage: "timer") {
                ReadingDurationListPage(service: contentService)
            }
        }
        .padding(.vertical, 14)
        .background(Color.secondary.opacity(0.06), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func shelfEntry<Destination: View>(title: String, systemImage: String, @ViewBuilder destination: @escaping () -> Destination) -> some View {
        NavigationLink {
            destination().picaxHidesTabBar()
        } label: {
            VStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.title3)
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 44, height: 44)
                    .background(Color.accentColor.opacity(0.12), in: Circle())
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    @MainActor
    private func loadShelf() async {
        isLoadingShelf = true
        defer { isLoadingShelf = false }
        var comics: [ComicListItem] = []
        var seen = Set<String>()
        for folder in contentService.localFolders {
            for item in contentService.loadLocalFavorites(folder: folder) where seen.insert(item.readingHistoryID).inserted {
                comics.append(item)
            }
        }
        for account in visibleLoggedInAccounts where contentService.supportsPlatformFavorite(platform: account.platform) {
            if let items = try? await contentService.loadFavorites(account: account) {
                for item in items where seen.insert(item.readingHistoryID).inserted {
                    comics.append(item)
                }
            }
        }
        shelfComics = comics
    }

    private var containsVisibleCoverContent: Bool {
        if followUpdates.isEnabled, isFollowUpdatesExpanded, !followUpdates.updatedRecords.isEmpty {
            return true
        }
        if showsHistorySection, historyHomeLimit > 0, !readingHistory.records.isEmpty {
            return true
        }
        if showsReadLaterSection, readLaterHomeLimit > 0, !readLater.records.isEmpty {
            return true
        }
        if showsReadingDurationSection, readingDurationHomeLimit > 0, !readingDuration.records.isEmpty {
            return true
        }
        if showsDownloadSection, downloadHomeLimit > 0, !downloadService.records.isEmpty {
            return true
        }
        return false
    }

    private var homeSections: [HomeSectionKind] {
        HomeSectionKind.normalizedOrder(from: homeSectionOrderRaw)
    }

    @ViewBuilder
    private func homeSection(_ section: HomeSectionKind) -> some View {
        switch section {
        case .history:
            if showsHistorySection {
                Section {
                    HomeHistoryCard(
                        records: readingHistory.latest(limit: historyHomeLimit),
                        service: contentService
                    )
                } header: {
                    HomeHistoryHeader(service: contentService)
                }
            } else {
                Section("历史记录") {
                    HomeHistoryEntryLink(service: contentService)
                }
            }

        case .readLater:
            if showsReadLaterSection {
                Section {
                    HomeReadLaterCard(
                        records: readLater.latest(limit: readLaterHomeLimit),
                        service: contentService
                    )
                } header: {
                    HomeReadLaterHeader(service: contentService)
                }
            } else {
                Section("稍后再读") {
                    HomeReadLaterEntryLink(service: contentService)
                }
            }

        case .followUpdates:
            Section("追更") {
                NavigationLink {
                    FollowUpdatesPage(service: contentService)
                        .picaxHidesTabBar()
                } label: {
                    HStack {
                        ToolRow(
                            title: "追更",
                            subtitle: followUpdates.isEnabled ? "自动检查：\(followUpdates.checkFrequency.title)" : "启用后检查本地收藏的更新",
                            systemImage: "sparkles"
                        )
                        if followUpdates.updatedCount > 0 {
                            Text("\(followUpdates.updatedCount)")
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.accentColor, in: Capsule())
                        }
                    }
                }
                if followUpdates.isEnabled {
                    DisclosureGroup(isExpanded: $isFollowUpdatesExpanded) {
                        if followUpdates.updatedRecords.isEmpty {
                            Label("当前没有更新", systemImage: "checkmark.circle")
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(followUpdates.updatedRecords.prefix(10)) { record in
                                NavigationLink {
                                    ComicDetailPage(item: record.item, service: contentService)
                                        .picaxHidesTabBar()
                                } label: {
                                    HomeFollowUpdateRow(record: record)
                                }
                            }
                            if followUpdates.updatedRecords.count > 10 {
                                NavigationLink("查看全部 \(followUpdates.updatedRecords.count) 项更新") {
                                    FollowUpdatesPage(service: contentService)
                                        .picaxHidesTabBar()
                                }
                            }
                        }
                    } label: {
                        Label("有更新的漫画（\(followUpdates.updatedCount)）", systemImage: "rectangle.expand.vertical")
                    }
                }
            }

        case .readingDuration:
            if showsReadingDurationSection {
                Section {
                    HomeReadingDurationCard(
                        records: readingDuration.latest(limit: readingDurationHomeLimit),
                        todayKey: readingDuration.todayKey,
                        todayDurationText: readingDuration.todayDurationText,
                        totalDurationText: readingDuration.totalDurationText,
                        openDetail: { readingDurationDetailRecord = $0 }
                    )
                } header: {
                    HomeReadingDurationHeader(service: contentService)
                }
            } else {
                Section("阅读时长") {
                    HomeReadingDurationEntryLink(
                        todayDurationText: readingDuration.todayDurationText,
                        totalDurationText: readingDuration.totalDurationText,
                        service: contentService
                    )
                }
            }

        case .downloads:
            if showsDownloadSection {
                Section {
                    HomeDownloadsCard(
                        records: downloadService.latest(limit: downloadHomeLimit),
                        service: contentService,
                        openReader: { downloadedReaderRequest = $0 },
                        openSearch: { downloadedSearchRequest = $0 }
                    )
                } header: {
                    HomeDownloadsHeader(service: contentService)
                }
            } else {
                Section("下载") {
                    HomeDownloadsEntryLink(service: contentService)
                }
            }

        case .comicSources:
            if showsAccountManagementEntry || !visibleLoggedInAccounts.isEmpty {
                Section("漫画源") {
                    if showsAccountManagementEntry {
                        NavigationLink {
                            PlatformAccountsSettingsView()
                                .picaxHidesTabBar()
                        } label: {
                            ToolRow(
                                title: "管理平台账号",
                                subtitle: "登录、更新或退出平台账号",
                                systemImage: "person.2"
                            )
                        }
                    }

                    ForEach(visibleLoggedInAccounts) { account in
                        NavigationLink {
                            HomeComicSourceFeaturePage(platform: account.platform, service: contentService)
                                .picaxHidesTabBar()
                        } label: {
                            HomeComicSourceRow(
                                platform: account.platform,
                                account: account
                            )
                        }
                    }
                }
            }

        case .tools:
            EmptyView()
        }
    }

    private var toolErrorBinding: Binding<Bool> {
        Binding {
            toolErrorMessage != nil
        } set: { isPresented in
            if !isPresented {
                toolErrorMessage = nil
            }
        }
    }

    private var toolInputDialogBinding: Binding<Bool> {
        Binding {
            toolInputTarget != nil
        } set: { isPresented in
            if !isPresented {
                resetToolInput()
            }
        }
    }

    private var clipboardCandidateBinding: Binding<Bool> {
        Binding {
            clipboardCandidate != nil
        } set: { isPresented in
            if !isPresented {
                clipboardCandidate = nil
            }
        }
    }

    private func presentToolInputDialog(_ target: HomeToolInputTarget) {
        toolInputText = ""
        toolInputTarget = target
    }

    private func submitToolInput(target: HomeToolInputTarget) {
        let value = toolInputText
        resetToolInput()
        if let message = handleToolInput(value, target: target) {
            toolErrorMessage = message
        }
    }

    private func resetToolInput() {
        toolInputTarget = nil
        toolInputText = ""
    }

    private func handleToolInput(_ value: String, target: HomeToolInputTarget) -> String? {
        switch target {
        case .openLink:
            switch HomeToolLinkParser.item(from: value) {
            case .success(let item):
                toolDetailRequest = HomeToolDetailRequest(item: item)
                return nil
            case .failure(let error):
                return error.message
            }
        case .jmComicID:
            guard let id = HomeToolLinkParser.jmComicID(from: value) else {
                return "请输入 jm123 或纯数字车牌号"
            }
            toolDetailRequest = HomeToolDetailRequest(item: HomeToolLinkParser.jmComicItem(id: id))
            return nil
        }
    }

    private func checkClipboardOnAppearIfNeeded() {
        if checksClipboardOnlyOnLaunch {
            guard !hasCheckedClipboardOnLaunch else { return }
            hasCheckedClipboardOnLaunch = true
        }
        checkClipboardIfNeeded()
    }

    private func checkClipboardIfNeeded() {
        guard checksClipboardForComicLinks,
              let value = PlatformPasteboardReader.string?.trimmingCharacters(in: .whitespacesAndNewlines),
              !value.isEmpty,
              value != lastCheckedClipboardValue else {
            return
        }
        lastCheckedClipboardValue = value

        guard case .success(let item) = HomeToolLinkParser.item(from: value) else {
            return
        }
        clipboardCandidate = HomeClipboardCandidate(rawValue: value, item: item)
    }
}

private struct HomeFollowUpdateRow: View {
    let record: FollowUpdateRecord

    var body: some View {
        HStack(spacing: 12) {
            ComicCoverView(url: record.item.coverURL, accentColor: record.item.accentColor, width: 44, height: 60)
            VStack(alignment: .leading, spacing: 4) {
                Text(record.item.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
                HStack(spacing: 8) {
                    if record.hasNewUpdate {
                        Label("漫画更新", systemImage: "sparkles")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}

private struct HomeClipboardCandidate: Identifiable {
    let rawValue: String
    let item: ComicListItem

    var id: String {
        "\(item.platform.id)-\(item.id)-\(rawValue)"
    }

    var displayText: String {
        rawValue
    }
}

private enum PlatformPasteboardReader {
    static var string: String? {
        #if os(iOS)
        UIPasteboard.general.string
        #elseif os(macOS)
        NSPasteboard.general.string(forType: .string)
        #else
        nil
        #endif
    }
}

private struct ShelfComicCell: View {
    let item: ComicListItem

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ComicCoverView(url: item.coverURL, accentColor: item.accentColor, width: 104, height: 138)
                .frame(maxWidth: .infinity)
            Text(item.title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(2)
                .frame(maxWidth: .infinity, minHeight: 32, alignment: .topLeading)
            Text(item.platformTitle)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }
}
