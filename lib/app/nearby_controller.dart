import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/store.dart';
import '../domain/sync_protocol.dart';
import '../net/transport.dart';
import 'identity_controller.dart';

/// Manages nearby peer discovery and bidirectional envelope sync.
class NearbyController extends ChangeNotifier {
  NearbyController({
    required this._store,
    required this._identity,
    required this._transport,
  }) {
    _peersSub = _transport.peers.listen((list) {
      _peers = list;
      notifyListeners();
    });
  }

  final Store _store;
  final IdentityController _identity;
  final Transport _transport;
  StreamSubscription<List<PeerEndpoint>>? _peersSub;

  List<PeerEndpoint> _peers = const [];
  final Set<String> _syncingPeerIds = {};
  DateTime? _lastSyncAt;
  SyncResult? _lastSyncResult;
  bool _discovering = false;

  List<PeerEndpoint> get peers => _peers;
  bool get isDiscovering => _discovering;
  DateTime? get lastSyncAt => _lastSyncAt;
  SyncResult? get lastSyncResult => _lastSyncResult;
  bool isSyncingPeer(String peerId) => _syncingPeerIds.contains(peerId);

  Future<void> startDiscovery() async {
    if (_discovering) return;
    _discovering = true;
    await _transport.start();
    notifyListeners();
  }

  Future<void> stopDiscovery() async {
    if (!_discovering) return;
    _discovering = false;
    await _transport.stop();
    notifyListeners();
  }

  Future<SyncResult> syncWithPeer(PeerEndpoint peer) async {
    if (_identity.keys == null) {
      await _identity.init(store: _store);
    }
    _syncingPeerIds.add(peer.peerId);
    notifyListeners();

    final channel = await _transport.connect(peer);
    try {
      final result = await SyncSession(
        store: _store,
        keys: _identity.keys!,
        incoming: channel.incoming,
        send: channel.send,
      ).run();
      _lastSyncAt = DateTime.now();
      _lastSyncResult = result;
      return result;
    } finally {
      await channel.close();
      _syncingPeerIds.remove(peer.peerId);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _peersSub?.cancel();
    super.dispose();
  }
}
