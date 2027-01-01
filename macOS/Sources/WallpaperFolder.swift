// MIT • Open HTML Live Wallpaper contributors
import Foundation
import ZIPFoundation

/// Keep original path names as virtual keys. Never extract archive paths onto disk.
struct WallpaperFolder: Encodable {
    static let savedLimit = 24 * 1024 * 1024
    private static let limit = 16 * 1024 * 1024
    private static let types = Set("html htm css js mjs json png jpg jpeg gif webp svg avif bmp ico woff woff2 ttf otf glsl frag vert txt bin wasm".split(separator: " ").map(String.init))
    private var remaining = limit
    private var visited = 0
    private var names = Set<String>()
    private var files = [String: Data]()
    private var entry = ""
    enum CodingKeys: String, CodingKey { case files, entry }

    static func read(_ url: URL) throws -> String {
        var pack = Self()
        let info = try url.resourceValues(forKeys: [.isDirectoryKey,.isSymbolicLinkKey,.fileSizeKey,.isRegularFileKey])
        guard info.isSymbolicLink != true else { throw ImportIssue.format }
        if info.isDirectory == true {
            try pack.walk(url, prefix: "")
        } else {
            guard info.isRegularFile == true, let size = info.fileSize, size <= savedLimit else { throw ImportIssue.size }
            do { try pack.unzip(url) }
            catch let issue as ImportIssue { throw issue }
            catch { throw ImportIssue.format }
        }
        let pages = pack.files.keys.filter { ["wallpaper.html","index.html"].contains($0.split(separator:"/").last?.lowercased()) }
        guard let depth = pages.map({ $0.split(separator:"/").count }).min() else { throw ImportIssue.format }
        let candidates = pages.filter { $0.split(separator:"/").count == depth }
        guard Set(candidates.map { $0.split(separator:"/").dropLast().joined(separator:"/") }).count == 1,
              let path = candidates.first(where: { $0.lowercased().hasSuffix("wallpaper.html") }) ?? candidates.first,
              let data = pack.files[path], let html = String(data: data, encoding: .utf8),
              !html.utf8.contains(0), html.contains("<"), html.contains(">") else { throw ImportIssue.format }
        pack.entry = path
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.withoutEscapingSlashes, .sortedKeys]
        let encoded = try encoder.encode(pack)
        guard encoded.count + 64 <= savedLimit else { throw ImportIssue.size }
        return "<!--wallpaper-package-v1-->\n" + String(decoding: encoded, as: UTF8.self)
    }

    private mutating func accept(_ path: String, directory: Bool) throws -> Bool {
        visited += 1
        let parts = path.components(separatedBy: "/")
        guard visited <= 1024, parts.count <= 24, path.utf8.count <= 768 else { throw ImportIssue.size }
        guard !path.contains("\\"), !path.contains(":"), !path.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains),
              !parts.contains(where: { $0.isEmpty || $0 == "." || $0 == ".." }) else { throw ImportIssue.format }
        if parts.contains(where: { $0.hasPrefix(".") || $0 == "__MACOSX" }) { return false }
        guard names.insert(path.lowercased()).inserted else { throw ImportIssue.format }
        return directory || Self.types.contains((path as NSString).pathExtension.lowercased())
    }

    private mutating func walk(_ folder: URL, prefix: String) throws {
        let keys: Set<URLResourceKey> = [.isSymbolicLinkKey,.isDirectoryKey,.isRegularFileKey,.isAliasFileKey]
        for url in try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: Array(keys)) {
            let info = try url.resourceValues(forKeys: keys)
            guard info.isSymbolicLink != true, info.isAliasFile != true else { throw ImportIssue.format }
            let path = prefix + url.lastPathComponent.precomposedStringWithCanonicalMapping
            guard try accept(path, directory: info.isDirectory == true) else { continue }
            if info.isDirectory == true { try walk(url, prefix: path + "/"); continue }
            guard info.isRegularFile == true else { throw ImportIssue.format }
            let fd = open(url.path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK)
            guard fd >= 0 else { throw ImportIssue.unreadable }
            let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
            defer { try? handle.close() }
            let bytes = try handle.read(upToCount: remaining + 1) ?? Data()
            guard bytes.count <= remaining else { throw ImportIssue.size }
            remaining -= bytes.count
            files[path] = bytes
        }
    }

    private mutating func unzip(_ url: URL) throws {
        let archive = try Archive(url: url, accessMode: .read)
        for item in archive {
            guard item.type != .symlink else { throw ImportIssue.format }
            var path = item.path(using: .utf8).precomposedStringWithCanonicalMapping
            if item.type == .directory && path.hasSuffix("/") { path.removeLast() }
            guard try accept(path, directory: item.type == .directory), item.type == .file else { continue }
            let cap = remaining
            guard item.uncompressedSize <= UInt64(cap) else { throw ImportIssue.size }
            var bytes = Data()
            let crc = try archive.extract(item, bufferSize: 32768) { block in
                guard bytes.count + block.count <= cap else { throw ImportIssue.size }
                bytes.append(block)
            }
            guard crc == item.checksum, bytes.count == item.uncompressedSize else { throw ImportIssue.format }
            remaining -= bytes.count
            files[path] = bytes
        }
    }
}
