import AppKit
import CoreGraphics

/// Tells which displays' wallpapers other windows hide. macOS counts a window as
/// visible while any pixel of it shows, and the translucent Dock and menu bar always
/// show some, so WebKit would keep drawing a wallpaper nobody can see. Reading the
/// window list takes under a millisecond and needs no permission: only window
/// bounds, layers and opacity are used, never titles or contents.
@MainActor
final class DesktopOcclusionMonitor {
    /// Called with the displays whose wallpaper is hidden, whenever that set changes.
    var onChange: ((Set<CGDirectDisplayID>) -> Void)?
    private(set) var hiddenDisplays: Set<CGDirectDisplayID> = []
    private var timer: Timer?

    private static let dockLayer = Int(CGWindowLevelForKey(.dockWindow))

    func start() {
        guard timer == nil else { return }
        // Twice a second, so a wallpaper uncovered by moving a window resumes quickly.
        let timer = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        timer.tolerance = 0.1
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        refresh()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        hiddenDisplays = []
    }

    func refresh() {
        let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
            as? [[String: Any]] ?? []
        let windows = info.compactMap(Self.window)
        // NSScreen frames start at the bottom-left of the main display, window bounds at its top-left.
        let top = NSScreen.screens.first?.frame.maxY ?? 0
        var hidden: Set<CGDirectDisplayID> = []
        for screen in NSScreen.screens {
            let usable = screen.visibleFrame
            let area = CGRect(x: usable.minX, y: top - usable.maxY, width: usable.width, height: usable.height)
            if DesktopCoverage.isHidden(area: area, windows: windows, dockLayer: Self.dockLayer) {
                hidden.insert(Self.displayID(screen))
            }
        }
        guard hidden != hiddenDisplays else { return }
        hiddenDisplays = hidden
        onChange?(hidden)
    }

    private static func window(_ info: [String: Any]) -> DesktopCoverage.Window? {
        guard let layer = info[kCGWindowLayer as String] as? Int,
              let bounds = info[kCGWindowBounds as String] as? NSDictionary,
              let rect = CGRect(dictionaryRepresentation: bounds) else { return nil }
        return DesktopCoverage.Window(bounds: rect, layer: layer, alpha: info[kCGWindowAlpha as String] as? Double ?? 1)
    }

    private static func displayID(_ screen: NSScreen) -> CGDirectDisplayID {
        let key = NSDeviceDescriptionKey("NSScreenNumber")
        return (screen.deviceDescription[key] as? NSNumber)?.uint32Value ?? 0
    }
}
