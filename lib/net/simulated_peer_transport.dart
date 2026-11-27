import 'dart:async';

import '../data/memory_store.dart';
import '../data/store.dart';
import '../domain/crypto.dart';
import '../domain/envelope.dart';
import '../domain/sync_protocol.dart';
import 'in_memory_transport.dart';
import 'transport.dart';

class SimulatedPeer {
  SimulatedPeer({
    required this.endpoint,
    required this.keys,
    required this.store,
  });

  final PeerEndpoint endpoint;
  final IdentityKeys keys;
  final Store store;
}

/// Transport that simulates nearby Mesh peers in-memory (for Chrome preview & tests).
class SimulatedPeerTransport implements Transport {
  final List<SimulatedPeer> _simulatedPeers = [];
  final StreamController<List<PeerEndpoint>> _peersController =
      StreamController<List<PeerEndpoint>>.broadcast();
  final StreamController<Channel> _incomingController =
      StreamController<Channel>.broadcast();
  bool _running = false;

  @override
  TransportKind get kind => TransportKind.inMemory;

  @override
  Stream<List<PeerEndpoint>> get peers => _peersController.stream;

  @override
  Stream<Channel> get incomingConnections => _incomingController.stream;

  List<PeerEndpoint> get currentPeers =>
      _simulatedPeers.map((p) => p.endpoint).toList(growable: false);

  /// Seeds a simulated peer with its own [IdentityKeys] and [MemoryStore].
  Future<SimulatedPeer> addSimulatedPeer({
    required String displayName,
    bool isHost = false,
    int signalLevel = 3,
    List<String> seedCaptions = const [],
  }) async {
    final keys = await generateIdentityKeys();
    final store = MemoryStore();
    await store.init();

    String? prevId;
    var seq = 1;
    for (final caption in seedCaptions) {
      final env = await Envelope.createAndSign(
        keys: keys,
        seq: seq,
        prev: prevId,
        type: EnvelopeType.post,
        payload: {
          'authorName': displayName,
          'caption': caption,
          'postType': 'text',
        },
      );
      await store.putEnvelope(env, skipVerify: true);
      prevId = env.id;
      seq++;
    }

    final peer = SimulatedPeer(
      endpoint: PeerEndpoint(
        peerId: keys.userId,
        displayName: displayName,
        address: 'sim://${keys.userId}',
        signalLevel: signalLevel,
        isHost: isHost,
        kind: TransportKind.inMemory,
      ),
      keys: keys,
      store: store,
    );
    _simulatedPeers.add(peer);
    if (_running && !_peersController.isClosed) {
      _peersController.add(currentPeers);
    }
    return peer;
  }

  @override
  Future<void> start() async {
    _running = true;
    if (!_peersController.isClosed) {
      _peersController.add(currentPeers);
    }
  }

  @override
  Future<void> stop() async {
    _running = false;
    if (!_peersController.isClosed) {
      _peersController.add(const []);
    }
  }

  @override
  Future<Channel> connect(PeerEndpoint peer) async {
    final target = _simulatedPeers.firstWhere(
      (p) => p.endpoint.peerId == peer.peerId,
      orElse: () => throw StateError('Unknown simulated peer: ${peer.peerId}'),
    );

    final (localChan, remoteChan) = createInMemoryChannelPair(
      peerAId: 'local',
      peerBId: peer.peerId,
    );

    // Run remote SyncSession in background when connected.
    unawaited(
      SyncSession(
        store: target.store,
        keys: target.keys,
        incoming: remoteChan.incoming,
        send: remoteChan.send,
      ).run().whenComplete(() => remoteChan.close()),
    );

    return localChan;
  }

  Future<void> dispose() async {
    for (final p in _simulatedPeers) {
      await p.store.close();
    }
    await _peersController.close();
    await _incomingController.close();
  }
}
