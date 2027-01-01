package io.github.stevetalkai.livewallpaper

import android.app.Presentation
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.hardware.display.DisplayManager
import android.hardware.display.VirtualDisplay
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.service.wallpaper.WallpaperService
import android.view.MotionEvent
import android.view.SurfaceHolder
import android.view.ViewGroup

class LiveService : WallpaperService() {
    override fun onCreateEngine(): Engine = LiveEngine()

    inner class LiveEngine : Engine() {
        private val library = Library(this@LiveService)
        private val handler = Handler(Looper.getMainLooper())
        private var display: VirtualDisplay? = null
        private var presentation: Presentation? = null
        private var player: Player? = null
        private var visible = true
        private var destroyed = false
        private var failedId: String? = null
        private val updates = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                if (intent.action == ACTION) { failedId = null; refresh() }
            }
        }

        override fun onCreate(holder: SurfaceHolder) {
            super.onCreate(holder)
            setTouchEventsEnabled(true)
            if (Build.VERSION.SDK_INT >= 33)
                registerReceiver(updates,IntentFilter(ACTION), Context.RECEIVER_NOT_EXPORTED)
            else @Suppress("UnspecifiedRegisterReceiverFlag") registerReceiver(updates,IntentFilter(ACTION))
        }

        override fun onSurfaceChanged(holder: SurfaceHolder, format: Int, width: Int, height: Int) {
            super.onSurfaceChanged(holder, format, width, height)
            if (width <= 0 || height <= 0 || destroyed || !holder.surface.isValid) return
            attach(holder,width,height)
        }

        // Render directly into the system wallpaper surface, with no per-frame bitmap copies.
        private fun attach(holder: SurfaceHolder, width: Int, height: Int) {
            detach()
            val dm = getSystemService(DisplayManager::class.java)
            val screen = dm.createVirtualDisplay("HTML Live Wallpaper Engine",width,height,
                resources.displayMetrics.densityDpi,holder.surface,DisplayManager.VIRTUAL_DISPLAY_FLAG_OWN_CONTENT_ONLY)
                ?: return
            display = screen
            val target = screen.display ?: return
            val renderer = player ?: Player(this@LiveService) { ok ->
                if (!ok && !destroyed) {
                    val broken = player?.scene ?: return@Player
                    failedId = broken.id
                    if (!broken.isSample) {
                        handler.post {
                            if (!destroyed && holder.surface.isValid) {
                                player?.close()
                                player = null
                                attach(holder,holder.surfaceFrame.width(),holder.surfaceFrame.height())
                            }
                        }
                    }
                }
            }.also { player = it }
            val window = Presentation(this@LiveService,target)
            presentation = window
            val view = renderer.view
            (view.parent as? ViewGroup)?.removeView(view)
            window.setContentView(view,ViewGroup.LayoutParams(-1,-1))
            if (runCatching { window.show() }.isFailure) { detach(); return }
            refresh()
        }

        private fun refresh() {
            val renderer = player ?: return
            if (destroyed) return
            val scene = (if (isPreview) library.pending else null) ?: library.active
            val selected = if (scene.id == failedId) library.sample else scene
            if (renderer.scene != selected) renderer.load(selected)
            renderer.pause(!visible || presentation == null)
        }

        override fun onVisibilityChanged(visible: Boolean) {
            super.onVisibilityChanged(visible)
            this.visible = visible
            refresh()
        }

        override fun onTouchEvent(event: MotionEvent) {
            if (!destroyed) player?.view?.dispatchTouchEvent(event)
        }

        private fun detach() {
            player?.pause(true)
            presentation?.let { runCatching { it.dismiss() } }
            presentation = null
            display?.release()
            display = null
        }

        override fun onSurfaceDestroyed(holder: SurfaceHolder) {
            detach()
            super.onSurfaceDestroyed(holder)
        }

        override fun onDestroy() {
            destroyed = true
            handler.removeCallbacksAndMessages(null)
            unregisterReceiver(updates)
            detach()
            player?.close()
            player = null
            super.onDestroy()
        }
    }
    companion object { const val ACTION = "io.github.stevetalkai.livewallpaper.UPDATE" }
}
