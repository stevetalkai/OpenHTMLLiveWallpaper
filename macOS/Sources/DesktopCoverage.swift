import CoreGraphics

/// How much of a display's desktop the other windows leave in view. Only the usable
/// area counts: the menu bar and the Dock are translucent, and the wallpaper shows
/// through them only blurred, so a still frame there looks the same as a moving one.
/// Rectangles are in global coordinates from the top-left of the main display, as
/// CGWindowList reports them.
enum DesktopCoverage {
    struct Window {
        let bounds: CGRect
        let layer: Int
        let alpha: Double
    }

    /// Below this fraction of its usable area left in view, a wallpaper counts as hidden.
    /// It absorbs the odd point between a zoomed window and the Dock.
    static let hiddenBelow = 0.005

    /// App windows and their panels hide what is behind them. The Dock, Notification
    /// Center, the menu bar and other system overlays (the Dock's layer and up) are
    /// see-through, and so is a window part-way through fading in or out.
    static func hides(_ window: Window, dockLayer: Int) -> Bool {
        window.layer >= 0 && window.layer < dockLayer && window.alpha > 0.95
    }

    /// The fraction of `area` that none of `rects` covers.
    static func visibleFraction(of area: CGRect, behind rects: [CGRect]) -> Double {
        guard area.width > 0, area.height > 0 else { return 0 }
        let covering = rects.map { $0.intersection(area) }.filter { !$0.isNull && !$0.isEmpty }
        // Split the area along every window edge; each cell is then either wholly
        // covered or wholly open, so testing its centre is exact.
        let xs = Set([area.minX, area.maxX] + covering.flatMap { [$0.minX, $0.maxX] }).sorted()
        let ys = Set([area.minY, area.maxY] + covering.flatMap { [$0.minY, $0.maxY] }).sorted()
        var open = 0.0
        for i in xs.indices.dropLast() {
            for j in ys.indices.dropLast() {
                let x = (xs[i] + xs[i + 1]) / 2, y = (ys[j] + ys[j + 1]) / 2
                if !covering.contains(where: { $0.minX <= x && x < $0.maxX && $0.minY <= y && y < $0.maxY }) {
                    open += (xs[i + 1] - xs[i]) * (ys[j + 1] - ys[j])
                }
            }
        }
        return open / (area.width * area.height)
    }

    static func isHidden(area: CGRect, windows: [Window], dockLayer: Int) -> Bool {
        let rects = windows.filter { hides($0, dockLayer: dockLayer) }.map(\.bounds)
        return visibleFraction(of: area, behind: rects) < hiddenBelow
    }
}
