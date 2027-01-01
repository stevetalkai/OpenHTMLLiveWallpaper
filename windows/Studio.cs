using Microsoft.Web.WebView2.Core;
using Microsoft.Win32;

namespace LiveWallpaper;

internal sealed partial class Studio : Form
{
    private readonly Library library;
    private readonly Desktop desktop = new();
    private readonly NotifyIcon tray;
    private readonly System.Windows.Forms.Timer refresh = new() { Interval=3500 };
    private readonly System.Windows.Forms.Timer reset = new() { Interval=2000 };
    private Player? preview;
    private Wallpaper? selected, active;
    private bool busy, closing, ready, needsRefresh;

    internal Studio(string root)
    {
        library = new Library(root);
        BuildLayout();
        tray = new NotifyIcon {
            Text = Text, Icon = Icon, Visible = true, ContextMenuStrip = new ContextMenuStrip()
        };
        tray.ContextMenuStrip.Items.Add(T("show"),null,(_,_) => Reveal());
        tray.ContextMenuStrip.Items.Add(T("choose"),null,(_,_) => { Reveal(); Browse(); });
        tray.ContextMenuStrip.Items.Add(T("stop"),null,(_,_) => Stop());
        tray.ContextMenuStrip.Items.Add(T("quit"),null,(_,_) => { closing = true; Close(); });
        tray.DoubleClick += (_,_) => Reveal();
        browse.Click += (_,_) => Browse();
        sample.Click += (_,_) => SelectItem(Wallpaper.Example);
        previous.Click += (_,_) => SelectItem(library.Custom);
        cancel.Click += (_,_) => SelectItem(() => active ?? library.Last());
        stop.Click += (_,_) => Stop();
        prompt.Click += (_,_) =>
        {
            try { Clipboard.SetText(Assets.Prompt); prompt.Text=T("copied"); reset.Stop(); reset.Start(); }
            catch (Exception e) { Report(e); }
        };
        reset.Tick += (_,_) => { reset.Stop(); prompt.Text=T("prompt"); };
        apply.Click += async (_,_) => await ApplyAsync();
        VisibleChanged += (_,_) => PausePreview();
        Resize += (_,_) => PausePreview();
        Shown += async (_,_) =>
        {
            var resume = false;
            Wallpaper saved;
            try
            {
                library.Open();
                resume = library.Playing;
                if (resume) library.SetPlaying(false);
                saved = library.Last();
            }
            catch (Exception e) { Report(e); saved = Wallpaper.Example(); resume=false; }
            await PreviewAsync(saved);
            if (resume && ready && !closing) await ApplyAsync();
            if (!closing) refresh.Start();
        };
        SystemEvents.DisplaySettingsChanged += DisplayChanged;
        refresh.Tick += async (_,_) =>
        {
            if (busy || active is null || closing || !needsRefresh && desktop.Healthy) return;
            needsRefresh = false;
            SetBusy(true);
            try { await desktop.ReplaceAsync(active, () => {}); }
            catch (Exception e) { SetBusy(false); Stop(); Reveal(); Report(e); }
            finally { SetBusy(false); }
        };
        SetBusy(true);
    }

    private void DisplayChanged(object? sender, EventArgs e)
    {
        if (IsHandleCreated && !closing) BeginInvoke(() => needsRefresh=true);
    }

    private void Reveal()
    {
        if (closing) return;
        Show();
        if (WindowState == FormWindowState.Minimized) WindowState=FormWindowState.Normal;
        Activate();
    }

    private void Browse()
    {
        if (busy) return;
        var menu = new ContextMenuStrip();
        menu.Items.Add(T("file"), null, (_,_) => Pick(false));
        menu.Items.Add(T("folder"), null, (_,_) => {
            using var picker = new FolderBrowserDialog { Description=T("choose.hint"), UseDescriptionForTitle=true, ShowNewFolderButton=false };
            if (picker.ShowDialog(this) == DialogResult.OK)
            {
                string path = picker.SelectedPath;
                SelectItem(() => Wallpaper.Read(path));
            }
        });
        menu.Items.Add(T("zip"), null, (_,_) => Pick(true));
        menu.Closed += (_,_) => BeginInvoke(() => menu.Dispose());
        menu.Show(browse,0,browse.Height);
    }

    private void Pick(bool zip)
    {
        if (busy) return;
        using var dialog = new OpenFileDialog { Filter=zip ? "ZIP (*.zip)|*.zip" : T("filter"), Title=T("choose.hint"), CheckFileExists=true };
        if (dialog.ShowDialog(this) == DialogResult.OK)
        {
            string path = dialog.FileName;
            SelectItem(() => Wallpaper.Read(path));
        }
    }

    private async void SelectItem(Func<Wallpaper> load)
    {
        if (busy || closing) return;
        SetBusy(true);
        try { var item = await Task.Run(load); if (!closing) await PreviewAsync(item); }
        catch (Exception e) { Report(e); SetBusy(false); }
    }

    private void PausePreview() => preview?.Pause(!Visible || WindowState==FormWindowState.Minimized);

    private async Task PreviewAsync(Wallpaper item)
    {
        SetBusy(true);
        var incoming = new Player();
        try
        {
            scene.Controls.Add(incoming);
            incoming.BringToFront();
            await incoming.LoadAsync(item);
            if (closing) { incoming.Dispose(); return; }
            preview?.Dispose();
            preview = incoming;
            preview.Interrupted += () =>
            {
                if (closing || incoming != preview) return;
                ready=false;
                SetBusy(false);
                hint.Text=T("preview.failed");
                hint.BringToFront();
            };
            PausePreview();
            selected = item;
            ready = true;
            filename.Text = item.Name;
        }
        catch (Exception e)
        {
            incoming.Dispose();
            if (preview == null) hint.Text=T("preview.failed");
            Report(e, "error.playback");
        }
        finally { SetBusy(false); }
    }

    private async Task ApplyAsync()
    {
        if (busy || !ready || selected is not {} item) return;
        SetBusy(true);
        try
        {
            await desktop.ReplaceAsync(item,() => library.Apply(item));
            active=item;
        }
        catch (Exception e) { Report(e, "error.desktop"); }
        finally { SetBusy(false); }
    }

    private void Stop()
    {
        if (busy) return;
        desktop.Stop();
        active=null;
        try { library.SetPlaying(false); } catch (Exception e) { Report(e,"error.save"); }
        SetBusy(false);
    }

    private void SetBusy(bool value)
    {
        if (closing || IsDisposed) return;
        busy=value;
        browse.Enabled=!busy;
        sample.Enabled=!busy && (selected?.Sample!=true || !ready);
        previous.Visible=library.HasCustom;
        previous.Enabled=!busy;
        cancel.Visible=active != null && active != selected;
        stop.Visible=active != null;
        cancel.Enabled=stop.Enabled=!busy;
        apply.Enabled=!busy && ready && active!=selected;
        status.Text=active==null?T("preview"):string.Format(T("playing"),active.Name);
    }

    private void Report(Exception e,string fallback="error.unreadable")
    {
        if (closing || IsDisposed) return;
        var message=e switch
        {
            WebView2RuntimeNotFoundException=>T("error.webview"),
            InvalidDataException when e.Message == T("error.size") || e.Message == T("error.format")=>e.Message,
            IOException or UnauthorizedAccessException when fallback=="error.desktop"=>T("error.save"),
            _=>T(fallback)
        };
        MessageBox.Show(this,message,T("error.title"),MessageBoxButtons.OK,MessageBoxIcon.Warning);
    }

    protected override void OnFormClosing(FormClosingEventArgs e)
    {
        if (!closing && e.CloseReason==CloseReason.UserClosing && active!=null)
        {
            e.Cancel=true;
            Hide();
            return;
        }
        closing=true;
        SystemEvents.DisplaySettingsChanged-=DisplayChanged;
        refresh.Dispose(); reset.Dispose();
        tray.Visible=false;
        tray.ContextMenuStrip?.Dispose();
        tray.Dispose();
        desktop.Dispose();
        base.OnFormClosing(e);
    }
}
