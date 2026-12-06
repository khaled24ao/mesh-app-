package com.example.mesh_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.BatteryManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Monitors real Android network connectivity (`wifi`, `cellular`, `other`, `none`)
 * and can post a local notification prompting the user to stay offline or sync online.
 */
class ConnectivityHelper(private val context: Context) :
    MethodChannel.MethodCallHandler,
    EventChannel.StreamHandler {

    companion object {
        const val METHOD_CHANNEL = "com.example.mesh_app/connectivity"
        const val EVENT_CHANNEL = "com.example.mesh_app/connectivity_events"
        const val PROMPT_CHANNEL_ID = "mesh_online_prompt"
        const val PROMPT_NOTIFICATION_ID = 45455
    }

    private val cm: ConnectivityManager by lazy {
        context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
    }
    private val mainHandler = Handler(Looper.getMainLooper())
    private var eventSink: EventChannel.EventSink? = null
    private var networkCallback: ConnectivityManager.NetworkCallback? = null

    fun registerWith(messenger: BinaryMessenger) {
        MethodChannel(messenger, METHOD_CHANNEL).setMethodCallHandler(this)
        EventChannel(messenger, EVENT_CHANNEL).setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        registerCallback()
        emitState(currentStateString())
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
        unregisterCallback()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "checkNow" -> result.success(currentStateString())
            "showOnlinePromptNotification" -> {
                val title = call.argument<String>("title") ?: "Internet available"
                val body = call.argument<String>("body")
                    ?: "Stay offline on Mesh or start online sync?"
                showOnlinePromptNotification(title, body)
                result.success(true)
            }
            "dismissOnlinePromptNotification" -> {
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                nm.cancel(PROMPT_NOTIFICATION_ID)
                result.success(true)
            }
            "getBatteryLevel" -> {
                val bm = context.getSystemService(Context.BATTERY_SERVICE) as BatteryManager
                val level = bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
                result.success(level)
            }
            else -> result.notImplemented()
        }
    }

    private fun currentStateString(): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val net = cm.activeNetwork ?: return "none"
            val caps = cm.getNetworkCapabilities(net) ?: return "none"
            val hasInternet = caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
            if (!hasInternet) return "none"
            return when {
                caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> "wifi"
                caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> "cellular"
                else -> "other"
            }
        } else {
            @Suppress("DEPRECATION")
            val info = cm.activeNetworkInfo ?: return "none"
            @Suppress("DEPRECATION")
            if (!info.isConnected) return "none"
            @Suppress("DEPRECATION")
            return when (info.type) {
                ConnectivityManager.TYPE_WIFI -> "wifi"
                ConnectivityManager.TYPE_MOBILE -> "cellular"
                else -> "other"
            }
        }
    }

    private fun registerCallback() {
        if (networkCallback != null) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            val cb = object : ConnectivityManager.NetworkCallback() {
                override fun onAvailable(network: Network) {
                    emitState(currentStateString())
                }

                override fun onLost(network: Network) {
                    emitState(currentStateString())
                }

                override fun onCapabilitiesChanged(
                    network: Network,
                    networkCapabilities: NetworkCapabilities
                ) {
                    emitState(currentStateString())
                }
            }
            networkCallback = cb
            try {
                cm.registerDefaultNetworkCallback(cb)
            } catch (_: Exception) {
            }
        }
    }

    private fun unregisterCallback() {
        val cb = networkCallback ?: return
        networkCallback = null
        try {
            cm.unregisterNetworkCallback(cb)
        } catch (_: Exception) {
        }
    }

    private fun emitState(state: String) {
        mainHandler.post {
            eventSink?.success(state)
        }
    }

    @Suppress("DEPRECATION")
    private fun showOnlinePromptNotification(title: String, body: String) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel(
                PROMPT_CHANNEL_ID,
                "Mesh Network Mode",
                NotificationManager.IMPORTANCE_DEFAULT
            )
            nm.createNotificationChannel(ch)
        }
        val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        val pending = launchIntent?.let { PendingIntent.getActivity(context, 1, it, flags) }

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, PROMPT_CHANNEL_ID)
        } else {
            Notification.Builder(context)
        }
        builder
            .setContentTitle(title)
            .setContentText(body)
            .setSmallIcon(android.R.drawable.stat_notify_sync)
            .setAutoCancel(true)
        if (pending != null) builder.setContentIntent(pending)
        nm.notify(PROMPT_NOTIFICATION_ID, builder.build())
    }

    fun dispose() {
        unregisterCallback()
    }
}
