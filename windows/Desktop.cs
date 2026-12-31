using LiveWallpaper.Platform;

namespace LiveWallpaper;

internal sealed class Desktop : IDisposable
{
    private readonly DesktopWindowHost host = new();
    private List<Surface> windows = [];
    private bool disposed;
    internal bool Healthy => windows.Count == Screen.AllScreens.Length && windows.All(w => w.Attached);

    internal async Task ReplaceAsync(Wallpaper item, Action persist)
    {
        List<Surface> incoming = [];
        try
        {
            foreach (var screen in Screen.AllScreens)
            {
                ObjectDisposedException.ThrowIf(disposed, this);
                var window = new Surface(host,screen.Bounds);
                incoming.Add(window);
                await window.StartAsync(item);
            }
            ObjectDisposedException.ThrowIf(disposed, this);
            if (incoming.Count == 0 || incoming.Any(w => !w.Attached))
                throw new InvalidOperationException(Assets.Text("error.desktop"));
            persist();
            var old = windows;
            windows = incoming;
            incoming = [];
            foreach (var window in old) window.Dispose();
        }
        finally { foreach (var window in incoming) window.Dispose(); }
    }

    internal void Stop()
    {
        foreach (var window in windows) window.Dispose();
        windows.Clear();
    }

    public void Dispose()
    {
        disposed = true;
        Stop();
        host.Dispose();
    }

    private sealed class Surface : Form
    {
        private readonly Player player = new();
        private readonly DesktopWindowHost host;
        private readonly Rectangle bounds;
        private bool attached, failed;
        internal bool Attached => attached && !failed && IsHandleCreated && host.IsAttached(Handle);
        protected override bool ShowWithoutActivation => true;

        internal Surface(DesktopWindowHost host, Rectangle screen)
        {
            this.host = host;
            bounds = screen;
            AutoScaleMode = AutoScaleMode.None;
            FormBorderStyle = FormBorderStyle.None;
            StartPosition = FormStartPosition.Manual;
            ShowInTaskbar = false;
            BackColor = Color.Black;
            player.Interrupted += () => failed = true;
            Controls.Add(player);
        }

        internal async Task StartAsync(Wallpaper item)
        {
            // WebView2 needs a live top-level window before SetParent moves it under Explorer.
            Bounds = new Rectangle(-32000,-32000,320,180);
            Show();
            try { await player.LoadAsync(item); }
            finally { Hide(); Bounds = bounds; }
            if (!host.TryAttach(Handle,bounds,out _))
                throw new InvalidOperationException(Assets.Text("error.desktop"));
            attached = true;
            Show();
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing && attached && IsHandleCreated)
            {
                attached = false;
                Hide();
                host.Detach(Handle);
            }
            base.Dispose(disposing);
        }
    }
}
