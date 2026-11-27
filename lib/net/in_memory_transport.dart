import 'dart:async';
import 'dart:typed_data';

import 'transport.dart';

/// In-memory [Channel] backed by paired [StreamController]s.
class InMemoryChannel implements Channel {
  InMemoryChannel._({
    required this.peerId,
    required this._incoming,
    required this._onSend,
    required this._onClose,
  });

  @override
  final String peerId;
  final Stream<Uint8List> _incoming;
  final Future<void> Function(Uint8List) _onSend;
  final Future<void> Function() _onClose;
  bool _closed = false;

  @override
  Stream<Uint8List> get incoming => _incoming;

  @override
  bool get isClosed => _closed;

  @override
  Future<void> send(Uint8List frame) async {
    if (_closed) throw StateError('Channel is closed');
    await _onSend(frame);
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _onClose();
  }
}

/// Creates a connected pair of [InMemoryChannel]s for testing or simulation.
(InMemoryChannel, InMemoryChannel) createInMemoryChannelPair({
  String peerAId = 'peerA',
  String peerBId = 'peerB',
}) {
  final aToB = StreamController<Uint8List>();
  final bToA = StreamController<Uint8List>();

  Future<void> closeBoth() async {
    if (!aToB.isClosed) await aToB.close();
    if (!bToA.isClosed) await bToA.close();
  }

  final chanA = InMemoryChannel._(
    peerId: peerBId,
    incoming: bToA.stream,
    onSend: (bytes) async {
      if (!aToB.isClosed) aToB.add(bytes);
    },
    onClose: closeBoth,
  );

  final chanB = InMemoryChannel._(
    peerId: peerAId,
    incoming: aToB.stream,
    onSend: (bytes) async {
      if (!bToA.isClosed) bToA.add(bytes);
    },
    onClose: closeBoth,
  );

  return (chanA, chanB);
}
