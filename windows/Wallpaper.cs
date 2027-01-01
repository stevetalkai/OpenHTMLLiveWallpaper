using System.Globalization;
using System.Reflection;
using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;

namespace LiveWallpaper;

internal static class Assets
{
    private static readonly bool Chinese = CultureInfo.CurrentUICulture.TwoLetterISOLanguageName == "zh";
    private static readonly Dictionary<string, string> Labels =
        JsonSerializer.Deserialize<Dictionary<string,string>>(Read(Chinese ? "zh.json" : "en.json"))!;

    internal static string Text(string key) => Labels[key];
    internal static string Prompt => Read(Chinese ? "prompt-zh.txt" : "prompt-en.txt");

    internal static string Read(string key)
    {
        using var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream(key)
            ?? throw new FileNotFoundException(key);
        using var reader = new StreamReader(stream, Encoding.UTF8);
        return reader.ReadToEnd();
    }
}

internal sealed record Wallpaper(string Name, string Html, bool Sample = false)
{
    internal const int Limit = 16 * 1024 * 1024;
    internal static Wallpaper Example() => new(Assets.Text("sample"), Assets.Read("wallpaper.html"), true);
    internal byte[] PlayerPage()
    {
        string data = Convert.ToBase64String(Encoding.UTF8.GetBytes(Html));
        return Encoding.UTF8.GetBytes(Assets.Read("player.html").Replace("__WALLPAPER_BASE64__", data));
    }

    internal static Wallpaper Read(string path, string? originalName = null)
    {
        if (originalName == null && WallpaperFolder.Matches(path))
            return new(Path.GetFileName(Path.TrimEndingDirectorySeparator(path)), Encoding.UTF8.GetString(WallpaperFolder.Read(path)));
        if (Path.GetExtension(path).ToLowerInvariant() is not (".html" or ".htm"))
            throw new InvalidDataException(Assets.Text("error.format"));
        using var file = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.Read);
        if (file.Length > (originalName == null ? Limit : WallpaperFolder.SavedLimit)) throw new InvalidDataException(Assets.Text("error.size"));
        var bytes = new byte[(int)file.Length];
        file.ReadExactly(bytes);
        string html;
        try { html = new UTF8Encoding(false,true).GetString(bytes); }
        catch (DecoderFallbackException) { throw new InvalidDataException(Assets.Text("error.format")); }
        if (html.Contains('\0') || !Regex.IsMatch(html, "<[a-zA-Z!][^>]*>", RegexOptions.NonBacktracking))
            throw new InvalidDataException(Assets.Text("error.format"));
        return new(originalName ?? Path.GetFileName(path), html);
    }
}

internal sealed class Library(string directory)
{
    private string SettingsPath => Path.Combine(directory, "selection.json");
    private sealed record State(bool Playing = false, bool Sample = true, string? Name = null, string? Copy = null);
    private State settings = new();
    internal bool Playing => settings.Playing;
    internal bool HasCustom => settings.Copy is not null && File.Exists(CopyPath(settings.Copy));
    private string CopyPath(string id) => Path.Combine(directory, Guid.ParseExact(id,"N").ToString("N") + ".html");

    internal void Open()
    {
        Directory.CreateDirectory(directory);
        if (!File.Exists(SettingsPath)) return;
        var saved = JsonSerializer.Deserialize<State>(File.ReadAllText(SettingsPath)) ?? new();
        if (saved.Copy is not null && !Guid.TryParseExact(saved.Copy, "N", out _)) throw new InvalidDataException();
        settings = saved;
    }

    internal Wallpaper Custom() => Wallpaper.Read(CopyPath(settings.Copy!), settings.Name);
    internal Wallpaper Last() => settings.Sample ? Wallpaper.Example() : Custom();
    internal void SetPlaying(bool value) => Save(settings with { Playing = value });

    internal void Apply(Wallpaper item)
    {
        if (item.Sample) { Save(settings with { Playing = true, Sample = true }); return; }
        var id = Guid.NewGuid().ToString("N");
        string? old = settings.Copy;
        try
        {
            File.WriteAllText(CopyPath(id),item.Html,new UTF8Encoding(false));
            Save(new State(true,false,item.Name,id));
        }
        catch { TryRemove(id); throw; }
        if (old != null) TryRemove(old);
    }

    private void TryRemove(string id)
    {
        try { File.Delete(CopyPath(id)); } catch (IOException) {} catch (UnauthorizedAccessException) {}
    }

    private void Save(State next)
    {
        string temp = Path.Combine(directory, "selection.tmp");
        File.WriteAllText(temp, JsonSerializer.Serialize(next));
        File.Move(temp, SettingsPath, true);
        settings = next;
    }
}
