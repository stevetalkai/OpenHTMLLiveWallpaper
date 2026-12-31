import AppKit
import SwiftUI


@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let studio = Studio()
    private var window: NSWindow!
    private var tray: NSStatusItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard NSClassFromString("XCTestCase") == nil else { return }
        NSApp.setActivationPolicy(.regular)
        buildMenus()
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 740, height: 632),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable],
                          backing: .buffered, defer: false)
        window.delegate = self
        window.isReleasedWhenClosed = false
        window.title = text("title")
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentViewController = NSHostingController(rootView: StudioView(studio: studio))
        let visible = NSScreen.main?.visibleFrame.size ?? CGSize(width: 900, height: 700)
        window.setContentSize(CGSize(width: min(740, visible.width - 32), height: min(632, visible.height - 54)))
        window.center()
        studio.start()
        showWindow()
    }

    private func command(_ label: String, _ action: Selector, _ shortcut: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: text(label), action: action, keyEquivalent: shortcut)
        item.target = self
        return item
    }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.addItem(command("show", #selector(showWindow)))
        menu.addItem(command("choose", #selector(chooseFile), "o"))
        menu.addItem(command("prompt", #selector(copyPrompt)))
        menu.addItem(.separator())
        menu.addItem(command("stop", #selector(stopWallpaper)))
        menu.addItem(command("quit", #selector(quit), "q"))
        return menu
    }

    private func buildMenus() {
        let bar = NSMenu()
        let app = NSMenuItem()
        app.submenu = makeMenu()
        bar.addItem(app)
        NSApp.mainMenu = bar
        tray = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        tray.button?.image = NSImage(systemSymbolName: "mountain.2", accessibilityDescription: text("title"))
        tray.menu = makeMenu()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showWindow()
        return true
    }

    func windowWillClose(_ notification: Notification) { studio.preview?.setPaused(true) }
    func windowDidMiniaturize(_ notification: Notification) { studio.preview?.setPaused(true) }
    func windowDidDeminiaturize(_ notification: Notification) { studio.preview?.setPaused(false) }

    @objc private func showWindow() {
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        studio.preview?.setPaused(false)
    }
    @objc private func chooseFile() { showWindow(); studio.choose() }
    @objc private func copyPrompt() { studio.copyPrompt() }
    @objc private func stopWallpaper() { if !studio.busy { studio.stop() } }
    @objc private func quit() { NSApp.terminate(nil) }
    func applicationWillTerminate(_ notification: Notification) {
        studio.desktop.stop()
        studio.preview?.shutDown()
    }
}
