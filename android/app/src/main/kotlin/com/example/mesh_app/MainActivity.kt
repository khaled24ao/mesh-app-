package com.example.mesh_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var nsdHelper: MeshNsdHelper? = null
    private var wifiDirectHelper: WifiDirectHelper? = null
    private var voiceEngine: NativeVoiceAudioEngine? = null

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
        MeshForegroundService.registerMethodChannel(applicationContext, messenger)
    }

    override fun onDestroy() {
        nsdHelper?.stop()
        wifiDirectHelper?.dispose()
        voiceEngine?.dispose()
        super.onDestroy()
    }
}
