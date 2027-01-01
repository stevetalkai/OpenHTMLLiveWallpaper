// MIT • Open HTML Live Wallpaper contributors
using System.IO.Compression;
using System.Text;
using System.Text.Json;

namespace LiveWallpaper;

internal sealed class WallpaperFolder
{
    internal const int SavedLimit = 24 * 1024 * 1024;
    private const int Limit = 16 * 1024 * 1024;
    private static readonly HashSet<string> Types = new(
        "html htm css js mjs json png jpg jpeg gif webp svg avif bmp ico woff woff2 ttf otf glsl frag vert txt bin wasm".Split(' '));
    private readonly Dictionary<string, byte[]> files = new(StringComparer.Ordinal);
    private readonly HashSet<string> names = new(StringComparer.OrdinalIgnoreCase);
    private int remaining = Limit, visited;

    internal static bool Matches(string path) => Directory.Exists(path)
        || Path.GetExtension(path).Equals(".zip", StringComparison.OrdinalIgnoreCase);

    internal static byte[] Read(string path)
    {
        try { return new WallpaperFolder().Pack(path); }
        catch (InvalidDataException e)
        { throw new InvalidDataException(Assets.Text(e.Message == "local_size" ? "error.size" : "error.format"), e); }
    }

    private byte[] Pack(string path)
    {
        RejectLink(path);
        if (Directory.Exists(path)) Walk(path, "");
        else
        {
            using var stream = File.OpenRead(path);
            if (stream.Length > SavedLimit) throw new InvalidDataException("local_size");
            using var zip = new ZipArchive(stream, ZipArchiveMode.Read);
            foreach (var item in zip.Entries)
            {
                if (((item.ExternalAttributes >> 16) & 0xf000) == 0xa000 ||
                    (item.ExternalAttributes & (int)FileAttributes.ReparsePoint) != 0)
                    throw new InvalidDataException();
                var dir = item.FullName.EndsWith('/');
                var name = (dir ? item.FullName[..^1] : item.FullName).Normalize();
                if (!Accept(name, dir) || dir) continue;
                using var input = item.Open();
                Add(name, input, item.Length);
            }
        }
        var pages = files.Keys.Where(p => Path.GetFileName(p).ToLowerInvariant() is "wallpaper.html" or "index.html")
            .GroupBy(p => p.Count(c => c == '/')).OrderBy(g => g.Key).FirstOrDefault();
        if (pages == null || pages.Select(p => Path.GetDirectoryName(p)).Distinct().Count() != 1)
            throw new InvalidDataException();
        var entry = pages.OrderByDescending(p => Path.GetFileName(p).Equals("wallpaper.html", StringComparison.OrdinalIgnoreCase)).First();
        string html;
        try { html = new UTF8Encoding(false,true).GetString(files[entry]); }
        catch (DecoderFallbackException) { throw new InvalidDataException(); }
        if (html.Contains('\0') || !html.Contains('<') || !html.Contains('>')) throw new InvalidDataException();
        using var output = new MemoryStream();
        output.Write("<!--wallpaper-package-v1-->\n"u8);
        JsonSerializer.Serialize(output, new {entry, files});
        if (output.Length > SavedLimit) throw new InvalidDataException("local_size");
        return output.ToArray();
    }

    private static void RejectLink(string path)
    {
        if ((File.GetAttributes(path) & FileAttributes.ReparsePoint) != 0) throw new InvalidDataException();
    }

    private void Walk(string directory, string prefix)
    {
        foreach (var path in Directory.EnumerateFileSystemEntries(directory))
        {
            RejectLink(path);
            var name = prefix + Path.GetFileName(path).Normalize();
            var dir = Directory.Exists(path);
            if (!Accept(name, dir)) continue;
            if (dir) { Walk(path, name + "/"); continue; }
            using var input = File.OpenRead(path);
            Add(name, input, input.Length);
        }
    }

    private bool Accept(string name, bool dir)
    {
        var parts = name.Split('/');
        if (++visited > 1024 || parts.Length > 24 || Encoding.UTF8.GetByteCount(name) > 768)
            throw new InvalidDataException("local_size");
        if (name.Contains('\\') || name.Contains(':') || name.Any(char.IsControl)
            || parts.Any(p => p is "" or "." or "..")) throw new InvalidDataException();
        if (parts.Any(p => p.StartsWith('.') || p == "__MACOSX")) return false;
        if (!names.Add(name)) throw new InvalidDataException();
        return dir || Types.Contains(Path.GetExtension(name).TrimStart('.').ToLowerInvariant());
    }

    private void Add(string path, Stream input, long length)
    {
        if (length < 0 || length > remaining) throw new InvalidDataException("local_size");
        var bytes = new byte[(int)length];
        input.ReadExactly(bytes);
        if (input.ReadByte() != -1) throw new InvalidDataException();
        remaining -= bytes.Length;
        files.Add(path, bytes);
    }
}
