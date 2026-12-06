package com.example.mesh_app

import android.content.Context
import android.net.nsd.NsdManager
import android.net.nsd.NsdServiceInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.nio.charset.StandardCharsets
import java.util.concurrent.ConcurrentHashMap

/**
 * Native mDNS (NSD) discovery & service advertisement for Mesh LAN transport.
 * Advertises `_mesh._tcp.` with `peerId` and `name` TXT attributes and emits
 * discovered peers over [EventChannel].
 */
class MeshNsdHelper(private val context: Context) :
    MethodChannel.MethodCallHandler,
    EventChannel.StreamHandler {

    companion object {
        const val METHOD_CHANNEL = "com.example.mesh_app/nsd"
        const val EVENT_CHANNEL = "com.example.mesh_app/nsd_events"
        const val SERVICE_TYPE = "_mesh._tcp."
    }

    private val nsdManager: NsdManager by lazy {
        context.getSystemService(Context.NSD_SERVICE) as NsdManager
    }
    private val wifiManager: WifiManager by lazy {
        context.applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
    }
    private val mainHandler = Handler(Looper.getMainLooper())

    private var multicastLock: WifiManager.MulticastLock? = null
    private var eventSink: EventChannel.EventSink? = null
    private var registrationListener: NsdManager.RegistrationListener? = null
    private var discoveryListener: NsdManager.DiscoveryListener? = null
    private var localServiceName: String? = null
    private val discoveredPeers = ConcurrentHashMap<String, Map<String, Any>>()

    fun registerWith(messenger: BinaryMessenger) {
        MethodChannel(messenger, METHOD_CHANNEL).setMethodCallHandler(this)
        EventChannel(messenger, EVENT_CHANNEL).setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        emitPeers()
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "start" -> {
                val peerId = call.argument<String>("peerId") ?: ""
                val displayName = call.argument<String>("displayName") ?: "Mesh"
                val port = call.argument<Int>("port") ?: 45454
                start(peerId, displayName, port)
                result.success(true)
            }
            "stop" -> {
                stop()
                result.success(true)
            }
            "getPeers" -> {
                result.success(discoveredPeers.values.toList())
            }
            else -> result.notImplemented()
        }
    }

    private fun start(peerId: String, displayName: String, port: Int) {
        stop()
        acquireMulticastLock()
        registerService(peerId, displayName, port)
        startDiscovery()
    }

    fun stop() {
        discoveryListener?.let { listener ->
            try {
                nsdManager.stopServiceDiscovery(listener)
            } catch (_: Exception) {
            }
        }
        discoveryListener = null

        registrationListener?.let { listener ->
            try {
                nsdManager.unregisterService(listener)
            } catch (_: Exception) {
            }
        }
        registrationListener = null
        localServiceName = null
        discoveredPeers.clear()
        releaseMulticastLock()
        emitPeers()
    }

    private fun acquireMulticastLock() {
        try {
            if (multicastLock == null) {
                multicastLock = wifiManager.createMulticastLock("mesh_mdns_lock").apply {
                    setReferenceCounted(true)
                }
            }
            if (multicastLock?.isHeld == false) {
                multicastLock?.acquire()
            }
        } catch (_: Exception) {
        }
    }

    private fun releaseMulticastLock() {
        try {
            if (multicastLock?.isHeld == true) {
                multicastLock?.release()
            }
        } catch (_: Exception) {
        }
    }

    private fun registerService(peerId: String, displayName: String, port: Int) {
        val serviceName = "Mesh-${peerId.take(8).ifEmpty { "node" }}"
        localServiceName = serviceName
        val serviceInfo = NsdServiceInfo().apply {
            this.serviceName = serviceName
            this.serviceType = SERVICE_TYPE
            this.port = port
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                setAttribute("peerId", peerId)
                setAttribute("name", displayName)
            }
        }

        val listener = object : NsdManager.RegistrationListener {
            override fun onServiceRegistered(info: NsdServiceInfo) {
                localServiceName = info.serviceName
            }

            override fun onRegistrationFailed(serviceInfo: NsdServiceInfo, errorCode: Int) {}
            override fun onServiceUnregistered(arg0: NsdServiceInfo) {}
            override fun onUnregistrationFailed(serviceInfo: NsdServiceInfo, errorCode: Int) {}
        }
        registrationListener = listener
        try {
            nsdManager.registerService(serviceInfo, NsdManager.PROTOCOL_DNS_SD, listener)
        } catch (_: Exception) {
        }
    }

    private fun startDiscovery() {
        val listener = object : NsdManager.DiscoveryListener {
            override fun onDiscoveryStarted(regType: String) {}

            override fun onServiceFound(service: NsdServiceInfo) {
                if (!service.serviceType.contains("_mesh._tcp")) return
                if (service.serviceName == localServiceName) return
                resolveService(service)
            }

            override fun onServiceLost(service: NsdServiceInfo) {
                discoveredPeers.remove(service.serviceName)
                emitPeers()
            }

            override fun onDiscoveryStopped(serviceType: String) {}

            override fun onStartDiscoveryFailed(serviceType: String, errorCode: Int) {
                try {
                    nsdManager.stopServiceDiscovery(this)
                } catch (_: Exception) {
                }
            }

            override fun onStopDiscoveryFailed(serviceType: String, errorCode: Int) {
                try {
                    nsdManager.stopServiceDiscovery(this)
                } catch (_: Exception) {
                }
            }
        }
        discoveryListener = listener
        try {
            nsdManager.discoverServices(SERVICE_TYPE, NsdManager.PROTOCOL_DNS_SD, listener)
        } catch (_: Exception) {
        }
    }

    @Suppress("DEPRECATION")
    private fun resolveService(service: NsdServiceInfo) {
        try {
            nsdManager.resolveService(service, object : NsdManager.ResolveListener {
                override fun onResolveFailed(serviceInfo: NsdServiceInfo, errorCode: Int) {}

                override fun onServiceResolved(resolved: NsdServiceInfo) {
                    val rawHost = resolved.host?.hostAddress ?: return
                    val host = rawHost.substringBefore('%')
                    val port = resolved.port
                    var peerId = resolved.serviceName
                    var displayName = resolved.serviceName

                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                        val attrs = resolved.attributes
                        attrs["peerId"]?.let { bytes ->
                            val decoded = String(bytes, StandardCharsets.UTF_8)
                            if (decoded.isNotEmpty()) peerId = decoded
                        }
                        attrs["name"]?.let { bytes ->
                            val decoded = String(bytes, StandardCharsets.UTF_8)
                            if (decoded.isNotEmpty()) displayName = decoded
                        }
                    }

                    discoveredPeers[resolved.serviceName] = mapOf(
                        "peerId" to peerId,
                        "displayName" to displayName,
                        "address" to "$host:$port",
                        "signalLevel" to 3,
                        "isHost" to false
                    )
                    emitPeers()
                }
            })
        } catch (_: Exception) {
        }
    }

    private fun emitPeers() {
        val snapshot = discoveredPeers.values.toList()
        mainHandler.post {
            eventSink?.success(snapshot)
        }
    }
}
