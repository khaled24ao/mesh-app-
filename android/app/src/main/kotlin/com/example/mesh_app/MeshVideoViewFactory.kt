package com.example.mesh_app

import android.content.Context
import android.graphics.Color
import android.media.MediaPlayer
import android.net.Uri
import android.view.Gravity
import android.view.View
import android.widget.FrameLayout
import android.widget.VideoView
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

/**
 * Native Android PlatformView for hardware-accelerated MP4 video playback
 * inside Mesh posts and Reels without external pub dependencies.
 */
class MeshVideoViewFactory : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        val params = args as? Map<*, *>
        val path = params?.get("path") as? String ?: ""
        val autoPlay = params?.get("autoPlay") as? Boolean ?: false
        return MeshVideoPlatformView(context, path, autoPlay)
    }
}

private class MeshVideoPlatformView(
    context: Context,
    path: String,
    autoPlay: Boolean
) : PlatformView {

    private val container = FrameLayout(context)
    private val videoView = VideoView(context)

    init {
        container.setBackgroundColor(Color.BLACK)
        val lp = FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT,
            FrameLayout.LayoutParams.WRAP_CONTENT,
            Gravity.CENTER
        )
        container.addView(videoView, lp)
        if (path.isNotEmpty()) {
            videoView.setVideoURI(Uri.parse("file://$path"))
            videoView.setOnPreparedListener { mp: MediaPlayer ->
                mp.isLooping = true
                if (autoPlay) {
                    videoView.start()
                }
            }
            container.setOnClickListener {
                if (videoView.isPlaying) {
                    videoView.pause()
                } else {
                    videoView.start()
                }
            }
        }
    }

    override fun getView(): View = container

    override fun dispose() {
        try {
            videoView.stopPlayback()
        } catch (_: Exception) {
        }
    }
}
