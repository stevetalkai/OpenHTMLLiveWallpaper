import AppKit
import CoreGraphics

/// Stay just below Finder icons and leave the desktop context menu intact.
@MainActor
final class WallpaperWindow: NSWindow {
    private static let desktopIconLevel = Int(CGWindowLevelForKey(.desktopIconWindow))

    init(screen: NSScreen, contentViewController: NSViewController) {
        super.init(
            contentRect: screen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        self.contentViewController = contentViewController
        setFrame(screen.frame, display: true)

        backgroundColor = .black
        isOpaque = true
        hasShadow = false
        isMovable = false
        isMovableByWindowBackground = false
        animationBehavior = .none
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        ignoresMouseEvents = true
        level = NSWindow.Level(rawValue: Self.desktopIconLevel - 1)

        collectionBehavior = [
            .canJoinAllSpaces,
            .stationary,
            .ignoresCycle
        ]
    }

    override var canBecomeKey: Bool {
        false
    }

    override var canBecomeMain: Bool {
        false
    }
}
