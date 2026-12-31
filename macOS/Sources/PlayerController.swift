import AppKit
import WebKit

@MainActor
final class PlayerController: NSViewController, WKNavigationDelegate, WKUIDelegate {
    let wallpaper: Wallpaper
    var onResult: ((Bool) -> Void)?
    private var check: Task<Void, Never>?
    private(set) var web: WKWebView!
    private var ready = false
    private var paused = false
    private var finished = false

    init(_ wallpaper: Wallpaper) {
        self.wallpaper = wallpaper
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    override func loadView() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.mediaTypesRequiringUserActionForPlayback = .all
        config.preferences.javaScriptCanOpenWindowsAutomatically = false
        config.preferences.isElementFullscreenEnabled = false
        web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = self
        web.uiDelegate = self
        web.allowsBackForwardNavigationGestures = false
        view = web
        do {
            let page = try wallpaper.playerPage()
            // WebKit needs the network-client entitlement to launch its helper processes.
            // Install a blocking rule before supplying any untrusted markup.
            let rules = #"[{"trigger":{"url-filter":"^[a-z]+://"},"action":{"type":"block"}}]"#
            WKContentRuleListStore.default().compileContentRuleList(
                forIdentifier: "OfflineOnly", encodedContentRuleList: rules
            ) { [weak self] list, _ in
                guard let self, !self.finished else { return }
                guard let list else { self.finish(false); return }
                self.web.configuration.userContentController.add(list)
                self.web.loadHTMLString(page, baseURL: nil)
            }
            check = Task { [weak self] in
                for _ in 0..<100 {
                    try? await Task.sleep(nanoseconds: 100_000_000)
                    guard !Task.isCancelled, let self, !self.finished else { return }
                    self.pollStatus()
                }
                self?.finish(false)
            }
        } catch {
            Task { [weak self] in self?.finish(false) }
        }
    }

    private var checking = false
    private func pollStatus() {
        guard !checking else { return }
        checking = true
        web.evaluateJavaScript("window.wallStatus") { [weak self] value, _ in
            self?.checking = false
            if value as? String == "ready" { self?.finish(true) }
            if value as? String == "failed" { self?.finish(false) }
        }
    }

    func setPaused(_ value: Bool) {
        paused = value
        if ready { web.evaluateJavaScript("window.setPlayback(\(value),30)", completionHandler: nil) }
    }

    func shutDown() {
        check?.cancel()
        finished = true
        onResult = nil
        web?.navigationDelegate = nil
        web?.uiDelegate = nil
        web?.stopLoading()
        web?.loadHTMLString("", baseURL: nil)
    }

    private func finish(_ success: Bool) {
        guard !finished else { return }
        check?.cancel()
        finished = true
        ready = success
        if success { setPaused(paused) }
        onResult?(success)
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void) {
        let location = action.request.url?.absoluteString ?? ""
        let allowed = action.targetFrame != nil && !action.shouldPerformDownload &&
            (location == "about:blank" || location == "about:srcdoc")
        decisionHandler(allowed ? .allow : .cancel)
    }

    func webView(_ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping @MainActor ([URL]?) -> Void) { completionHandler(nil) }

    func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin,
                 initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType,
                 decisionHandler: @escaping @MainActor (WKPermissionDecision) -> Void) {
        decisionHandler(.deny)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { finish(false) }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { finish(false) }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        if ready { onResult?(false) } else { finish(false) }
    }
}
