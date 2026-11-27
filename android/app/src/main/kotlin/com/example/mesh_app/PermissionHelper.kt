package com.example.mesh_app

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Runtime permission helper for Mesh (Nearby Wi-Fi, Location <= Android 12,
 * Notifications >= Android 13, Microphone).
 */
class PermissionHelper(private val activity: Activity) : MethodChannel.MethodCallHandler {

    companion object {
        const val METHOD_CHANNEL = "com.example.mesh_app/permissions"
        const val REQUEST_CODE_MESH = 45460
        const val REQUEST_CODE_AUDIO = 45461
    }

    private var pendingResult: MethodChannel.Result? = null

    fun registerWith(messenger: BinaryMessenger) {
        MethodChannel(messenger, METHOD_CHANNEL).setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "requestMeshPermissions" -> requestPermissions(meshPermissions(), REQUEST_CODE_MESH, result)
            "requestAudioPermissions" -> requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), REQUEST_CODE_AUDIO, result)
            "hasMeshPermissions" -> result.success(hasAll(meshPermissions()))
            "hasAudioPermissions" -> result.success(hasAll(arrayOf(Manifest.permission.RECORD_AUDIO)))
            else -> result.notImplemented()
        }
    }

    private fun meshPermissions(): Array<String> {
        val list = mutableListOf<String>()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            list.add(Manifest.permission.NEARBY_WIFI_DEVICES)
            list.add(Manifest.permission.POST_NOTIFICATIONS)
        } else {
            list.add(Manifest.permission.ACCESS_FINE_LOCATION)
        }
        return list.toTypedArray()
    }

    private fun hasAll(perms: Array<String>): Boolean {
        return perms.all {
            ContextCompat.checkSelfPermission(activity, it) == PackageManager.PERMISSION_GRANTED
        }
    }

    private fun requestPermissions(
        perms: Array<String>,
        requestCode: Int,
        result: MethodChannel.Result
    ) {
        val missing = perms.filter {
            ContextCompat.checkSelfPermission(activity, it) != PackageManager.PERMISSION_GRANTED
        }
        if (missing.isEmpty()) {
            result.success(true)
            return
        }
        if (pendingResult != null) {
            result.success(false)
            return
        }
        pendingResult = result
        ActivityCompat.requestPermissions(activity, missing.toTypedArray(), requestCode)
    }

    fun onRequestPermissionsResult(
        requestCode: Int,
        grantResults: IntArray
    ): Boolean {
        if (requestCode != REQUEST_CODE_MESH && requestCode != REQUEST_CODE_AUDIO) {
            return false
        }
        val granted = grantResults.isNotEmpty() &&
            grantResults.all { it == PackageManager.PERMISSION_GRANTED }
        pendingResult?.success(granted)
        pendingResult = null
        return true
    }
}
