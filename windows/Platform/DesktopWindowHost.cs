using System.Drawing;
using System.Runtime.InteropServices;

namespace LiveWallpaper.Platform;

public sealed class DesktopWindowHost : IDisposable
{
    private const uint SpawnWorkerMessage = 0x052C;
    private const uint ExplorerMessageTimeoutMilliseconds = 1_000;
    private readonly Dictionary<nint, Attachment> attachments = [];
    private bool disposed;

    public bool TryAttach(nint child, Rectangle screenBounds, out string? error)
    {
        ObjectDisposedException.ThrowIf(disposed, this);
        error = null;

        if (child == 0 || !NativeMethods.IsWindow(child))
        {
            error = "platform.desktop.invalid_window";
            return false;
        }

        if (attachments.TryGetValue(child, out Attachment existing))
        {
            if (IsAttachmentValid(child, existing))
                return true;

            Restore(child, existing);
            attachments.Remove(child);
        }

        bool wasVisible = NativeMethods.IsWindowVisible(child);
        NativeMethods.ShowWindow(child, NativeMethods.SwHide);

        if (!TryFindDesktop(out DesktopTarget target, out error))
            return false;


        if (!TryReadWindowState(child, wasVisible, out Attachment original, out error))
            return false;

        long attachedStyle = (original.Style | NativeMethods.WsChild) &
            ~(NativeMethods.WsPopup | NativeMethods.WsCaption | NativeMethods.WsThickFrame |
              NativeMethods.WsMinimizeBox | NativeMethods.WsMaximizeBox | NativeMethods.WsSysMenu);
        // Layered + transparent passes mouse input through to Explorer, including
        // WebView2's child windows.
        long attachedExStyle = original.ExStyle | NativeMethods.WsExLayered |
            NativeMethods.WsExTransparent | NativeMethods.WsExNoActivate;

        if (!TrySetWindowLong(child, NativeMethods.GwlStyle, attachedStyle, out error) ||
            !TrySetWindowLong(child, NativeMethods.GwlExStyle, attachedExStyle, out error))
        {
            Restore(child, original);
            return false;
        }

        NativeMethods.SetLastError(0);
        nint previousParent = NativeMethods.SetParent(child, target.Parent);
        int parentError = Marshal.GetLastWin32Error();
        if (previousParent == 0 && parentError != 0)
        {
            error = "platform.desktop.set_parent_failed";
            Restore(child, original);
            return false;
        }

        NativeMethods.Point location = new() { X = screenBounds.Left, Y = screenBounds.Top };
        NativeMethods.SetLastError(0);
        bool mapped = NativeMethods.MapWindowPoints(0, target.Parent, ref location, 1);
        int mapError = Marshal.GetLastWin32Error();
        if (!mapped && mapError != 0)
        {
            error = "platform.desktop.map_position_failed";
            Restore(child, original);
            return false;
        }

        nint zOrder = target.IsRaisedDesktop ? target.ShellView : NativeMethods.HwndBottom;
        if (!NativeMethods.SetWindowPos(child, zOrder, location.X, location.Y, screenBounds.Width,
                screenBounds.Height, NativeMethods.SwpNoActivate | NativeMethods.SwpNoOwnerZOrder |
                NativeMethods.SwpFrameChanged))
        {
            error = "platform.desktop.position_failed";
            Restore(child, original);
            return false;
        }

        if (!NativeMethods.SetLayeredWindowAttributes(child, 0, 255, NativeMethods.LwaAlpha))
        {
            error = "platform.desktop.composition_failed";
            Restore(child, original);
            return false;
        }

        attachments.Add(child, original with { DesktopParent = target.Parent, ExplorerRoot = target.ExplorerRoot });
        NativeMethods.ShowWindow(child, NativeMethods.SwShowNoActivate);
        return true;
    }

    public bool IsAttached(nint child) =>
        !disposed && attachments.TryGetValue(child, out Attachment state) && IsAttachmentValid(child, state);

    public void Detach(nint child)
    {
        if (!attachments.Remove(child, out Attachment state))
            return;

        Restore(child, state);
    }

    public void Dispose()
    {
        if (disposed)
            return;

        foreach ((nint child, Attachment state) in attachments.ToArray())
            Restore(child, state);

        attachments.Clear();
        disposed = true;
    }

    private static bool TryFindDesktop(out DesktopTarget target, out string? error)
    {
        target = default;
        error = null;
        nint progman = NativeMethods.FindWindow("Progman", null);
        if (progman == 0)
        {
            error = "platform.desktop.explorer_unavailable";
            return false;
        }

        // 0x052C is an undocumented Explorer message. Both parameter forms are used by
        // currently supported Windows desktop layouts; every send is bounded by a timeout.
        if (!TrySendWorkerMessage(progman, new nint(0xD), new nint(0x1)) &&
            !TrySendWorkerMessage(progman, 0, 0))
        {
            error = "platform.desktop.explorer_timeout";
            return false;
        }

        nint shellView = NativeMethods.FindWindowEx(progman, 0, "SHELLDLL_DefView", null);
        nint shellContainer = progman;
        if (shellView == 0)
        {
            NativeMethods.EnumWindows((window, _) =>
            {
                nint view = NativeMethods.FindWindowEx(window, 0, "SHELLDLL_DefView", null);
                if (view == 0)
                    return true;
                shellContainer = window;
                shellView = view;
                return false;
            }, 0);
        }

        if (shellView == 0)
        {
            error = "platform.desktop.icon_host_unavailable";
            return false;
        }

        long progmanExStyle = ReadWindowLong(progman, NativeMethods.GwlExStyle, out bool styleRead);
        bool raisedDesktop = shellContainer == progman && styleRead &&
            (progmanExStyle & NativeMethods.WsExNoRedirectionBitmap) != 0;
        if (raisedDesktop)
        {
            target = new DesktopTarget(progman, progman, shellView, true);
            return true;
        }

        nint worker = NativeMethods.FindWindowEx(0, shellContainer, "WorkerW", null);
        if (worker == 0)
            worker = NativeMethods.FindWindowEx(progman, 0, "WorkerW", null);
        if (worker == 0)
        {
            error = "platform.desktop.background_host_unavailable";
            return false;
        }

        target = new DesktopTarget(worker, progman, shellView, false);
        return true;
    }

    private static bool TrySendWorkerMessage(nint progman, nint wParam, nint lParam)
    {
        NativeMethods.SetLastError(0);
        return NativeMethods.SendMessageTimeoutW(progman, SpawnWorkerMessage, wParam, lParam,
            NativeMethods.SmtoAbortIfHung | NativeMethods.SmtoErrorOnExit,
            ExplorerMessageTimeoutMilliseconds, out _) != 0;
    }

    private static bool TryReadWindowState(nint child, bool wasVisible, out Attachment state, out string? error)
    {
        state = default;
        error = null;
        long style = ReadWindowLong(child, NativeMethods.GwlStyle, out bool styleRead);
        long exStyle = ReadWindowLong(child, NativeMethods.GwlExStyle, out bool exStyleRead);
        if (!styleRead || !exStyleRead || !NativeMethods.GetWindowRect(child, out NativeMethods.Rect rect))
        {
            error = "platform.desktop.read_window_state_failed";
            return false;
        }

        NativeMethods.SetLastError(0);
        nint parent = NativeMethods.GetParent(child);
        int parentError = Marshal.GetLastWin32Error();
        if (parent == 0 && parentError != 0)
        {
            error = "platform.desktop.read_parent_failed";
            return false;
        }

        state = new Attachment(parent, style, exStyle, rect, wasVisible, 0, 0);
        return true;
    }

    private static bool IsAttachmentValid(nint child, Attachment state) =>
        NativeMethods.IsWindow(child) && NativeMethods.IsWindow(state.DesktopParent) &&
        NativeMethods.IsWindow(state.ExplorerRoot) &&
        NativeMethods.FindWindow("Progman", null) == state.ExplorerRoot &&
        NativeMethods.GetParent(child) == state.DesktopParent;

    private static void Restore(nint child, Attachment state)
    {
        if (!NativeMethods.IsWindow(child))
            return;

        NativeMethods.ShowWindow(child, NativeMethods.SwHide);
        TrySetWindowLong(child, NativeMethods.GwlStyle, state.Style, out _);
        TrySetWindowLong(child, NativeMethods.GwlExStyle, state.ExStyle, out _);
        NativeMethods.SetLastError(0);
        nint originalParent = NativeMethods.IsWindow(state.OriginalParent) ? state.OriginalParent : 0;
        NativeMethods.SetParent(child, originalParent);
        NativeMethods.Point location = new() { X = state.Rectangle.Left, Y = state.Rectangle.Top };
        NativeMethods.SetLastError(0);
        NativeMethods.MapWindowPoints(0, originalParent, ref location, 1);
        int width = Math.Max(0, state.Rectangle.Right - state.Rectangle.Left);
        int height = Math.Max(0, state.Rectangle.Bottom - state.Rectangle.Top);
        NativeMethods.SetWindowPos(child, 0, location.X, location.Y, width, height,
            NativeMethods.SwpNoActivate | NativeMethods.SwpNoOwnerZOrder | NativeMethods.SwpFrameChanged);
    }

    private static long ReadWindowLong(nint window, int index, out bool succeeded)
    {
        NativeMethods.SetLastError(0);
        nint value = NativeMethods.GetWindowLongPtrW(window, index);
        succeeded = value != 0 || Marshal.GetLastWin32Error() == 0;
        return value.ToInt64();
    }

    private static bool TrySetWindowLong(nint window, int index, long value, out string? error)
    {
        NativeMethods.SetLastError(0);
        nint result = NativeMethods.SetWindowLongPtrW(window, index, new nint(value));
        int lastError = Marshal.GetLastWin32Error();
        if (result != 0 || lastError == 0)
        {
            error = null;
            return true;
        }

        error = "platform.desktop.set_style_failed";
        return false;
    }

    private readonly record struct DesktopTarget(nint Parent, nint ExplorerRoot, nint ShellView, bool IsRaisedDesktop);
    private readonly record struct Attachment(
        nint OriginalParent, long Style, long ExStyle, NativeMethods.Rect Rectangle, bool WasVisible,
        nint DesktopParent, nint ExplorerRoot);
}
