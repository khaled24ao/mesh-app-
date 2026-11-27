import 'dart:async';

import 'transport.dart';

/// Web stub: browsers cannot open raw TCP sockets or mDNS listeners.
class _WebLanTransport implements Transport {
  _WebLanTransport({
    this.port = 45454,
    this.peerId = '',
    this.displayName = 'Mesh',
  });

  final int port;
  final String peerId;
  final String displayName;
  final StreamController<List<PeerEndpoint>> _peers =
      StreamController<List<PeerEndpoint>>.broadcast();
  final StreamController<Channel> _incoming =
      StreamController<Channel>.broadcast();

  @override
  TransportKind get kind => TransportKind.lan;

  @override
  Stream<List<PeerEndpoint>> get peers => _peers.stream;

  @override
  Stream<Channel> get incomingConnections => _incoming.stream;

  @override
  Future<void> start() async {
    if (!_peers.isClosed) _peers.add(const []);
  }

  @override
  Future<void> stop() async {}

  @override
  Future<Channel> connect(PeerEndpoint peer) {
    throw UnsupportedError('LAN sockets are not supported on web');
  }
}

Transport createLanTransport({
  int port = 45454,
  String peerId = '',
  String displayName = 'Mesh',
}) =>
    _WebLanTransport(
      port: port,
      peerId: peerId,
      displayName: displayName,
    );
