import XCTest
@testable import PicaX

final class ZestRegressionTests: XCTestCase {
    func testSimplifiedConversion() {
        UserDefaults.standard.set(true, forKey: "settings.simplifiedChinese")
        XCTAssertEqual("繁體中文".zestSimplified, "繁体中文")
        XCTAssertEqual("秘密の授業".zestSimplified, "秘密の授業")
        UserDefaults.standard.set(false, forKey: "settings.simplifiedChinese")
        XCTAssertEqual("繁體中文".zestSimplified, "繁體中文")
        UserDefaults.standard.set(true, forKey: "settings.simplifiedChinese")
    }
    func testVisiblePlatforms() {
        XCTAssertEqual(ComicPlatform.visiblePlatforms, [.picacg, .jmComic, .htManga])
    }
    func testReadingDurationDayKey() {
        var comps = DateComponents(); comps.year = 2026; comps.month = 12; comps.day = 31
        let date = Calendar.current.date(from: comps)!
        XCTAssertEqual(ReadingDurationService.dayKey(for: date), "2026-12-31")
        XCTAssertEqual(ReadingDurationService.formattedDuration(90), "1 分钟")
    }
}
