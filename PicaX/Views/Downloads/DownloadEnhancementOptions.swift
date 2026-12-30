import SwiftUI

@MainActor
func downloadEnhancementPicker(selection: Binding<String>) -> some View {
    Picker("下载时增强", selection: selection) {
        Text("关闭").tag("")
        ForEach(EnhancementModelLibrary.shared.installed, id: \.self) { model in
            ZestText(model.title).tag(model.rawValue)
        }
    }
}
