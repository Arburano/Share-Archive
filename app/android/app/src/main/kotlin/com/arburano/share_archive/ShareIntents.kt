package com.arburano.share_archive

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.OpenableColumns
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.File

/** Reads ACTION_SEND / ACTION_SEND_MULTIPLE intents into a [SharePayload]. */
object ShareIntents {
    fun isShare(intent: Intent?): Boolean =
        intent?.action == Intent.ACTION_SEND || intent?.action == Intent.ACTION_SEND_MULTIPLE

    /** Copies every shared content URI into `cache/shared/<time>/` off the main thread. */
    suspend fun read(context: Context, intent: Intent): SharePayload = withContext(Dispatchers.IO) {
        val text = intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString()
        val subject = intent.getStringExtra(Intent.EXTRA_SUBJECT)
        val uris = streamUris(intent)
        val dir = File(context.cacheDir, "shared/${System.currentTimeMillis()}").apply { mkdirs() }
        val files = uris.mapIndexedNotNull { index, uri -> copy(context, uri, dir, index) }
        SharePayload(text = text, subject = subject, files = files)
    }

    @Suppress("DEPRECATION")
    private fun streamUris(intent: Intent): List<Uri> {
        if (intent.action == Intent.ACTION_SEND_MULTIPLE) {
            val list = if (Build.VERSION.SDK_INT >= 33) {
                intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM, Uri::class.java)
            } else {
                intent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM)
            }
            return list.orEmpty()
        }
        val single = if (Build.VERSION.SDK_INT >= 33) {
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
        }
        if (single != null) return listOf(single)
        // Some apps only put the URI into ClipData.
        val clip = intent.clipData ?: return emptyList()
        return (0 until clip.itemCount).mapNotNull { clip.getItemAt(it).uri }
    }

    private fun copy(context: Context, uri: Uri, dir: File, index: Int): SharedFile? = runCatching {
        val resolver = context.contentResolver
        var name: String? = null
        var size: Long? = null
        resolver.query(uri, null, null, null, null)?.use { c ->
            if (c.moveToFirst()) {
                val n = c.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                val s = c.getColumnIndex(OpenableColumns.SIZE)
                if (n >= 0) name = c.getString(n)
                if (s >= 0 && !c.isNull(s)) size = c.getLong(s)
            }
        }
        val mime = resolver.getType(uri)
        val safeName = (name ?: uri.lastPathSegment ?: "file-$index")
            .substringAfterLast('/')
            .replace(Regex("[\\\\/:*?\"<>|]"), "_")
        val target = File(dir, "$index-$safeName")
        resolver.openInputStream(uri)?.use { input ->
            target.outputStream().use { output -> input.copyTo(output) }
        } ?: return@runCatching null
        SharedFile(path = target.absolutePath, name = safeName, mime = mime, size = size ?: target.length())
    }.getOrNull()
}
