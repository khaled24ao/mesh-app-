import 'dart:async';

import 'package:flutter/services.dart';

import 'transport.dart';

/// Dart bridge to Android's native `NsdManager` (`com.example.mesh_app/nsd`).
/// Gracefully no-ops when running in tests or non-Android platforms.
class AndroidNsdDiscovery {
  AndroidNsdDiscovery({
    MethodChannel? methodChannel,
    EventChannel? eventChannel,
  })  : _method = methodChannel ?? const MethodChannel(_methodChannelName),
        _events = eventChannel ?? const EventChannel(_eventChannelName);

  static const _methodChannelName = 'com.example.mesh_app/nsd';
  static const _eventChannelName = 'com.example.mesh_app/nsd_events';

  final MethodChannel _method;
  final EventChannel _events;

  final StreamController<List<PeerEndpoint>> _peersController =
      StreamController<List<PeerEndpoint>>.broadcast();
  StreamSubscription<dynamic>? _eventSub;

  Stream<List<PeerEndpoint>> get peers => _peersController.stream;

  Future<bool> start({
    required String peerId,
    required String displayName,
    int port = 45454,
  }) async {
    _eventSub ??= _events.receiveBroadcastStream().listen(
      (dynamic raw) {
        final parsed = _parsePeers(raw);
        if (!_peersController.isClosed) {
          _peersController.add(parsed);
        }
      },
      onError: (_) {},
    );

    try {
      final ok = await _method.invokeMethod<bool>('start', {
        'peerId': peerId,
        'displayName': displayName,
        'port': port,
      });
      return ok ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> stop() async {
    await _eventSub?.cancel();
    _eventSub = null;
    try {
      await _method.invokeMethod<void>('stop');
    } on MissingPluginException {
      // No-op in tests / web.
    } on PlatformException {
      // Ignore stop errors.
    }
    if (!_peersController.isClosed) {
      _peersController.add(const []);
    }
  }

  Future<List<PeerEndpoint>> getPeers() async {
    try {
      final raw = await _method.invokeMethod<dynamic>('getPeers');
      return _parsePeers(raw);
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    }
  }

  static List<PeerEndpoint> _parsePeers(dynamic raw) {
    if (raw is! List) return const [];
    final result = <PeerEndpoint>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final peerId = item['peerId']?.toString() ?? '';
      final address = item['address']?.toString() ?? '';
      if (peerId.isEmpty || address.isEmpty) continue;
      result.add(PeerEndpoint(
        peerId: peerId,
        displayName: item['displayName']?.toString() ?? peerId,
        address: address,
        signalLevel: (item['signalLevel'] as num?)?.toInt() ?? 3,
        isHost: item['isHost'] == true,
        kind: TransportKind.lan,
      ));
    }
    return result;
  }

  Future<void> dispose() async {
    await stop();
    if (!_peersController.isClosed) {
      await _peersController.close();
    }
  }
}
