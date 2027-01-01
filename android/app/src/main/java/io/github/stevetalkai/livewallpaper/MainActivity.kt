package io.github.stevetalkai.livewallpaper

import android.app.Activity
import android.app.AlertDialog
import android.app.WallpaperManager
import android.content.*
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.view.View
import android.widget.FrameLayout
import android.widget.Toast
import java.util.concurrent.Executors

class MainActivity : Activity() {
    private val library by lazy { Library(this) }
    private val worker = Executors.newSingleThreadExecutor()
    private lateinit var ui: StudioView
    private var player: Player? = null
    private var loading: Player? = null
    private var selected: Scene? = null
    private var resumed = false
    private var busy = false
    private var waiting = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= 30) window.setDecorFitsSystemWindows(false)
        else {
            @Suppress("DEPRECATION")
            window.decorView.systemUiVisibility = View.SYSTEM_UI_FLAG_LAYOUT_STABLE or
                View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN or View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
        }
        waiting = savedInstanceState?.getBoolean("confirming") == true
        if (!waiting) library.cancel()
        library.clean()
        ui = StudioView(this)
        setContentView(ui)
        ui.choose.setOnClickListener {
            AlertDialog.Builder(this).setTitle(R.string.choose)
                .setItems(arrayOf(getString(R.string.file),getString(R.string.folder),getString(R.string.zip))) { _, which -> pick(which) }
                .show()
        }
        ui.apply.setOnClickListener { selected?.let(::applyWallpaper) }
        ui.sample.setOnClickListener { preview(library.sample) }
        ui.previous.setOnClickListener { library.custom?.let(::preview) }
        ui.prompt.setOnClickListener {
            val path = if (resources.configuration.locales[0].language=="zh") "prompt-zh.txt" else "prompt-en.txt"
            val prompt = assets.open(path).bufferedReader().use { it.readText() }
            getSystemService(ClipboardManager::class.java).setPrimaryClip(ClipData.newPlainText(getString(R.string.prompt),prompt))
            ui.prompt.setText(R.string.copied)
            ui.prompt.postDelayed({ ui.prompt.setText(R.string.prompt) },2000)
        }
        preview(library.pending ?: library.active)
    }

    private fun pick(which: Int) {
        if (which == 1) {
            runCatching { startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT_TREE),TREE) }
                .onFailure { showError(R.string.error_unreadable) }
            return
        }
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE)
            .setType("*/*").putExtra(Intent.EXTRA_MIME_TYPES,if (which == 2) arrayOf("application/zip","application/x-zip-compressed","application/octet-stream") else arrayOf("text/html","application/xhtml+xml","text/plain","application/octet-stream"))
        runCatching { startActivityForResult(intent,OPEN) }.onFailure { showError(R.string.error_unreadable) }
    }

    private fun readFile(uri: Uri, folder: Boolean) {
        busy = true
        update()
        worker.execute {
            val item = runCatching { library.readFile(uri,folder) }
            runOnUiThread {
                if (isFinishing || isDestroyed) { library.discard(item.getOrNull()); return@runOnUiThread }
                item.fold({ preview(it) }, {
                    busy=false
                    update()
                    showError((it as? ImportFailure)?.messageId ?: R.string.error_unreadable)
                })
            }
        }
    }

    private fun preview(item: Scene) {
        busy = true
        update()
        lateinit var next: Player
        next = Player(this) { ok ->
            if (isDestroyed || isFinishing) return@Player
            if (next == player && !ok) {
                player = null
                selected = null
                update()
                showError(R.string.error_playback)
                return@Player
            }
            if (next != loading) return@Player
            loading = null
            busy = false
            if (ok) {
                player?.close()
                if (selected != item) library.discard(selected)
                selected = item
                player = next
                next.pause(!resumed)
                ui.name.text = item.name
            } else {
                next.close()
                library.discard(item)
                showError(R.string.error_playback)
            }
            update()
        }
        loading?.close()
        loading = next
        ui.scene.addView(next.view,FrameLayout.LayoutParams(-1,-1))
        next.load(item)
    }

    private fun update() {
        val active = library.isSet
        val current = library.active
        val enabled = !busy && !waiting
        ui.choose.isEnabled = enabled
        ui.sample.isEnabled = enabled && selected?.isSample != true
        ui.previous.visibility = if (library.custom == null) View.GONE else View.VISIBLE
        ui.previous.isEnabled = enabled
        ui.apply.isEnabled = enabled && selected != null && (!active || selected != current)
        listOf(ui.apply,ui.choose,ui.sample,ui.previous).forEach { it.alpha = if (it.isEnabled) 1f else .5f }
        ui.status.text = when {
            busy -> getString(R.string.preview_loading)
            waiting -> getString(R.string.wallpaper_confirm)
            active -> getString(R.string.playing,current.name)
            else -> getString(R.string.preview)
        }
    }

    private fun applyWallpaper(item: Scene) {
        if (library.isSet) { confirm(item); return }
        try {
            library.stage(item)
            waiting = true
            update()
            startActivityForResult(Intent(WallpaperManager.ACTION_CHANGE_LIVE_WALLPAPER).putExtra(
                WallpaperManager.EXTRA_LIVE_WALLPAPER_COMPONENT,ComponentName(this,LiveService::class.java)),APPLY)
        } catch (failure: Exception) {
            waiting = false
            library.cancel()
            update()
            showError((failure as? ImportFailure)?.messageId ?: R.string.wallpaper_missing)
        }
    }

    private fun confirm(item: Scene) {
        try {
            library.confirm(item)
            sendBroadcast(Intent(LiveService.ACTION).setPackage(packageName))
            Toast.makeText(this,R.string.wallpaper_saved,Toast.LENGTH_SHORT).show()
        } catch (failure: ImportFailure) { showError(failure.messageId) }
        update()
    }

    @Deprecated("System activity result")
    override fun onActivityResult(requestCode:Int, resultCode:Int, data:Intent?) {
        super.onActivityResult(requestCode,resultCode,data)
        if ((requestCode == OPEN || requestCode == TREE) && resultCode == RESULT_OK) data?.data?.let { readFile(it,requestCode == TREE) }
        if (requestCode == APPLY) {
            waiting = false
            val item = library.pending
            if (item != null && (resultCode == RESULT_OK || library.isSet)) confirm(item)
            else library.cancel()
            update()
        }
    }

    private fun showError(id: Int) {
        AlertDialog.Builder(this).setTitle(R.string.error_title).setMessage(id)
            .setPositiveButton(R.string.ok,null).show()
    }

    override fun onSaveInstanceState(outState: Bundle) {
        outState.putBoolean("confirming",waiting)
        super.onSaveInstanceState(outState)
    }

    override fun onResume() {
        super.onResume()
        resumed=true
        player?.pause(false)
        update()
    }
    override fun onPause() {
        resumed=false
        player?.pause(true)
        super.onPause()
    }
    override fun onDestroy() {
        worker.shutdownNow()
        player?.close()
        loading?.close()
        if (isFinishing) library.discard(selected)
        super.onDestroy()
    }
    companion object { private const val OPEN=1; private const val APPLY=2; private const val TREE=3 }
}
