namespace LiveWallpaper;

internal static class Program
{
    [STAThread]
    private static int Main(string[] args)
    {
        ApplicationConfiguration.Initialize();
        if (args is ["--self-test"]) return PlaybackCheck.Run(false);
        if (args is ["--desktop-test"]) return PlaybackCheck.Run(true);
        using var instance = new Mutex(true,@"Local\OpenHTMLLiveWallpaper.stevetalkai",out bool first);
        if (!first) { RevealExisting(); return 0; }
        string root=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"OpenHTMLLiveWallpaper");
        Player.ProfilePath=Path.Combine(root,"Player");
        Application.Run(new Studio(root));
        return 0;
    }

    private static void RevealExisting()
    {
        using var current=System.Diagnostics.Process.GetCurrentProcess();
        foreach (var other in System.Diagnostics.Process.GetProcessesByName(current.ProcessName))
        {
            using (other)
            {
                if (current.Id==other.Id || current.SessionId!=other.SessionId) continue;
                var window = Platform.NativeMethods.FindWindow(null,Assets.Text("title"));
                if (window!=0) Platform.NativeMethods.ShowWindow(window,9);
            }
        }
    }
}
