import AppKit

@MainActor
final class Desktop {
    private struct Surface {
        let window: WallpaperWindow
        let player: PlayerController
        @MainActor func close() { player.shutDown(); window.close() }
    }

    private var active: [Surface] = []
    private var incoming: [Surface] = []
    private let coverage = DesktopOcclusionMonitor()
    private var show: Wallpaper?
    private var displayObserver: NSObjectProtocol?
    private var completion: ((Bool) -> Void)?
    var onFailure: (() -> Void)?
    var count: Int { active.count }

    init() {
        coverage.onChange = { [weak self] hidden in
            guard let self else { return }
            for surface in self.active {
                guard let screen = surface.window.screen,
                      let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? UInt32 else { continue }
                surface.player.setPaused(hidden.contains(id))
            }
        }
        displayObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self, let show = self.show, self.incoming.isEmpty else { return }
                self.replace(show, persist: {}, completion: { [weak self] ok in if !ok { self?.onFailure?() } })
            }
        }
    }

    // Keep every old window until all screens have loaded the new scene and the copy is durable.
    func replace(_ wallpaper: Wallpaper, persist: @escaping () throws -> Void, completion: @escaping (Bool) -> Void) {
        guard !NSScreen.screens.isEmpty, incoming.isEmpty else { completion(false); return }
        self.completion = completion
        var waiting = NSScreen.screens.count
        for screen in NSScreen.screens {
            let player = PlayerController(wallpaper)
            player.onResult = { [weak self] ok in
                guard let self else { return }
                guard ok else { self.cancel(); return }
                waiting -= 1
                guard waiting == 0 else { return }
                do { try persist() } catch { self.cancel(); return }
                self.coverage.stop()
                let old = self.active
                self.active = self.incoming
                self.incoming = []
                self.show = wallpaper
                for surface in self.active {
                    surface.player.onResult = { [weak self] success in
                        if !success { self?.stop(); self?.onFailure?() }
                    }
                    surface.window.orderFrontRegardless()
                }
                old.forEach { $0.close() }
                self.coverage.start()
                self.completion = nil
                completion(true)
            }
            let window = WallpaperWindow(screen: screen, contentViewController: player)
            incoming.append(Surface(window: window, player: player))
        }
    }

    private func cancel() {
        incoming.forEach { $0.close() }
        incoming = []
        let callback = completion
        completion = nil
        callback?(false)
    }

    func stop() {
        cancel()
        show = nil
        coverage.stop()
        active.forEach { $0.close() }
        active = []
    }
}
