using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;
using System.Drawing;

namespace LiveWallpaper;

internal sealed class Player : WebView2
{
    private const string Address = "https://wallpaper.invalid/index.html";
    private static Task<CoreWebView2Environment>? environment;
    private byte[]? page;
    private bool configured;
    private bool ready;
    private bool paused;
    internal event Action? Interrupted;
    internal static string ProfilePath { get; set; } = string.Empty;

    internal Player()
    {
        Dock = DockStyle.Fill;
        DefaultBackgroundColor = Color.FromArgb(9,25,57);
        AllowExternalDrop = false;
        TabStop = false;
    }

    internal async Task LoadAsync(Wallpaper item)
    {
        ready = false;
        page = item.PlayerPage();
        environment ??= CoreWebView2Environment.CreateAsync(null,ProfilePath);
        var env = await environment.WaitAsync(TimeSpan.FromSeconds(20));
        if (IsDisposed) throw new OperationCanceledException();
        await EnsureCoreWebView2Async(env).WaitAsync(TimeSpan.FromSeconds(20));
        if (IsDisposed) throw new OperationCanceledException();
        var core = CoreWebView2;
        if (!configured)
        {
            Configure(core,env);
            configured = true;
        }
        var done = new TaskCompletionSource<bool>(TaskCreationOptions.RunContinuationsAsynchronously);
        void Completed(object? sender, CoreWebView2NavigationCompletedEventArgs e)
            => done.TrySetResult(e.IsSuccess);
        core.NavigationCompleted += Completed;
        try
        {
            core.Navigate(Address);
            if (!await done.Task.WaitAsync(TimeSpan.FromSeconds(12))) throw new InvalidDataException();
            for (int i=0;i<100;i++)
            {
                if (IsDisposed) throw new OperationCanceledException();
                string state = await core.ExecuteScriptAsync("window.wallStatus").WaitAsync(TimeSpan.FromSeconds(2));
                if (state == "\"ready\"")
                {
                    ready = true;
                    Pause(paused);
                    return;
                }
                if (state == "\"failed\"") break;
                await Task.Delay(100);
            }
            throw new InvalidDataException(Assets.Text("error.playback"));
        }
        finally
        {
            if (!IsDisposed) core.NavigationCompleted -= Completed;
        }
    }

    private void Configure(CoreWebView2 core, CoreWebView2Environment env)
    {
        var options = core.Settings;
        options.AreDefaultContextMenusEnabled = false;
        options.AreDefaultScriptDialogsEnabled = false;
        options.AreDevToolsEnabled = false;
        options.AreBrowserAcceleratorKeysEnabled = false;
        options.AreHostObjectsAllowed = false;
        options.IsWebMessageEnabled = false;
        options.IsStatusBarEnabled = false;
        options.IsZoomControlEnabled = false;
        options.IsGeneralAutofillEnabled = false;
        options.IsPasswordAutosaveEnabled = false;
        options.IsPinchZoomEnabled = false;
        core.IsMuted = true;
        core.PermissionRequested += (_, e) => e.State = CoreWebView2PermissionState.Deny;
        core.DownloadStarting += (_, e) => e.Cancel = true;
        core.NewWindowRequested += (_, e) => e.Handled = true;
        core.LaunchingExternalUriScheme += (_, e) => e.Cancel = true;
        core.NavigationStarting += (_, e) => e.Cancel = e.Uri != Address;
        core.FrameNavigationStarting += (_, e) => e.Cancel = e.Uri is not ("about:srcdoc" or "about:blank");
        core.ProcessFailed += (_, _) => { if (!IsDisposed) Interrupted?.Invoke(); };
        core.AddWebResourceRequestedFilter("*", CoreWebView2WebResourceContext.All,
            CoreWebView2WebResourceRequestSourceKinds.All);
        core.WebResourceRequested += (_, e) =>
        {
            if (e.Request.Uri == Address && e.ResourceContext == CoreWebView2WebResourceContext.Document && page != null)
            {
                e.Response = env.CreateWebResourceResponse(new MemoryStream(page,false), 200, "OK",
                    "Content-Type: text/html; charset=utf-8\r\nCache-Control: no-store\r\nPermissions-Policy: camera=(), microphone=(), geolocation=()");
            }
            else if (!e.Request.Uri.StartsWith("data:",StringComparison.OrdinalIgnoreCase) &&
                     !e.Request.Uri.StartsWith("blob:",StringComparison.OrdinalIgnoreCase))
                e.Response = env.CreateWebResourceResponse(null,403,"Blocked","");
        };
    }

    internal async void Pause(bool value)
    {
        paused = value;
        if (!ready || IsDisposed) return;
        try { await CoreWebView2.ExecuteScriptAsync(value ? "setPlayback(true)" : "setPlayback(false)"); }
        catch (Exception) when (IsDisposed || !IsHandleCreated) {}
        catch (Exception) { Interrupted?.Invoke(); }
    }
}
