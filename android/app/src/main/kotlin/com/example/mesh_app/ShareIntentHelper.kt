package com.example.mesh_app

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

/**
 * Handles `ACTION_SEND` intents (images/videos shared from other apps into Mesh)
 * without using extra mobile data.
 */
class ShareIntentHelper(private val context: Context) :
    MethodChannel.MethodCallHandler,
    EventChannel.StreamHandler {

    companion object {
        const val METHOD_CHANNEL = "com.example.mesh_app/share_intent"
        const val EVENT_CHANNEL = "com.example.mesh_app/share_intent_events"
    }

    private var initialShare: Map<String, Any>? = null
    private var eventSink: EventChannel.EventSink? = null

    fun registerWith(messenger: BinaryMessenger) {
        MethodChannel(messenger, METHOD_CHANNEL).setMethodCallHandler(this)
        EventChannel(messenger, EVENT_CHANNEL).setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "consumeInitialShare" -> {
                val payload = initialShare
                initialShare = null
                result.success(payload)
            }
            else -> result.notImplemented()
        }
    }

    fun handleIntent(intent: Intent?, isInitial: Boolean = false) {
        if (intent == null || intent.action != Intent.ACTION_SEND) return
        val mime = intent.type ?: return
        if (!mime.startsWith("image/") && !mime.startsWith("video/")) return

        val uri: Uri? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(Intent.EXTRA_STREAM)
        }
        val caption = intent.getStringExtra(Intent.EXTRA_TEXT) ?: ""
        if (uri == null) return

        val cachedPath = copyUriToCache(uri, mime) ?: return
        val payload = mapOf<String, Any>(
            "path" to cachedPath,
            "mimeType" to mime,
            "caption" to caption
        )
        if (isInitial) {
            initialShare = payload
        } else {
            eventSink?.success(payload)
        }
    }

    private fun copyUriToCache(uri: Uri, mime: String): String? {
        return try {
            val ext = if (mime.startsWith("video/")) "mp4" else "jpg"
            val outFile = File(context.cacheDir, "shared_${System.currentTimeMillis()}.$ext")
            context.contentResolver.openInputStream(uri)?.use { input ->
                FileOutputStream(outFile).use { output ->
                    input.copyTo(output)
                }
            } ?: return null
            outFile.absolutePath
        } catch (_: Exception) {
            null
        }
    }
}
