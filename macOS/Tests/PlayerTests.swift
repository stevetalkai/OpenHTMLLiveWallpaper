import XCTest
@testable import OpenHTMLLiveWallpaper

final class PlayerTests: XCTestCase {
    func testReadLimitsAndCopies() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { try? FileManager.default.removeItem(at: root); defaults.removePersistentDomain(forName: suite) }
        let library = Library(folder: root.appendingPathComponent("library"), defaults: defaults)
        let input = root.appendingPathComponent("我的壁纸.HTML")
        let data = Data("<p>你好</p>".utf8)
        try data.write(to: input)
        let item = try Wallpaper.read(input)
        XCTAssertFalse(library.hasImport)
        try library.save(item)
        try FileManager.default.removeItem(at: input)
        XCTAssertEqual(try library.restored().document, item.document)
        XCTAssertEqual(try library.restored().name, "我的壁纸.HTML")
        let sample = try Wallpaper.sample()
        try library.save(sample)
        XCTAssertTrue(try library.restored().isSample)
        XCTAssertEqual(try library.custom().document, item.document)
        for bad in [Data(), Data([255, 0, 5]), Data("text".utf8), Data(repeating: 0x20, count: Wallpaper.maximumBytes+1)] {
            try bad.write(to: input)
            XCTAssertThrowsError(try Wallpaper.read(input))
        }
        XCTAssertThrowsError(try Wallpaper.read(root.appendingPathComponent("x.js")))
        XCTAssertEqual(try library.custom().document, item.document)
    }
}
