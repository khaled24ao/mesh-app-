package com.example.mesh_app

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var nsdHelper: MeshNsdHelper? = null
    private var wifiDirectHelper: WifiDirectHelper? = null
    private var voiceEngine: NativeVoiceAudioEngine? = null
    private var connectivityHelper: ConnectivityHelper? = null
    private var permissionHelper: PermissionHelper? = null
    private var shareIntentHelper: ShareIntentHelper? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        shareIntentHelper?.handleIntent(intent, isInitial = true)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        nsdHelper = MeshNsdHelper(applicationContext).also {
            it.registerWith(messenger)
        }
        wifiDirectHelper = WifiDirectHelper(applicationContext).also {
            it.registerWith(messenger)
        }
        voiceEngine = NativeVoiceAudioEngine(applicationContext).also {
            it.registerWith(messenger)
        }
        connectivityHelper = ConnectivityHelper(applicationContext).also {
            it.registerWith(messenger)
        }
        permissionHelper = PermissionHelper(this).also {
            it.registerWith(messenger)
        }
        shareIntentHelper = ShareIntentHelper(applicationContext).also {
            it.registerWith(messenger)
            it.handleIntent(intent, isInitial = true)
        }
        MeshForegroundService.registerMethodChannel(applicationContext, messenger)
        flutterEngine.platformViewsController.registry.registerViewFactory(
            "com.example.mesh_app/video_view",
            MeshVideoViewFactory()
        )
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        shareIntentHelper?.handleIntent(intent, isInitial = false)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        if (permissionHelper?.onRequestPermissionsResult(requestCode, grantResults) == true) {
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun onDestroy() {
        nsdHelper?.stop()
        wifiDirectHelper?.dispose()
        voiceEngine?.dispose()
        connectivityHelper?.dispose()
        super.onDestroy()
    }
}
