import Foundation

func text(_ key: String) -> String { NSLocalizedString("app." + key, comment: "") }

enum ImportIssue: String, LocalizedError {
    case size, format, unreadable, playback, save
    var errorDescription: String? { text("error." + rawValue) }
}

struct Wallpaper: Equatable, Sendable {
    static let maximumBytes = 16 * 1024 * 1024
    let name: String
    let document: String
    let isSample: Bool
    let id: UUID

    static func read(_ url: URL, name: String? = nil, sample: Bool = false) throws -> Wallpaper {
        let granted = url.startAccessingSecurityScopedResource()
        defer { if granted { url.stopAccessingSecurityScopedResource() } }
        if name == nil && (url.hasDirectoryPath || url.pathExtension.lowercased() == "zip" ||
            (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true) {
            let packed = try WallpaperFolder.read(url)
            return Wallpaper(name: url.lastPathComponent, document: packed, isSample: false, id: UUID())
        }
        guard ["html", "htm"].contains(url.pathExtension.lowercased()) else { throw ImportIssue.format }
        let bound = name == nil ? maximumBytes : WallpaperFolder.savedLimit
        guard (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true,
              let stream = try? FileHandle(forReadingFrom: url) else { throw ImportIssue.unreadable }
        defer { try? stream.close() }
        let data = try stream.read(upToCount: bound + 1) ?? Data()
        guard data.count <= bound else { throw ImportIssue.size }
        guard let html = String(data: data, encoding: .utf8), !html.utf8.contains(0),
              html.range(of: #"<[A-Za-z!][^>]*>"#, options: .regularExpression) != nil else {
            throw ImportIssue.format
        }
        return Wallpaper(name: name ?? url.lastPathComponent, document: html, isSample: sample, id: UUID())
    }

    static func sample() throws -> Wallpaper {
        guard let url = Bundle.main.url(forResource: "wallpaper", withExtension: "html") else {
            throw ImportIssue.unreadable
        }
        return try read(url, name: text("sample"), sample: true)
    }

    func playerPage() throws -> String {
        guard let url = Bundle.main.url(forResource: "player", withExtension: "html") else {
            throw ImportIssue.playback
        }
        let page = try String(contentsOf: url, encoding: .utf8)
        return page.replacingOccurrences(of: "__WALLPAPER_BASE64__", with: Data(document.utf8).base64EncodedString())
    }

    static func == (lhs: Wallpaper, rhs: Wallpaper) -> Bool { lhs.id == rhs.id }
}

// Only the applied file is retained. A preview never changes the stored wallpaper.
struct Library {
    let folder: URL
    let defaults: UserDefaults
    static var local: Library {
        Library(folder: FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("OpenHTMLLiveWallpaper"), defaults: .standard)
    }
    var imported: URL { folder.appendingPathComponent("selected.html") }
    var hasImport: Bool { FileManager.default.fileExists(atPath: imported.path) }
    var playing: Bool {
        get { defaults.bool(forKey: "playing") }
        nonmutating set { defaults.set(newValue, forKey: "playing") }
    }

    func custom() throws -> Wallpaper {
        try Wallpaper.read(imported, name: defaults.string(forKey: "originalName"))
    }

    func restored() throws -> Wallpaper {
        if defaults.bool(forKey: "custom") { return try custom() }
        return try .sample()
    }

    func save(_ wallpaper: Wallpaper) throws {
        if !wallpaper.isSample {
            do {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                try Data(wallpaper.document.utf8).write(to: imported, options: .atomic)
            } catch { throw ImportIssue.save }
            defaults.set(wallpaper.name, forKey: "originalName")
        }
        defaults.set(!wallpaper.isSample, forKey: "custom")
    }
}
