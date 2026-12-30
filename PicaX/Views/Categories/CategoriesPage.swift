import SwiftUI

struct CategoriesPage: View {
    var embedded = false
    @Binding var boundPlatform: ComicPlatform

    init(embedded: Bool = false, boundPlatform: Binding<ComicPlatform> = .constant(.picacg), viewModel: CategoriesViewModel? = nil) {
        self.embedded = embedded
        _boundPlatform = boundPlatform
        _viewModel = ObservedObject(wrappedValue: viewModel ?? CategoriesViewModel(service: ComicContentService()))
    }
    @EnvironmentObject private var platformAccounts: PlatformAccountService
    @ObservedObject private var viewModel: CategoriesViewModel
    @AppStorage(ExploreSettingsKey.categoriesLastSelectedPlatform) private var lastSelectedPlatformID = ComicPlatform.picacg.rawValue
    @State private var selectedPlatform: ComicPlatform = .picacg
    @State private var didInitializePlatform = false

    var body: some View {
        PicaxGroupedList {
            Section {
                Picker("平台", selection: $selectedPlatform) {
                    ForEach(ComicPlatform.visiblePlatforms) { platform in
                        Label(platform.title, systemImage: platform.systemImage)
                            .tag(platform)
                    }
                }
                .picaxPlatformPickerStyle()
            } header: {
                Text("平台")
            }

            switch viewModel.state {
            case .idle, .loading:
                CategoryLoadingSection()
            case .loaded(let items, _):
                if items.isEmpty {
                    Section {
                        ContentUnavailableView("暂无分类", systemImage: "square.grid.2x2")
                            .listRowBackground(Color.clear)
                    }
                } else {
                    ForEach(viewModel.groupedDisplayItems) { group in
                        Section(group.title) {
                            ForEach(group.items) { item in
                                NavigationLink {
                                    if item.platform == .picacg {
                                        ComicTagComicsPage(tag: item.tag)
                                    } else {
                                        ComicSearchPage(
                                            initialQuery: item.query,
                                            platform: item.platform,
                                            recordsInitialSearchInHistory: false
                                        )
                                    }
                                } label: {
                                    CategoryListRow(item: item)
                                }
                            }
                        }
                    }

                    if viewModel.canLoadMore {
                        Section {
                            CategoryAutoLoadRow()
                                .onAppear {
                                    viewModel.loadMoreCategories()
                                }
                        }
                    }
                }
            case .failed(let message):
                Section {
                    ContentUnavailableView {
                        Label("加载失败", systemImage: "exclamationmark.triangle")
                    } description: {
                        Text(message)
                    } actions: {
                        Button("重试") {
                            Task { await loadCategories(force: true) }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .listRowBackground(Color.clear)
                }
            }
        }
        .background(AppColor.groupedBackground)
        .navigationTitle(embedded ? "发现" : "分类")
        .refreshable {
            await loadCategories(force: true)
        }
        .onAppear {
            if embedded {
                selectedPlatform = boundPlatform
                didInitializePlatform = true
                return
            }
            guard !didInitializePlatform else { return }
            if let saved = ComicPlatform(rawValue: lastSelectedPlatformID),
               ComicPlatform.visiblePlatforms.contains(saved) {
                selectedPlatform = saved
            }
            didInitializePlatform = true
        }
        .picaxOnChange(of: selectedPlatform) { _, newValue in
            if embedded {
                boundPlatform = newValue
            } else {
                lastSelectedPlatformID = newValue.rawValue
            }
        }
        .picaxOnChange(of: boundPlatform) { _, newValue in
            if embedded, selectedPlatform != newValue {
                selectedPlatform = newValue
            }
        }
        .task(id: selectedPlatform) {
            await loadCategories()
        }
    }

    private func loadCategories(force: Bool = false) async {
        await viewModel.load(
            platform: selectedPlatform,
            account: platformAccounts.account(for: selectedPlatform),
            force: force
        )
    }
}
