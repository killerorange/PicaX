import SwiftUI

struct ExploreSettingsView: View {
    @AppStorage(ExploreSettingsKey.defaultPlatform) private var defaultPlatformID = ComicPlatform.picacg.rawValue
    @AppStorage(ExploreSettingsKey.rememberSelectedPlatform) private var rememberSelectedPlatform = true
    @AppStorage(ExploreSettingsKey.lastSelectedPlatform) private var lastSelectedPlatformID = ComicPlatform.picacg.rawValue

    var body: some View {
        PicaxGroupedList {
            Section("平台") {
                Picker("默认选中平台", selection: $defaultPlatformID) {
                    ForEach(ComicPlatform.visiblePlatforms) { platform in
                        Text(platform.title)
                            .tag(platform.rawValue)
                    }
                }

                Toggle("记住选中平台", isOn: $rememberSelectedPlatform)
            }
        }
        .navigationTitle("发现页")
        .picaxHidesTabBar()
        .onAppear {
            if !ComicPlatform.visiblePlatforms.contains(where: { $0.rawValue == defaultPlatformID }) {
                defaultPlatformID = ComicPlatform.picacg.rawValue
            }
        }
        .picaxOnChange(of: rememberSelectedPlatform) { _, newValue in
            updateRememberedPlatform(newValue)
        }
    }

    private func updateRememberedPlatform(_ remembersSelection: Bool) {
        if !remembersSelection {
            lastSelectedPlatformID = defaultPlatformID
        }
    }
}
