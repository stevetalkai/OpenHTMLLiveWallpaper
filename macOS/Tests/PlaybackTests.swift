import AppKit
import WebKit
import XCTest
@testable import OpenHTMLLiveWallpaper

@MainActor
final class PlaybackTests: XCTestCase {
    private func host(_ player: PlayerController, size: CGSize = CGSize(width: 720, height: 405)) -> NSWindow {
        NSApp.setActivationPolicy(.regular)
        NSApp.unhide(nil)
        NSApp.activate(ignoringOtherApps: true)
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size),
                              styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentViewController = player
        window.setContentSize(size)
        window.center()
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
        XCTAssertFalse(window.styleMask.contains(.fullScreen))
        print("Preview window", window.frame, "scale",window.backingScaleFactor)
        return window
    }

    func testResourcePackage() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let files = root.appendingPathComponent("景色")
        try FileManager.default.createDirectory(at: files.appendingPathComponent("css"), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        func put(_ name:String,_ value:String) throws {
            try Data(value.utf8).write(to: files.appendingPathComponent(name))
        }
        try put("index.html", "<p>fallback</p>")
        try put("wallpaper.html", """
        <!DOCTYPE html><html><head><link rel="stylesheet" href="css/main.css"></head>
        <body><img id="lake" src="湖.svg"><script src="move.js"></script></body></html>
        """)
        try put("湖.svg", #"<svg xmlns="http://www.w3.org/2000/svg" width="19" height="12"><rect width="19" height="12" fill="red"/></svg>"#)
        try put("css/main.css", "body{color:rgb(1, 2, 3);background-image:url('../湖.svg')}")
        try put("data.json","[42]")
        try put("move.js", """
        window.addEventListener('load',async()=>{
          const style=getComputedStyle(document.body);
          if(document.getElementById('lake').naturalWidth !== 19 || style.color !== 'rgb(1, 2, 3)' ||
            !style.backgroundImage.includes('blob:') || (await (await fetch('./data.json')).json())[0] !== 42)
            throw Error('missing asset');
          parent.postMessage('assets-ready','*');
        });
        """)
        let zip = root.appendingPathComponent("scene.zip")
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        proc.arguments = ["-c","-k","--keepParent",files.path,zip.path]
        try proc.run()
        proc.waitUntilExit()
        XCTAssertEqual(proc.terminationStatus,0)
        let items = try [Wallpaper.read(files),Wallpaper.read(zip)]
        try FileManager.default.removeItem(at: files)
        try FileManager.default.removeItem(at: zip)
        for item in items {
            let suite = UUID().uuidString
            let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
            defer { defaults.removePersistentDomain(forName:suite) }
            let library = Library(folder:root, defaults:defaults)
            try library.save(item)
            let saved = try library.custom()
            XCTAssertEqual(item.document,saved.document)
            let loaded = expectation(description: "relative assets loaded")
            let player = PlayerController(saved)
            player.onResult = { ok in XCTAssertTrue(ok); loaded.fulfill() }
            let window = host(player)
            defer { player.shutDown(); window.close() }
            await fulfillment(of:[loaded],timeout:14)
            let status = try await player.web.evaluateJavaScript("window.wallStatus")
            XCTAssertEqual(status as? String,"ready")
            let src = try await player.web.evaluateJavaScript("document.getElementById('stage').srcdoc.includes('mountPackage')")
            XCTAssertEqual(src as? Bool,true)
        }
    }

    func testOriginalArtworkAndIsolation() async throws {
        let loaded = expectation(description: "offline frame loaded")
        let player = PlayerController(try Wallpaper.sample())
        player.onResult = { ok in XCTAssertTrue(ok); loaded.fulfill() }
        let window = host(player)
        defer { player.shutDown(); window.close() }
        await fulfillment(of: [loaded], timeout: 13)
        guard player.web.isLoading == false, player.web.url != nil else { XCTFail("WebKit did not load"); return }
        let status = try await player.web.evaluateJavaScript("window.wallStatus") as? String
        XCTAssertEqual(status, "ready")
        let protection = try await player.web.evaluateJavaScript("document.querySelector('iframe').contentDocument === null")
        XCTAssertEqual(protection as? Bool, true)
        print("Visible", window.isVisible, window.occlusionState.rawValue)
        try await Task.sleep(nanoseconds: 600_000_000)
        let first = try await player.web.takeSnapshot(configuration: nil)
        let shot = XCTAttachment(image: first)
        shot.name = "Landscape"
        shot.lifetime = .keepAlways
        add(shot)
        try await Task.sleep(nanoseconds: 1_600_000_000)
        let second = try await player.web.takeSnapshot(configuration: nil)
        print("Frames", first.tiffRepresentation?.count ?? -1, second.tiffRepresentation?.count ?? -1)
        let animation = first.tiffRepresentation != second.tiffRepresentation
        print("Animation",animation)
        player.setPaused(true)
        try await Task.sleep(nanoseconds: 350_000_000)
        let paused = try await player.web.takeSnapshot(configuration: nil)
        try await Task.sleep(nanoseconds: 320_000_000)
        let pausedAgain = try await player.web.takeSnapshot(configuration: nil)
        let stable = paused.tiffRepresentation == pausedAgain.tiffRepresentation
        print("Paused",stable)
        player.setPaused(false)
        window.setContentSize(NSSize(width: 390,height: 690))
        try await Task.sleep(nanoseconds: 400_000_000)
        let vertical = try await player.web.takeSnapshot(configuration: nil)
        XCTAssertLessThan(vertical.size.width, vertical.size.height)
        let portrait = XCTAttachment(image: vertical)
        portrait.name = "Portrait"
        portrait.lifetime = .keepAlways
        add(portrait)
        XCTAssertTrue(stable && animation)
    }

    func testWebpageWithMissingResources() async throws {
        let failed = expectation(description: "missing external image refused")
        let player = PlayerController(Wallpaper(name: "incomplete", document: "<img src='absent.jpg'>",
                                                isSample: false, id: UUID()))
        player.onResult = { ok in XCTAssertFalse(ok); failed.fulfill() }
        let window = host(player)
        defer { player.shutDown(); window.close() }
        await fulfillment(of: [failed], timeout: 13)
    }

    func testRealWallpaperWindow() async throws {
        let desktop = Desktop()
        defer { desktop.stop() }
        let applied = expectation(description: "all displays loaded")
        desktop.replace(try .sample(), persist: {}) { ok in
            XCTAssertTrue(ok)
            XCTAssertEqual(desktop.count, NSScreen.screens.count)
            applied.fulfill()
        }
        await fulfillment(of: [applied], timeout: 13)
        let rollback = expectation(description: "old wallpaper survives failed copy")
        desktop.replace(try .sample(), persist: { throw ImportIssue.save }) { ok in
            XCTAssertFalse(ok)
            XCTAssertEqual(desktop.count, NSScreen.screens.count)
            rollback.fulfill()
        }
        await fulfillment(of: [rollback], timeout: 13)
        desktop.stop()
        XCTAssertEqual(desktop.count, 0)
    }
}
