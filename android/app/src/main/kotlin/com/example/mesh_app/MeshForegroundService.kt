package com.example.mesh_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Foreground service keeping Mesh discovery and sync alive in the background.
 */
class MeshForegroundService : Service() {

    companion object {
        const val METHOD_CHANNEL = "com.example.mesh_app/foreground_service"
        const val CHANNEL_ID = "mesh_background_sync"
        const val NOTIFICATION_ID = 45454
        const val ACTION_START = "com.example.mesh_app.ACTION_START"
        const val ACTION_UPDATE = "com.example.mesh_app.ACTION_UPDATE"
        const val ACTION_STOP = "com.example.mesh_app.ACTION_STOP"
        const val EXTRA_TITLE = "title"
        const val EXTRA_TEXT = "text"

        @Volatile
        var isServiceRunning: Boolean = false
            private set

        fun registerMethodChannel(context: Context, messenger: BinaryMessenger) {
            MethodChannel(messenger, METHOD_CHANNEL).setMethodCallHandler { call: MethodCall, result: MethodChannel.Result ->
                when (call.method) {
                    "start" -> {
                        val title = call.argument<String>("title") ?: "Mesh"
                        val text = call.argument<String>("text") ?: "Syncing with nearby peers"
                        val intent = Intent(context, MeshForegroundService::class.java).apply {
                            action = ACTION_START
                            putExtra(EXTRA_TITLE, title)
                            putExtra(EXTRA_TEXT, text)
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            context.startForegroundService(intent)
                        } else {
                            context.startService(intent)
                        }
                        result.success(true)
                    }
                    "update" -> {
                        val title = call.argument<String>("title") ?: "Mesh"
                        val text = call.argument<String>("text") ?: "Syncing with nearby peers"
                        if (isServiceRunning) {
                            val intent = Intent(context, MeshForegroundService::class.java).apply {
                                action = ACTION_UPDATE
                                putExtra(EXTRA_TITLE, title)
                                putExtra(EXTRA_TEXT, text)
                            }
                            context.startService(intent)
                        }
                        result.success(true)
                    }
                    "stop" -> {
                        val intent = Intent(context, MeshForegroundService::class.java).apply {
                            action = ACTION_STOP
                        }
                        context.startService(intent)
                        result.success(true)
                    }
                    "isRunning" -> result.success(isServiceRunning)
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onCreate() {
        super.onCreate()
        ensureChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                isServiceRunning = false
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    stopForeground(STOP_FOREGROUND_REMOVE)
                } else {
                    @Suppress("DEPRECATION")
                    stopForeground(true)
                }
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_UPDATE -> {
                val title = intent.getStringExtra(EXTRA_TITLE) ?: "Mesh"
                val text = intent.getStringExtra(EXTRA_TEXT) ?: "Syncing with nearby peers"
                val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                nm.notify(NOTIFICATION_ID, buildNotification(title, text))
                return START_STICKY
            }
            else -> {
                val title = intent?.getStringExtra(EXTRA_TITLE) ?: "Mesh"
                val text = intent?.getStringExtra(EXTRA_TEXT) ?: "Syncing with nearby peers"
                val notification = buildNotification(title, text)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    startForeground(
                        NOTIFICATION_ID,
                        notification,
                        ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE
                    )
                } else {
                    startForeground(NOTIFICATION_ID, notification)
                }
                isServiceRunning = true
                return START_STICKY
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        isServiceRunning = false
        super.onDestroy()
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Mesh Background Sync",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Keeps local mesh discovery and sync active"
                setShowBadge(false)
            }
            nm.createNotificationChannel(channel)
        }
    }

    @Suppress("DEPRECATION")
    private fun buildNotification(title: String, text: String): Notification {
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
        val pendingFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        val pendingIntent = if (launchIntent != null) {
            PendingIntent.getActivity(this, 0, launchIntent, pendingFlags)
        } else {
            null
        }

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            Notification.Builder(this)
        }
        builder
            .setContentTitle(title)
            .setContentText(text)
            .setSmallIcon(android.R.drawable.stat_notify_sync)
            .setOngoing(true)
        if (pendingIntent != null) {
            builder.setContentIntent(pendingIntent)
        }
        return builder.build()
    }
}
