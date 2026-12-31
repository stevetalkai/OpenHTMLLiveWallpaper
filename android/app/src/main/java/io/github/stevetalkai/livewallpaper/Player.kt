package io.github.stevetalkai.livewallpaper

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Color
import android.os.Handler
import android.os.Looper
import android.util.Base64
import android.view.View
import android.view.ViewGroup
import android.webkit.*
import java.io.ByteArrayInputStream
import java.util.concurrent.Executors

/** No INTERNET permission, file access, JavascriptInterface, persistent storage or outside navigation. */
@SuppressLint("SetJavaScriptEnabled")
class Player(private val context: Context, private val result: (Boolean) -> Unit) {
    private val handler = Handler(Looper.getMainLooper())
    private val io = Executors.newSingleThreadExecutor()
    private val library = Library(context)
    private var serial = 0
    private var ready = false
    private var paused = false
    private var closed = false
    private var completed = false
    private var gone = false
    private var url = ""
    var scene: Scene? = null
        private set
    val view = WebView(context).apply {
        setBackgroundColor(Color.rgb(9,25,57))
        isHorizontalScrollBarEnabled = false
        isVerticalScrollBarEnabled = false
        overScrollMode = View.OVER_SCROLL_NEVER
        isLongClickable = false
        setOnLongClickListener { true }
        importantForAutofill = View.IMPORTANT_FOR_AUTOFILL_NO_EXCLUDE_DESCENDANTS
        settings.apply {
            javaScriptEnabled = true
            allowFileAccess = false
            allowContentAccess = false
            blockNetworkLoads = true
            domStorageEnabled = false
            mediaPlaybackRequiresUserGesture = true
            javaScriptCanOpenWindowsAutomatically = false
            mixedContentMode = WebSettings.MIXED_CONTENT_NEVER_ALLOW
            cacheMode = WebSettings.LOAD_NO_CACHE
            setSupportMultipleWindows(true)
        }
        webChromeClient = object: WebChromeClient() {
            override fun onPermissionRequest(request: PermissionRequest) = request.deny()
        }
        setDownloadListener { _,_,_,_,_ -> }
    }

    fun load(next: Scene) {
        if (closed || gone) return
        val current = ++serial
        scene = next
        ready = false
        completed = false
        handler.removeCallbacksAndMessages(null)
        view.stopLoading()
        handler.postDelayed({ if (serial == current && !completed) finish(false) },15000)
        io.execute {
            val data = runCatching {
                val template = context.assets.open("player.html").bufferedReader().use { it.readText() }
                template.replace("__WALLPAPER_BASE64__",Base64.encodeToString(library.bytes(next), Base64.NO_WRAP))
                    .toByteArray()
            }.getOrNull()
            handler.post {
                if (!closed && !gone && serial == current && !completed) {
                    if (data == null) finish(false) else open(data,current)
                }
            }
        }
    }

    private fun open(data: ByteArray, current: Int) {
        val target = "https://wallpaper.invalid/$current/index.html"
        url = target
        view.webViewClient = object: WebViewClient() {
            override fun shouldInterceptRequest(web: WebView, request: WebResourceRequest): WebResourceResponse {
                if (request.isForMainFrame && request.url.toString() == target) {
                    return WebResourceResponse("text/html","utf-8",200,"OK",
                        mapOf("Cache-Control" to "no-store"),ByteArrayInputStream(data))
                }
                return WebResourceResponse("text/plain","utf-8",403,"Blocked",emptyMap(),null)
            }
            override fun shouldOverrideUrlLoading(web: WebView, request: WebResourceRequest): Boolean =
                request.url.toString() !in setOf("about:srcdoc","about:blank")

            override fun onPageFinished(web: WebView, loaded: String) {
                if (loaded == target && serial == current && !closed) poll(current)
            }
            override fun onReceivedError(web: WebView, request: WebResourceRequest, error: WebResourceError) {
                if (request.isForMainFrame && request.url.toString() == target && serial == current) finish(false)
            }
            override fun onRenderProcessGone(web: WebView, detail: RenderProcessGoneDetail): Boolean {
                gone = true
                if (!closed) {
                    close()
                    result(false)
                }
                return true
            }
        }
        view.loadUrl(url)
    }

    private fun poll(current: Int) {
        if (completed || closed || current != serial) return
        view.evaluateJavascript("window.wallStatus") { value ->
            if (completed || closed || current != serial) return@evaluateJavascript
            when (value) {
                "\"ready\"" -> finish(true)
                "\"failed\"" -> finish(false)
                else -> handler.postDelayed({poll(current)},100)
            }
        }
    }

    private fun finish(ok: Boolean) {
        if (closed || completed) return
        completed = true
        ready = ok
        handler.removeCallbacksAndMessages(null)
        if (ok) pause(paused) else view.stopLoading()
        result(ok)
    }

    fun pause(value:Boolean) {
        paused = value
        if (closed || gone) return
        if (!value) view.onResume()
        if (ready) view.evaluateJavascript("window.setPlayback($value,30)",null)
        if (value) view.onPause()
    }

    fun close() {
        if (closed) return
        closed = true
        io.shutdownNow()
        handler.removeCallbacksAndMessages(null)
        (view.parent as? ViewGroup)?.removeView(view)
        view.destroy()
    }
}
