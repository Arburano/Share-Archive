package com.arburano.share_archive

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

/**
 * Single activity. Besides the launcher it receives ACTION_SEND and
 * ACTION_SEND_MULTIPLE (see AndroidManifest.xml); the payload is handed to
 * Flutter through the Pigeon [ShareHostApi].
 */
class MainActivity : FlutterActivity(), ShareHostApi {
    private var pendingIntent: Intent? = null
    private var flutterApi: ShareFlutterApi? = null
    private var createdForShare = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        ShareHostApi.setUp(messenger, this)
        flutterApi = ShareFlutterApi(messenger)
        DownloaderHostApi.setUp(
            messenger,
            Downloader(applicationContext, DownloaderFlutterApi(messenger)),
        )
        if (ShareIntents.isShare(intent)) {
            pendingIntent = intent
            createdForShare = true
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (!ShareIntents.isShare(intent)) return
        pendingIntent = intent
        val api = flutterApi ?: return
        CoroutineScope(Dispatchers.Main).launch {
            runCatching { api.onShareReceived() }
        }
    }

    override suspend fun takePendingShare(): SharePayload? {
        val shareIntent = pendingIntent ?: return null
        pendingIntent = null
        return ShareIntents.read(applicationContext, shareIntent)
    }

    override fun finishShare() {
        // Return the user to the app they shared from. An activity started just
        // for this share is closed; a running app is only sent to the back.
        if (createdForShare) {
            createdForShare = false
            finish()
        } else {
            moveTaskToBack(true)
        }
    }
}
