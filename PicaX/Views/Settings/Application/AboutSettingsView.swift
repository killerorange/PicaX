import SwiftUI

struct AboutSettingsView: View {
    @EnvironmentObject private var releaseNotes: AppReleaseNotesStore

    private var displayName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
            ?? "PicaX"
    }

    private var appVersion: String {
        Bundle.main.appVersion
    }

    private var buildNumber: String {
        Bundle.main.appBuildNumber
    }

    var body: some View {
        PicaxGroupedList {
            Section("应用") {
                SettingsValueRow(title: "名称", value: displayName)
                SettingsValueRow(title: "版本", value: appVersion)
                SettingsValueRow(title: "构建", value: buildNumber)
            }

            Section("更新") {
                NavigationLink {
                    ReleaseNotesView(
                        releaseNotes: releaseNotes.currentReleaseNotes,
                        currentVersion: releaseNotes.currentVersion
                    )
                } label: {
                    HStack {
                        Label("更新日志", systemImage: "doc.text")

                        Spacer()

                        Text("PicaX \(appVersion)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section("协议与声明") {
                ForEach(LegalDocument.all) { document in
                    NavigationLink {
                        LegalDocumentView(document: document)
                    } label: {
                        Label(document.title, systemImage: document.systemImage)
                    }
                }

                Link(destination: URL(string: "https://www.mozilla.org/MPL/2.0/")!) {
                    Label("MPL-2.0 开源许可", systemImage: "doc.text")
                }
            }

            Section("开源") {
                Link(destination: URL(string: "https://github.com/killerorange/PicaX")!) {
                    Label("我的 Fork", systemImage: "chevron.left.forwardslash.chevron.right")
                }
            }

        }
        .navigationTitle("关于 PicaX")
        .picaxHidesTabBar()
    }

}
