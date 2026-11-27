import 'dart:async';
import 'dart:typed_data';

enum TransportKind {
  inMemory,
  lan,
  wifiDirect,
  bluetooth,
}

/// Represents a discovered peer on a local transport.
class PeerEndpoint {
  const PeerEndpoint({
    required this.peerId,
    required this.displayName,
    required this.address,
    this.signalLevel = 2,
    this.isHost = false,
    this.kind = TransportKind.lan,
  });

  final String peerId;
  final String displayName;
  final String address;
  final int signalLevel; // 1..3
  final bool isHost;
  final TransportKind kind;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PeerEndpoint &&
          other.peerId == peerId &&
          other.address == address &&
          other.kind == kind;

  @override
  int get hashCode => Object.hash(peerId, address, kind);
}

/// Bidirectional framed byte channel to a peer.
abstract class Channel {
  String get peerId;
  Stream<Uint8List> get incoming;
  bool get isClosed;
  Future<void> send(Uint8List frame);
  Future<void> close();
}

/// Local peer discovery and connection transport.
abstract class Transport {
  TransportKind get kind;
  Stream<List<PeerEndpoint>> get peers;
  Stream<Channel> get incomingConnections;
  Future<void> start();
  Future<void> stop();
  Future<Channel> connect(PeerEndpoint peer);
}
