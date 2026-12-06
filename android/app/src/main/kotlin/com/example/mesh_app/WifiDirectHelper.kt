package com.example.mesh_app

import android.annotation.SuppressLint
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.wifi.WifiConfiguration
import android.net.wifi.WifiManager
import android.net.wifi.p2p.WifiP2pConfig
import android.net.wifi.p2p.WifiP2pDevice
import android.net.wifi.p2p.WifiP2pDeviceList
import android.net.wifi.p2p.WifiP2pInfo
import android.net.wifi.p2p.WifiP2pManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Wi-Fi Direct (P2P) + 5GHz Local-Only Hotspot helper for high-speed
 * device-to-device Mesh transfers without internet or router infrastructure.
 */
class WifiDirectHelper(private val context: Context) :
    MethodChannel.MethodCallHandler,
    EventChannel.StreamHandler {

    companion object {
        const val METHOD_CHANNEL = "com.example.mesh_app/wifi_direct"
        const val EVENT_CHANNEL = "com.example.mesh_app/wifi_direct_events"
    }

    private val p2pManager: WifiP2pManager? by lazy {
        context.getSystemService(Context.WIFI_P2P_SERVICE) as? WifiP2pManager
    }
    private val wifiManager: WifiManager by lazy {
        context.applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
    }
    private val mainHandler = Handler(Looper.getMainLooper())

    private var p2pChannel: WifiP2pManager.Channel? = null
    private var receiver: BroadcastReceiver? = null
    private var hotspotReservation: WifiManager.LocalOnlyHotspotReservation? = null
    private var eventSink: EventChannel.EventSink? = null
    private var isDiscovering = false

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
            "startDiscovery" -> startDiscovery(result)
            "stopDiscovery" -> stopDiscovery(result)
            "connect" -> {
                val deviceAddress = call.argument<String>("address")
                if (deviceAddress.isNullOrEmpty()) {
                    result.error("INVALID_ARGS", "Missing device address", null)
                } else {
                    connectToPeer(deviceAddress, result)
                }
            }
            "createGroup" -> createGroup(result)
            "removeGroup" -> removeGroup(result)
            "startLocalHotspot" -> startLocalHotspot(result)
            "stopLocalHotspot" -> {
                stopLocalHotspot()
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    private fun ensureInitialized(): Boolean {
        val mgr = p2pManager ?: return false
        if (p2pChannel == null) {
            p2pChannel = mgr.initialize(context, Looper.getMainLooper(), null)
        }
        if (receiver == null) {
            registerReceiver()
        }
        return p2pChannel != null
    }

    @SuppressLint("MissingPermission")
    private fun startDiscovery(result: MethodChannel.Result) {
        if (!ensureInitialized()) {
            result.error("UNAVAILABLE", "Wi-Fi Direct not supported", null)
            return
        }
        val mgr = p2pManager!!
        val ch = p2pChannel!!
        mgr.discoverPeers(ch, object : WifiP2pManager.ActionListener {
            override fun onSuccess() {
                isDiscovering = true
                result.success(true)
            }

            override fun onFailure(reason: Int) {
                result.error("P2P_DISCOVER_FAILED", "Reason code: $reason", null)
            }
        })
    }

    private fun stopDiscovery(result: MethodChannel.Result) {
        val mgr = p2pManager
        val ch = p2pChannel
        isDiscovering = false
        unregisterReceiver()
        if (mgr != null && ch != null) {
            mgr.stopPeerDiscovery(ch, object : WifiP2pManager.ActionListener {
                override fun onSuccess() {
                    result.success(true)
                }

                override fun onFailure(reason: Int) {
                    result.success(false)
                }
            })
        } else {
            result.success(true)
        }
    }

    @SuppressLint("MissingPermission")
    private fun connectToPeer(deviceAddress: String, result: MethodChannel.Result) {
        if (!ensureInitialized()) {
            result.error("UNAVAILABLE", "Wi-Fi Direct not supported", null)
            return
        }
        val config = WifiP2pConfig().apply {
            this.deviceAddress = deviceAddress
        }
        p2pManager!!.connect(p2pChannel!!, config, object : WifiP2pManager.ActionListener {
            override fun onSuccess() {
                result.success(true)
            }

            override fun onFailure(reason: Int) {
                result.error("P2P_CONNECT_FAILED", "Reason code: $reason", null)
            }
        })
    }

    @SuppressLint("MissingPermission")
    private fun createGroup(result: MethodChannel.Result) {
        if (!ensureInitialized()) {
            result.error("UNAVAILABLE", "Wi-Fi Direct not supported", null)
            return
        }
        p2pManager!!.createGroup(p2pChannel!!, object : WifiP2pManager.ActionListener {
            override fun onSuccess() {
                result.success(true)
            }

            override fun onFailure(reason: Int) {
                result.error("P2P_GROUP_FAILED", "Reason code: $reason", null)
            }
        })
    }

    private fun removeGroup(result: MethodChannel.Result) {
        val mgr = p2pManager
        val ch = p2pChannel
        if (mgr != null && ch != null) {
            mgr.removeGroup(ch, object : WifiP2pManager.ActionListener {
                override fun onSuccess() {
                    result.success(true)
                }

                override fun onFailure(reason: Int) {
                    result.success(false)
                }
            })
        } else {
            result.success(true)
        }
    }

    @SuppressLint("MissingPermission")
    @Suppress("DEPRECATION")
    private fun startLocalHotspot(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            result.error("UNSUPPORTED", "LocalOnlyHotspot requires Android 8.0+", null)
            return
        }
        if (hotspotReservation != null) {
            val cfg = hotspotReservation?.wifiConfiguration
            result.success(hotspotPayload(cfg))
            return
        }
        try {
            wifiManager.startLocalOnlyHotspot(
                object : WifiManager.LocalOnlyHotspotCallback() {
                    override fun onStarted(reservation: WifiManager.LocalOnlyHotspotReservation) {
                        hotspotReservation = reservation
                        val info = hotspotPayload(reservation.wifiConfiguration)
                        emitEvent("hotspotStarted", info)
                        result.success(info)
                    }

                    override fun onStopped() {
                        hotspotReservation = null
                        emitEvent("hotspotStopped", emptyMap<String, Any>())
                    }

                    override fun onFailed(reason: Int) {
                        result.error("HOTSPOT_FAILED", "Reason code: $reason", null)
                    }
                },
                mainHandler
            )
        } catch (e: Exception) {
            result.error("HOTSPOT_ERROR", e.message, null)
        }
    }

    @Suppress("DEPRECATION")
    private fun hotspotPayload(cfg: WifiConfiguration?): Map<String, Any> {
        return mapOf(
            "ssid" to (cfg?.SSID ?: ""),
            "passphrase" to (cfg?.preSharedKey ?: ""),
            "is5GhzSupported" to wifiManager.is5GHzBandSupported
        )
    }

    fun stopLocalHotspot() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                hotspotReservation?.close()
            }
        } catch (_: Exception) {
        }
        hotspotReservation = null
    }

    private fun registerReceiver() {
        val filter = IntentFilter().apply {
            addAction(WifiP2pManager.WIFI_P2P_PEERS_CHANGED_ACTION)
            addAction(WifiP2pManager.WIFI_P2P_CONNECTION_CHANGED_ACTION)
            addAction(WifiP2pManager.WIFI_P2P_STATE_CHANGED_ACTION)
        }
        val br = object : BroadcastReceiver() {
            @SuppressLint("MissingPermission")
            override fun onReceive(ctx: Context?, intent: Intent?) {
                when (intent?.action) {
                    WifiP2pManager.WIFI_P2P_PEERS_CHANGED_ACTION -> {
                        val ch = p2pChannel ?: return
                        p2pManager?.requestPeers(ch) { peers: WifiP2pDeviceList ->
                            val list = peers.deviceList.map { device: WifiP2pDevice ->
                                mapOf(
                                    "peerId" to device.deviceAddress,
                                    "displayName" to (device.deviceName?.ifEmpty { device.deviceAddress } ?: device.deviceAddress),
                                    "address" to device.deviceAddress,
                                    "status" to device.status
                                )
                            }
                            emitEvent("peers", mapOf("peers" to list))
                        }
                    }
                    WifiP2pManager.WIFI_P2P_CONNECTION_CHANGED_ACTION -> {
                        val ch = p2pChannel ?: return
                        p2pManager?.requestConnectionInfo(ch) { info: WifiP2pInfo? ->
                            if (info?.groupFormed == true) {
                                emitEvent(
                                    "connected",
                                    mapOf(
                                        "isGroupOwner" to info.isGroupOwner,
                                        "groupOwnerAddress" to (info.groupOwnerAddress?.hostAddress ?: "")
                                    )
                                )
                            } else {
                                emitEvent("disconnected", emptyMap<String, Any>())
                            }
                        }
                    }
                }
            }
        }
        receiver = br
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.registerReceiver(br, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            context.registerReceiver(br, filter)
        }
    }

    private fun unregisterReceiver() {
        receiver?.let {
            try {
                context.unregisterReceiver(it)
            } catch (_: Exception) {
            }
        }
        receiver = null
    }

    private fun emitEvent(type: String, data: Map<String, Any>) {
        mainHandler.post {
            eventSink?.success(mapOf("type" to type, "data" to data))
        }
    }

    fun dispose() {
        isDiscovering = false
        unregisterReceiver()
        stopLocalHotspot()
    }
}
