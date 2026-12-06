import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/store.dart';
import '../domain/envelope.dart';
import '../domain/sync_protocol.dart';
import '../net/mesh_foreground_service.dart';
import '../net/parallel_transfer.dart';
import '../net/transport.dart';
import '../net/wifi_direct_transport.dart';
import 'identity_controller.dart';

/// Manages nearby peer discovery, Wi-Fi Direct / 5GHz hotspot, foreground sync,
/// and bidirectional envelope sync.
class NearbyController extends ChangeNotifier {
  NearbyController({
    required this._store,
    required this._identity,
    required this._transport,
    this.wifiDirect,
    this.foregroundService,
    this.onDataReceived,
  }) {
    _peersSub = _transport.peers.listen((list) {
      _peers = list;
      notifyListeners();
      if (_autoSync) {
        for (final p in list) {
          if (_autoSyncedPeerIds.add(p.peerId)) {
            unawaited(syncWithPeer(p).then((_) {}, onError: (_) {}));
          }
        }
      }
    });
    _incomingSub = _transport.incomingConnections.listen(_handleIncomingChannel);
  }

  final Store _store;
  final IdentityController _identity;
  final Transport _transport;
  final WifiDirectBridge? wifiDirect;
  final MeshForegroundService? foregroundService;
  final Future<void> Function()? onDataReceived;
  StreamSubscription<List<PeerEndpoint>>? _peersSub;
  StreamSubscription<Channel>? _incomingSub;

  List<PeerEndpoint> _peers = const [];
  final Set<String> _syncingPeerIds = {};
  final Set<String> _autoSyncedPeerIds = {};
  DateTime? _lastSyncAt;
  SyncResult? _lastSyncResult;
  bool _discovering = false;
  bool _backgroundSyncActive = false;
  bool _autoSync = false;

  List<PeerEndpoint> get peers => _peers;
  bool get isDiscovering => _discovering;
  bool get isBackgroundSyncActive => _backgroundSyncActive;
  bool get autoSync => _autoSync;
  LocalHotspotInfo? get activeHotspot => wifiDirect?.activeHotspot;
  DateTime? get lastSyncAt => _lastSyncAt;
  SyncResult? get lastSyncResult => _lastSyncResult;
  bool isSyncingPeer(String peerId) => _syncingPeerIds.contains(peerId);

  void setAutoSync(bool value) {
    _autoSync = value;
    notifyListeners();
  }

  /// Sends an urgent neighborhood broadcast / SOS message to all nearby peers.
  Future<void> sendMeshBroadcast(String message) async {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return;
    if (_identity.keys == null) {
      await _identity.init(store: _store);
    }
    await _identity.publish(
      store: _store,
      type: EnvelopeType.post,
      payload: {
        'postType': 'group_msg',
        'groupId': 'neighborhood',
        'authorName': _identity.displayName,
        'text': '🚨 $trimmed',
        'kind': 'text',
        'isAlert': true,
      },
    );
    for (final p in _peers) {
      try {
        await syncWithPeer(p);
      } catch (_) {}
    }
  }

  Future<void> _handleIncomingChannel(Channel channel) async {
    try {
      if (_identity.keys == null) {
        await _identity.init(store: _store);
      }
      final result = await SyncSession(
        store: _store,
        keys: _identity.keys!,
        incoming: channel.incoming,
        send: channel.send,
      ).run();
      _lastSyncAt = DateTime.now();
      _lastSyncResult = result;
      if (result.receivedEnvelopes > 0 || result.receivedChunks > 0) {
        await onDataReceived?.call();
      }
      notifyListeners();
    } catch (_) {
      // Ignore failed incoming peer syncs.
    } finally {
      await channel.close();
    }
  }

  Future<void> startDiscovery() async {
    if (_discovering) return;
    _discovering = true;
    await _transport.start();
    await wifiDirect?.startDiscovery();
    notifyListeners();
  }

  Future<void> stopDiscovery() async {
    if (!_discovering) return;
    _discovering = false;
    await _transport.stop();
    await wifiDirect?.stopDiscovery();
    notifyListeners();
  }

  Future<bool> setBackgroundSyncEnabled(bool enabled) async {
    if (foregroundService == null) {
      _backgroundSyncActive = enabled;
      notifyListeners();
      return enabled;
    }
    if (enabled) {
      final ok = await foregroundService!.start();
      _backgroundSyncActive = ok;
      notifyListeners();
      return ok;
    } else {
      await foregroundService!.stop();
      _backgroundSyncActive = false;
      notifyListeners();
      return false;
    }
  }

  Future<LocalHotspotInfo?> startFastHotspot() async {
    final info = await wifiDirect?.startLocalHotspot();
    notifyListeners();
    return info;
  }

  Future<void> stopFastHotspot() async {
    await wifiDirect?.stopLocalHotspot();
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
      await channel.close();

      // If large media blobs were announced, fetch missing chunks in parallel.
      if (result.receivedEnvelopes > 0) {
        final recent = await _store.getEnvelopes(limit: 20);
        final wantedChunks = <String>{};
        for (final env in recent) {
          final h = env.payload['blobHash'] as String?;
          if (h != null) {
            final manifest = await _store.getBlobManifest(h);
            if (manifest != null) wantedChunks.addAll(manifest.chunkHashes);
          }
          final hashes = env.payload['blobHashes'];
          if (hashes is List) {
            for (final item in hashes) {
              final manifest = await _store.getBlobManifest(item.toString());
              if (manifest != null) wantedChunks.addAll(manifest.chunkHashes);
            }
          }
        }
        if (wantedChunks.isNotEmpty) {
          await ParallelChunkTransfer(
            store: _store,
            keys: _identity.keys!,
            maxStreams: 4,
          ).fetchChunks(
            chunkHashes: wantedChunks.toList(),
            openChannel: () => _transport.connect(peer),
          );
        }
      }

      _lastSyncAt = DateTime.now();
      _lastSyncResult = result;
      if (result.receivedEnvelopes > 0 || result.receivedChunks > 0) {
        await onDataReceived?.call();
      }
      return result;
    } finally {
      _syncingPeerIds.remove(peer.peerId);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _peersSub?.cancel();
    _incomingSub?.cancel();
    super.dispose();
  }
}
