import 'dart:async';

import 'package:flutter/services.dart';

import 'transport.dart';

class LocalHotspotInfo {
  const LocalHotspotInfo({
    required this.ssid,
    required this.passphrase,
    required this.is5GhzSupported,
  });

  final String ssid;
  final String passphrase;
  final bool is5GhzSupported;
}

class WifiDirectConnectionInfo {
  const WifiDirectConnectionInfo({
    required this.isGroupOwner,
    required this.groupOwnerAddress,
  });

  final bool isGroupOwner;
  final String groupOwnerAddress;
}

/// Dart bridge to Android `WifiP2pManager` + 5 GHz `LocalOnlyHotspot`
/// (`com.example.mesh_app/wifi_direct`).
class WifiDirectBridge {
  WifiDirectBridge({
    MethodChannel? methodChannel,
    EventChannel? eventChannel,
  })  : _method = methodChannel ?? const MethodChannel(_methodChannelName),
        _events = eventChannel ?? const EventChannel(_eventChannelName);

  static const _methodChannelName = 'com.example.mesh_app/wifi_direct';
  static const _eventChannelName = 'com.example.mesh_app/wifi_direct_events';

  final MethodChannel _method;
  final EventChannel _events;

  final StreamController<List<PeerEndpoint>> _peersController =
      StreamController<List<PeerEndpoint>>.broadcast();
  final StreamController<WifiDirectConnectionInfo?> _connectionController =
      StreamController<WifiDirectConnectionInfo?>.broadcast();

  StreamSubscription<dynamic>? _eventSub;
  LocalHotspotInfo? _activeHotspot;

  Stream<List<PeerEndpoint>> get peers => _peersController.stream;
  Stream<WifiDirectConnectionInfo?> get connectionInfo =>
      _connectionController.stream;
  LocalHotspotInfo? get activeHotspot => _activeHotspot;

  void _ensureListening() {
    _eventSub ??= _events.receiveBroadcastStream().listen(
      _handleEvent,
      onError: (_) {},
    );
  }

  void _handleEvent(dynamic raw) {
    if (raw is! Map) return;
    final type = raw['type']?.toString();
    final data = raw['data'];
    if (type == 'peers' && data is Map) {
      final rawPeers = data['peers'];
      if (rawPeers is List) {
        final parsed = <PeerEndpoint>[];
        for (final item in rawPeers) {
          if (item is! Map) continue;
          final address = item['address']?.toString() ?? '';
          if (address.isEmpty) continue;
          parsed.add(PeerEndpoint(
            peerId: item['peerId']?.toString() ?? address,
            displayName: item['displayName']?.toString() ?? address,
            address: address,
            signalLevel: 3,
            kind: TransportKind.wifiDirect,
          ));
        }
        if (!_peersController.isClosed) {
          _peersController.add(parsed);
        }
      }
    } else if (type == 'connected' && data is Map) {
      if (!_connectionController.isClosed) {
        _connectionController.add(WifiDirectConnectionInfo(
          isGroupOwner: data['isGroupOwner'] == true,
          groupOwnerAddress: data['groupOwnerAddress']?.toString() ?? '',
        ));
      }
    } else if (type == 'disconnected') {
      if (!_connectionController.isClosed) {
        _connectionController.add(null);
      }
    } else if (type == 'hotspotStopped') {
      _activeHotspot = null;
    }
  }

  Future<bool> startDiscovery() async {
    _ensureListening();
    try {
      return await _method.invokeMethod<bool>('startDiscovery') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> stopDiscovery() async {
    try {
      return await _method.invokeMethod<bool>('stopDiscovery') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> connect(String deviceAddress) async {
    _ensureListening();
    try {
      return await _method.invokeMethod<bool>(
            'connect',
            {'address': deviceAddress},
          ) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> createGroup() async {
    _ensureListening();
    try {
      return await _method.invokeMethod<bool>('createGroup') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> removeGroup() async {
    try {
      return await _method.invokeMethod<bool>('removeGroup') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<LocalHotspotInfo?> startLocalHotspot() async {
    _ensureListening();
    try {
      final raw = await _method.invokeMethod<dynamic>('startLocalHotspot');
      if (raw is Map) {
        final info = LocalHotspotInfo(
          ssid: raw['ssid']?.toString() ?? '',
          passphrase: raw['passphrase']?.toString() ?? '',
          is5GhzSupported: raw['is5GhzSupported'] == true,
        );
        _activeHotspot = info;
        return info;
      }
      return null;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<void> stopLocalHotspot() async {
    _activeHotspot = null;
    try {
      await _method.invokeMethod<void>('stopLocalHotspot');
    } on MissingPluginException {
      // No-op in tests / web.
    } on PlatformException {
      // Ignore errors.
    }
  }

  Future<void> dispose() async {
    await _eventSub?.cancel();
    _eventSub = null;
    await stopLocalHotspot();
    if (!_peersController.isClosed) await _peersController.close();
    if (!_connectionController.isClosed) await _connectionController.close();
  }
}
