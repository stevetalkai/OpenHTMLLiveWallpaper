package io.github.stevetalkai.livewallpaper

import android.content.Context
import android.net.Uri
import android.provider.DocumentsContract as Docs
import android.util.Base64
import org.json.JSONObject
import java.io.File
import java.io.InputStream
import java.nio.ByteBuffer
import java.text.Normalizer
import java.util.Locale
import java.util.zip.CRC32
import java.util.zip.ZipFile

/** A logical file tree, never an extraction into a directory chosen by the archive. */
internal class FolderImport(private val context: Context) {
    private val resolver = context.contentResolver
    private val names = mutableSetOf<String>()
    private val files = JSONObject()
    private val pages = mutableListOf<String>()
    private var remaining = 16 * 1024 * 1024
    private var visited = 0
    private val types = "html htm css js mjs json png jpg jpeg gif webp svg avif bmp ico woff woff2 ttf otf glsl frag vert txt bin wasm".split(' ').toSet()

    private fun invalid(): Nothing = throw ImportFailure(R.string.error_format)
    private fun large(): Nothing = throw ImportFailure(R.string.error_size)

    private fun accept(path: String, directory: Boolean): Boolean {
        val parts = path.split('/')
        if (++visited > 1024 || parts.size > 24 || path.toByteArray().size > 768) large()
        if (path.any { it == '\\' || it == ':' || it.isISOControl() } ||
            parts.any { it.isEmpty() || it == "." || it == ".." }) invalid()
        if (parts.any { it.startsWith('.') || it == "__MACOSX" }) return false
        if (!names.add(path.lowercase(Locale.ROOT))) invalid()
        return directory || path.substringAfterLast('.', "").lowercase(Locale.ROOT) in types
    }

    private fun add(path: String, input: InputStream, crc: Long? = null) {
        val bytes = input.readBounded(remaining)
        remaining -= bytes.size
        if (crc != null && CRC32().apply { update(bytes) }.value != crc) invalid()
        if (path.substringAfterLast('/').lowercase(Locale.ROOT) in setOf("wallpaper.html","index.html")) pages.add(path)
        files.put(path, Base64.encodeToString(bytes,Base64.NO_WRAP))
    }

    private fun walk(tree: Uri, id: String, prefix: String) {
        val uri = Docs.buildChildDocumentsUriUsingTree(tree, id)
        val columns = arrayOf(Docs.Document.COLUMN_DOCUMENT_ID, Docs.Document.COLUMN_DISPLAY_NAME, Docs.Document.COLUMN_MIME_TYPE)
        resolver.query(uri, columns, null, null, null)?.use { cursor ->
            while (cursor.moveToNext()) {
                val name = cursor.getString(1) ?: invalid()
                if ('/' in name) invalid()
                val path = prefix + Normalizer.normalize(name, Normalizer.Form.NFC)
                val dir = cursor.getString(2) == Docs.Document.MIME_TYPE_DIR
                if (!accept(path,dir)) continue
                val child = cursor.getString(0)
                if (dir) walk(tree,child,"$path/")
                else resolver.openInputStream(Docs.buildDocumentUriUsingTree(tree,child))?.use { add(path,it) } ?: invalid()
            }
        } ?: invalid()
    }

    private fun archive(uri: Uri) {
        val temp = File.createTempFile("import-", ".zip", context.cacheDir)
        try {
            resolver.openInputStream(uri)?.use { input ->
                temp.outputStream().use { output ->
                    val block = ByteArray(32768)
                    var size = 0
                    while (true) {
                        val count = input.read(block)
                        if (count < 0) break
                        size += count
                        if (size > 24 * 1024 * 1024) large()
                        output.write(block,0,count)
                    }
                }
            } ?: invalid()
            ZipFile(temp).use { zip ->
                for (entry in zip.entries()) {
                    val path = Normalizer.normalize(entry.name.removeSuffix("/"),Normalizer.Form.NFC)
                    if (!accept(path,entry.isDirectory) || entry.isDirectory) continue
                    if (entry.size > remaining) large()
                    zip.getInputStream(entry).use { add(path,it,entry.crc) }
                }
            }
        } finally { temp.delete() }
    }

    fun read(uri: Uri, folder: Boolean): ByteArray {
        if (folder) walk(uri,Docs.getTreeDocumentId(uri),"") else archive(uri)
        val depth = pages.minOfOrNull { it.count { c -> c == '/' } } ?: invalid()
        val choices = pages.filter { it.count { c -> c == '/' } == depth }
        if (choices.map { it.substringBeforeLast('/',"") }.distinct().size != 1) invalid()
        val entry = choices.firstOrNull { it.endsWith("wallpaper.html",true) } ?: choices.first()
        val html = runCatching { Charsets.UTF_8.newDecoder().decode(ByteBuffer.wrap(
            Base64.decode(files.getString(entry),Base64.DEFAULT))).toString() }.getOrNull() ?: invalid()
        if ('\u0000' in html || '<' !in html || '>' !in html) invalid()
        val json = JSONObject().put("entry",entry).put("files",files)
        val result = ("<!--wallpaper-package-v1-->\n" + json).toByteArray()
        if (result.size > 24 * 1024 * 1024) large()
        return result
    }
}

internal fun InputStream.readBounded(limit: Int): ByteArray {
    val output = java.io.ByteArrayOutputStream()
    val block = ByteArray(32768)
    while (true) {
        val n = read(block)
        if (n < 0) break
        if (output.size() + n > limit) throw ImportFailure(R.string.error_size)
        output.write(block,0,n)
    }
    return output.toByteArray()
}
