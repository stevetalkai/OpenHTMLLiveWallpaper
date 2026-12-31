package io.github.stevetalkai.livewallpaper

import android.app.WallpaperManager
import android.content.Context
import android.net.Uri
import android.provider.OpenableColumns
import android.util.AtomicFile
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.InputStream
import java.nio.ByteBuffer
import java.util.UUID

class ImportFailure(val messageId: Int) : Exception()

data class Scene(val id: String, val name: String) {
    val isSample get() = id == SAMPLE
    companion object { const val SAMPLE = "sample" }
}

/** Only the last applied import and the pending system preview survive activity recreation. */
class Library(private val context: Context) {
    private val prefs = context.getSharedPreferences("library", Context.MODE_PRIVATE)
    private val files get() = context.filesDir

    val sample get() = Scene(Scene.SAMPLE, context.getString(R.string.sample))
    val custom get() = read("custom")
    val active get() = if (prefs.getBoolean("sample", true)) sample else custom ?: sample
    val pending get() = read("pending")
    val isSet: Boolean
        get() = WallpaperManager.getInstance(context).wallpaperInfo?.component?.className == LiveService::class.java.name

    private fun file(id: String) = File(files, UUID.fromString(id).toString() + ".html")

    private fun read(key: String): Scene? {
        val id = prefs.getString(key,null) ?: return null
        if (id == Scene.SAMPLE) return sample
        if (!file(id).isFile) return null
        return Scene(id, prefs.getString(key + "Name",null) ?: "wallpaper.html")
    }

    fun bytes(scene: Scene): ByteArray = if (scene.isSample)
        context.assets.open("wallpaper.html").use { it.readBytes() }
    else file(scene.id).readBytes()

    fun readFile(uri: Uri): Scene {
        if (uri.scheme != "content") throw ImportFailure(R.string.error_unreadable)
        val resolver = context.contentResolver
        val name = resolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME),null,null,null)?.use {
            if (it.moveToFirst()) it.getString(0) else null
        } ?: "wallpaper.html"
        if (name.substringAfterLast('.').lowercase() !in setOf("html","htm"))
            throw ImportFailure(R.string.error_format)
        val data = resolver.openInputStream(uri)?.use { readLimited(it) } ?: throw ImportFailure(R.string.error_unreadable)
        val html = runCatching { Charsets.UTF_8.newDecoder().decode(ByteBuffer.wrap(data)).toString() }
            .getOrNull() ?: throw ImportFailure(R.string.error_format)
        if ('\u0000' in html || '<' !in html || !Regex("<[a-zA-Z!]").containsMatchIn(html) ||
            html.lastIndexOf('>') < html.indexOf('<')) throw ImportFailure(R.string.error_format)
        val scene = Scene(UUID.randomUUID().toString(),name)
        val target = AtomicFile(file(scene.id))
        val output = target.startWrite()
        try {
            output.write(data)
            target.finishWrite(output)
        } catch (e:Exception) {
            target.failWrite(output)
            throw ImportFailure(R.string.error_save)
        }
        return scene
    }

    private fun readLimited(stream: InputStream): ByteArray {
        val output = ByteArrayOutputStream()
        val block = ByteArray(32*1024)
        while (true) {
            val n = stream.read(block)
            if (n < 0) break
            if (output.size() + n > 16*1024*1024) throw ImportFailure(R.string.error_size)
            output.write(block,0,n)
        }
        return output.toByteArray()
    }

    fun stage(scene: Scene) {
        if (!prefs.edit().putString("pending",scene.id).putString("pendingName",scene.name).commit())
            throw ImportFailure(R.string.error_save)
    }

    fun cancel() { prefs.edit().remove("pending").remove("pendingName").apply() }

    fun confirm(scene: Scene) {
        val old = custom
        val changes = prefs.edit().putBoolean("sample",scene.isSample).remove("pending").remove("pendingName")
        if (!scene.isSample) changes.putString("custom",scene.id).putString("customName",scene.name)
        if (!changes.commit()) throw ImportFailure(R.string.error_save)
        discard(old)
    }

    fun discard(scene: Scene?) {
        if (scene != null && !scene.isSample && scene.id != custom?.id && scene.id != pending?.id)
            file(scene.id).delete()
    }

    fun clean() {
        val keep = setOf(custom?.id, pending?.id)
        files.listFiles()?.filter { it.extension == "html" && it.nameWithoutExtension !in keep &&
            runCatching { UUID.fromString(it.nameWithoutExtension) }.isSuccess }?.forEach { it.delete() }
    }
}
