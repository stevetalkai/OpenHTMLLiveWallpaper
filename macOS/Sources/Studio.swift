import AppKit
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class Studio: ObservableObject {
    @Published private(set) var selection: Wallpaper?
    @Published private(set) var active: Wallpaper?
    @Published private(set) var ready = false
    @Published private(set) var busy = false
    @Published private(set) var copied = false
    @Published private(set) var hasImport = false
    @Published var issue: String?
    let desktop = Desktop()
    private let library: Library
    weak var preview: PlayerController?
    private var copyReset: Task<Void, Never>?

    init(library: Library = .local) {
        self.library = library
        desktop.onFailure = { [weak self] in
            self?.stop()
            self?.issue = text("error.playback")
        }
    }

    func start() {
        hasImport = library.hasImport
        do {
            let wallpaper = try library.restored()
            select(wallpaper)
            if library.playing {
                library.playing = false
                apply(restoring: true)
            }
        } catch {
            library.playing = false
            issue = text("error.unreadable")
            sample()
        }
    }

    func choose() {
        guard !busy else { return }
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.html, .zip, .folder]
        panel.message = text("choose.hint")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        load(url)
    }

    func load(_ url: URL) {
        guard !busy else { return }
        busy = true
        Task {
            defer { busy = false }
            do {
                let item = try await Task.detached(priority: .userInitiated) { try Wallpaper.read(url) }.value
                select(item)
            } catch { issue = (error as? ImportIssue ?? .unreadable).localizedDescription }
        }
    }

    func select(_ item: Wallpaper) {
        guard selection?.id != item.id else { return }
        ready = false
        selection = item
    }

    func sample() {
        do { select(try .sample()) }
        catch { issue = text("error.unreadable") }
    }

    func previous() {
        do { select(try library.custom()) }
        catch { issue = text("error.unreadable") }
    }

    func cancel() {
        if let active { select(active) }
        else if let saved = try? library.restored() { select(saved) }
        else { sample() }
    }

    func previewed(_ item: Wallpaper, success: Bool) {
        guard item == selection else { return }
        ready = success
        if !success { issue = text("error.playback") }
    }

    func apply(restoring: Bool = false) {
        guard let item = selection, !busy, ready || restoring else { return }
        busy = true
        var diskFailure = false
        desktop.replace(item, persist: { [library] in
            guard !restoring else { return }
            do { try library.save(item) }
            catch { diskFailure = true; throw error }
        }) { [weak self] ok in
            guard let self else { return }
            self.busy = false
            if ok {
                self.active = item
                self.hasImport = self.library.hasImport
                self.library.playing = true
            } else {
                self.issue = text(diskFailure ? "error.save" : "error.playback")
            }
        }
    }

    func stop() {
        desktop.stop()
        active = nil
        library.playing = false
    }

    func copyPrompt() {
        let code = Bundle.main.preferredLocalizations.first?.hasPrefix("zh") == true ? "zh" : "en"
        guard let url = Bundle.main.url(forResource: "prompt-" + code, withExtension: "txt"),
              let prompt = try? String(contentsOf: url, encoding: .utf8) else { issue = text("error.unreadable"); return }
        NSPasteboard.general.clearContents()
        copied = NSPasteboard.general.setString(prompt, forType: .string)
        copyReset?.cancel()
        copyReset = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            if !Task.isCancelled { self?.copied = false }
        }
    }
}
