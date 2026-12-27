import SwiftUI

struct SearchSettingsView: View {
    @EnvironmentObject private var searchHistory: SearchHistoryService


    @AppStorage(SearchSettingsKey.focusesSearchFieldOnOpen) private var focusesSearchFieldOnOpen = false
    @AppStorage(SearchSettingsKey.defaultTargetMode) private var defaultTargetMode = SearchDefaultTargetMode.platform.rawValue
    @AppStorage(SearchSettingsKey.defaultPlatform) private var defaultSearchPlatformID = ComicPlatform.picacg.rawValue
    @AppStorage(SearchSettingsKey.defaultAggregatePlatforms) private var defaultAggregatePlatformIDs = ComicPlatform.visiblePlatforms.map(\.rawValue).joined(separator: ",")
    @AppStorage(SearchHistorySettingsKey.isEnabled) private var savesSearchHistory = true
    @AppStorage(SearchHistorySettingsKey.maxRecords) private var maxSearchHistoryRecords = 50

    @State private var showsClearSearchHistoryConfirmation = false

    private var selectedDefaultTargetMode: SearchDefaultTargetMode {
        SearchDefaultTargetMode(rawValue: defaultTargetMode) ?? .platform
    }

    private var defaultAggregatePlatforms: Set<ComicPlatform> {
        let platforms = Set(
            defaultAggregatePlatformIDs
                .split(separator: ",")
                .compactMap { ComicPlatform(rawValue: String($0)) }
        )
        let visible = platforms.intersection(ComicPlatform.visiblePlatforms)
        return visible.isEmpty ? Set(ComicPlatform.visiblePlatforms) : visible
    }

    var body: some View {
        PicaxGroupedList {
            Section {
                Picker("默认搜索源", selection: $defaultTargetMode) {
                    ForEach(SearchDefaultTargetMode.allCases) { mode in
                        Text(mode.title)
                            .tag(mode.rawValue)
                    }
                }

                if selectedDefaultTargetMode == .platform {
                    Picker("默认平台", selection: $defaultSearchPlatformID) {
                        ForEach(ComicPlatform.visiblePlatforms) { platform in
                            Text(platform.title)
                                .tag(platform.rawValue)
                        }
                    }
                } else {
                    ForEach(ComicPlatform.visiblePlatforms) { platform in
                        Button {
                            toggleDefaultAggregatePlatform(platform)
                        } label: {
                            Label(
                                platform.title,
                                systemImage: defaultAggregatePlatforms.contains(platform)
                                    ? "checkmark.circle.fill"
                                    : "circle"
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            } footer: {
                Text("从底部标签栏进入搜索页时使用这里的默认源；从标签、分类或详情进入时仍会使用来源平台。")
            }

            Section {
                if #available(iOS 18.0, macOS 15.0, *) {
                    Toggle("进入搜索页自动聚焦", isOn: $focusesSearchFieldOnOpen)
                } else {
                    Toggle("进入搜索页自动聚焦", isOn: .constant(false))
                        .disabled(true)
                }
            } footer: {
                if #available(iOS 18.0, macOS 15.0, *) {
                    Text("关闭后，打开搜索页不会自动弹出键盘；从标签或已下载详情进入并带有关键词时仍会自动搜索。")
                } else {
                    Text("自动聚焦搜索框需要 iOS 18 或 macOS 15 及更高版本。")
                }
            }

            Section {
                Toggle("保存搜索历史", isOn: $savesSearchHistory)

                if savesSearchHistory {
                    IntegerSettingsInputRow(
                        title: "最多保留",
                        value: $maxSearchHistoryRecords,
                        unit: "条",
                        lowerBound: 1,
                        upperBound: 200
                    )
                }
            } footer: {
                Text("搜索历史会记录关键词、平台、高级选项和加载断点，便于重新搜索或继续浏览。")
            }

            Section {
                Button(role: .destructive, action: confirmSearchHistoryClear) {
                    Label("清空搜索历史", systemImage: "trash")
                }
                .disabled(searchHistory.records.isEmpty)
            }
        }
        .navigationTitle("搜索")
        .picaxHidesTabBar()
        .onAppear {
            if !ComicPlatform.visiblePlatforms.contains(where: { $0.rawValue == defaultSearchPlatformID }) {
                defaultSearchPlatformID = ComicPlatform.picacg.rawValue
            }
        }
        .picaxOnChange(of: maxSearchHistoryRecords) { _, _ in
            searchHistory.trimToCurrentLimit()
        }
        .alert("清空搜索历史？", isPresented: $showsClearSearchHistoryConfirmation) {
            Button("清空", role: .destructive, action: searchHistory.clear)
            Button("取消", role: .cancel) {}
        } message: {
            Text("此操作只会删除本地保存的搜索历史，不会影响收藏、阅读历史或下载。")
        }
    }

    private func confirmSearchHistoryClear() {
        showsClearSearchHistoryConfirmation = true
    }

    private func toggleDefaultAggregatePlatform(_ platform: ComicPlatform) {
        var platforms = defaultAggregatePlatforms
        if platforms.contains(platform) {
            guard platforms.count > 1 else { return }
            platforms.remove(platform)
        } else {
            platforms.insert(platform)
        }

        defaultAggregatePlatformIDs = ComicPlatform.visiblePlatforms
            .filter { platforms.contains($0) }
            .map(\.rawValue)
            .joined(separator: ",")
    }
}
