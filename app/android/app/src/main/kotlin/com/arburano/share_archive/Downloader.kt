package com.arburano.share_archive

import android.content.Context
import android.net.ConnectivityManager
import android.webkit.CookieManager
import com.yausername.ffmpeg.FFmpeg
import com.yausername.youtubedl_android.YoutubeDL
import com.yausername.youtubedl_android.YoutubeDLException
import com.yausername.youtubedl_android.YoutubeDLRequest
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import kotlin.coroutines.resume
import kotlin.coroutines.suspendCoroutine

/**
 * Thin runner for yt-dlp (youtubedl-android: bundled Python, yt-dlp, ffmpeg).
 * Which arguments to pass is decided in Dart (lib/downloaders/), so this
 * class only unpacks, updates, runs and reports progress.
 */
class Downloader(
    private val context: Context,
    private val flutterApi: DownloaderFlutterApi,
) : DownloaderHostApi {
    private val initLock = Mutex()
    private var ready = false
    private val prefs = context.getSharedPreferences("downloader", Context.MODE_PRIVATE)

    private suspend fun ensureInit() = initLock.withLock {
        if (ready) return@withLock
        withContext(Dispatchers.IO) {
            try {
                YoutubeDL.getInstance().init(context)
                FFmpeg.getInstance().init(context)
            } catch (e: YoutubeDLException) {
                throw e
            } catch (e: Throwable) {
                // Linkage errors (a class stripped from the release build)
                // would otherwise escape as raw Java errors.
                throw YoutubeDLException("yt-dlp failed to start: $e", e)
            }
        }
        ready = true
    }

    override suspend fun prepare(updateAfterHours: Long): String {
        try {
            ensureInit()
            val last = prefs.getLong(LAST_UPDATE, 0L)
            val due = updateAfterHours > 0 &&
                System.currentTimeMillis() - last > updateAfterHours * HOUR_MS
            if (due) {
                // A failed update is not fatal: the bundled yt-dlp still runs.
                runCatching { updateNow() }
            }
            return YoutubeDL.getInstance().versionName(context)
                ?: YoutubeDL.getInstance().version(context)
                ?: "unknown"
        } catch (e: YoutubeDLException) {
            throw DownloaderError("init", e.message ?: "yt-dlp failed to start", null)
        }
    }

    override suspend fun update(): String {
        try {
            ensureInit()
            val status = updateNow()
            val version = YoutubeDL.getInstance().versionName(context)
                ?: YoutubeDL.getInstance().version(context)
            return "$status $version"
        } catch (e: YoutubeDLException) {
            throw DownloaderError("update", e.message ?: "update failed", null)
        }
    }

    private suspend fun updateNow(): String = withContext(Dispatchers.IO) {
        val status = YoutubeDL.getInstance()
            .updateYoutubeDL(context, YoutubeDL.UpdateChannel.STABLE)
        prefs.edit().putLong(LAST_UPDATE, System.currentTimeMillis()).apply()
        status?.name ?: "UNKNOWN"
    }

    override suspend fun run(jobId: String, url: String, args: List<String>): YtDlpRun {
        try {
            ensureInit()
        } catch (e: YoutubeDLException) {
            throw DownloaderError("init", e.message ?: "yt-dlp failed to start", null)
        }
        return withContext(Dispatchers.IO) {
            val request = YoutubeDLRequest(url).addCommands(args)
            var lastSent = 0L
            try {
                val response = YoutubeDL.getInstance().execute(request, jobId) { progress, eta, _ ->
                    val now = System.currentTimeMillis()
                    if (now - lastSent >= PROGRESS_INTERVAL_MS || progress >= 100f) {
                        lastSent = now
                        CoroutineScope(Dispatchers.Main).launch {
                            runCatching {
                                flutterApi.onProgress(jobId, progress.toDouble(), eta)
                            }
                        }
                    }
                }
                YtDlpRun(
                    exitCode = response.exitCode.toLong(),
                    out = response.out.takeLast(TAIL),
                    err = response.err.takeLast(TAIL),
                )
            } catch (e: YoutubeDL.CanceledException) {
                throw DownloaderError("canceled", "Canceled", null)
            } catch (e: YoutubeDLException) {
                throw DownloaderError("ytdlp", (e.message ?: "yt-dlp failed").takeLast(TAIL), null)
            } catch (e: InterruptedException) {
                throw DownloaderError("canceled", "Interrupted", null)
            }
        }
    }

    override fun cancel(jobId: String): Boolean =
        YoutubeDL.getInstance().destroyProcessById(jobId)

    override fun isMetered(): Boolean {
        val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        return cm.isActiveNetworkMetered
    }

    override fun webCookies(url: String): String =
        CookieManager.getInstance().getCookie(url) ?: ""

    override suspend fun clearWebCookies() = withContext(Dispatchers.Main) {
        val cookies = CookieManager.getInstance()
        suspendCoroutine { done ->
            cookies.removeAllCookies {
                cookies.flush()
                done.resume(Unit)
            }
        }
    }

    private companion object {
        const val LAST_UPDATE = "ytdlp.lastUpdate"
        const val HOUR_MS = 3_600_000L
        const val PROGRESS_INTERVAL_MS = 250L
        const val TAIL = 4000
    }
}
