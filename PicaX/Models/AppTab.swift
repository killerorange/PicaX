import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case home
    case favorites
    case explore
    case categories
    case settings

    var id: String { rawValue }

    static var allCases: [AppTab] { [.home, .explore, .categories, .settings] }

    var title: String {
        switch self {
        case .home:
            "书架"
        case .favorites:
            "收藏"
        case .explore:
            "发现"
        case .categories:
            "分类"
        case .settings:
            "设置"
        }
    }

    var systemImage: String {
        switch self {
        case .home:
            "books.vertical"
        case .favorites:
            "heart"
        case .explore:
            "safari"
        case .categories:
            "square.grid.2x2"
        case .settings:
            "gearshape"
        }
    }

    var selectedSystemImage: String {
        switch self {
        case .home:
            "books.vertical.fill"
        case .favorites:
            "heart.fill"
        case .explore:
            "safari.fill"
        case .categories:
            "square.grid.2x2.fill"
        case .settings:
            "gearshape.fill"
        }
    }
}
